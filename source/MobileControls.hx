package;

import TouchUtil;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Controles de toque da PlayState. Tudo desenhado por código (MobileHitbox).
 *
 * MODO CLÁSSICO: 4 hitboxes visíveis dividindo a tela em colunas (esquerda,
 *   baixo, cima, direita), com opacidade ajustável.
 * MODO MODERNO: sem hitboxes visíveis; as faixas de toque ficam alinhadas com as
 *   setas do jogador (como no FNF oficial do celular). Só acende a coluna ao tocar.
 *
 * Em ambos existe um botão de pausa no canto superior direito.
 *
 * O estado sai em MobileInput, que o Controls.hx lê.
 */
class MobileControls extends FlxGroup
{
	public static final LANE_COLORS:Array<FlxColor> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	var cam:FlxCamera;
	var modern:Bool;

	var laneBoxes:Array<MobileHitbox> = [];
	var pauseBox:MobileHitbox;
	var pauseLabel:FlxText;

	// geometria usada no teste de toque (coordenadas do jogo)
	var strumStartX:Float;
	var laneWidth:Float;
	var pauseR:{x:Float, y:Float, w:Float, h:Float};

	/**
	 * @param cam         câmera própria dos controles (sem zoom/rotação do HUD)
	 * @param strumStartX x da primeira seta do jogador
	 * @param laneWidth   largura de cada coluna de seta (Note.swagWidth)
	 */
	public function new(cam:FlxCamera, strumStartX:Float, laneWidth:Float)
	{
		super();

		this.cam = cam;
		this.strumStartX = strumStartX;
		this.laneWidth = laneWidth;
		this.modern = MobileSettings.controlMode == MobileSettings.MODE_MODERN;

		var a:Float = MobileSettings.hitboxAlpha;

		// ---- colunas das setas ----
		for (i in 0...4)
		{
			var box:MobileHitbox;

			if (modern)
			{
				// invisível em repouso; só acende um pouco ao tocar
				box = new MobileHitbox(strumStartX + i * laneWidth, 0, Std.int(laneWidth), FlxG.height, LANE_COLORS[i], 18, true);
				box.baseAlpha = 0;
				box.downBoost = 0.28;
			}
			else
			{
				var w:Int = Std.int(FlxG.width / 4);
				box = new MobileHitbox(i * w, 0, w, FlxG.height, LANE_COLORS[i], 30, true);
				box.baseAlpha = a;
				box.downBoost = 0.35;
			}

			box.cameras = [cam];
			laneBoxes.push(box);
			add(box);
		}

		// ---- botão de pausa (canto superior direito) ----
		pauseR = {
			x: FlxG.width - 88,
			y: 12,
			w: 76,
			h: 76
		};
		pauseBox = new MobileHitbox(pauseR.x, pauseR.y, Std.int(pauseR.w), Std.int(pauseR.h), 0xFFFFFFFF, 20);
		pauseBox.baseAlpha = 0.30;
		pauseBox.cameras = [cam];
		add(pauseBox);

		pauseLabel = new FlxText(pauseR.x, pauseR.y + 22, pauseR.w, "II", 30);
		pauseLabel.setFormat("VCR OSD Mono", 30, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		pauseLabel.scrollFactor.set();
		pauseLabel.cameras = [cam];
		add(pauseLabel);

		MobileInput.clear();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		var cur:Array<Bool> = [false, false, false, false];
		var pauseNow:Bool = false;

		for (p in TouchUtil.pointers())
		{
			if (!(p.pressed || p.justPressed))
				continue;

			// pausa: só conta no primeiro frame do toque
			if (inRect(p.x, p.y, pauseR, 16))
			{
				if (p.justPressed)
					pauseNow = true;
				continue;
			}

			var lane:Int = laneAt(p.x);
			if (lane >= 0)
				cur[lane] = true;
		}

		for (i in 0...4)
		{
			MobileInput.set(i, cur[i]);
			laneBoxes[i].setDown(cur[i]);
		}

		MobileInput.setPause(pauseNow);
		pauseBox.setDown(pauseNow);
	}

	/** Qual coluna (0..3) está nessa posição x? -1 = nenhuma. */
	function laneAt(x:Float):Int
	{
		var lane:Int;

		if (modern)
		{
			// só vale perto das setas do jogador (com meia coluna de folga)
			if (x < strumStartX - laneWidth * 0.5 || x >= strumStartX + laneWidth * 4.5)
				return -1;
			lane = Math.floor((x - strumStartX) / laneWidth);
		}
		else
		{
			lane = Math.floor(x / (FlxG.width / 4));
		}

		// arredonda para dentro (toques nas faixas pretas laterais da tela contam na coluna da ponta)
		if (lane < 0)
			lane = 0;
		if (lane > 3)
			lane = 3;
		return lane;
	}

	inline function inRect(x:Float, y:Float, r:{x:Float, y:Float, w:Float, h:Float}, pad:Float):Bool
	{
		return x >= r.x - pad && x <= r.x + r.w + pad && y >= r.y - pad && y <= r.y + r.h + pad;
	}

	override public function destroy():Void
	{
		MobileInput.clear();
		super.destroy();
	}
}
