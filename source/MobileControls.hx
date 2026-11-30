package;

import TouchUtil;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Controles de toque da PlayState. Tudo desenhado por codigo.
 *
 * - As colunas (esquerda, baixo, cima, direita) ficam INVISIVEIS; ao tocar, a coluna acende
 *   (MobileBeam) e o estado vai para MobileInput, que o Controls.hx le.
 * - CLASSICO: 4 colunas iguais dividindo a tela.
 * - MODERNO: cada coluna e centralizada na sua seta (layout centralizado do PlayState).
 * - As zonas sao coladas (sem buracos) e as das pontas vao ate a borda da TELA DO JOGO:
 *   tocar em QUALQUER ponto da coluna funciona, nao precisa acertar o meio.
 * - Toques FORA da tela do jogo (as faixas pretas do celular) sao ignorados.
 * - DESLIZAR o dedo pega as setas do lado: todas as colunas que o dedo atravessa entre
 *   um frame e outro contam como tocadas (mesmo deslizando rapido).
 * - Botao de pausa no canto superior direito.
 */
class MobileControls extends FlxGroup
{
	public static final LANE_COLORS:Array<FlxColor> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];

	var cam:FlxCamera;
	var modern:Bool;

	var beams:Array<MobileBeam> = [];
	var pauseBox:MobileHitbox;
	var pauseLabel:FlxText;

	var pauseR:{x:Float, y:Float, w:Float, h:Float};

	/** Areas em que o toque NAO conta como coluna (ex.: botoes da tela de teste). */
	public var blockers:Array<{x:Float, y:Float, w:Float, h:Float}> = [];

	// fronteiras entre as colunas 0|1, 1|2 e 2|3 (coordenadas do jogo)
	var edges:Array<Float> = [0, 0, 0];

	// ultima posicao x de cada dedo (para pegar as colunas que ele atravessou)
	var lastX:Map<Int, Float> = new Map();

	/**
	 * @param cam    camera propria dos controles (sem zoom/rotacao do HUD)
	 * @param modern true = zonas alinhadas com as setas do layout Moderno
	 * @param brightBottom true = brilho forte embaixo (setas embaixo); sem valor, usa o downscroll salvo
	 */
	public function new(cam:FlxCamera, modern:Bool, ?brightBottom:Bool)
	{
		super();

		this.cam = cam;
		this.modern = modern;

		var peak:Float = MobileSettings.hitboxAlpha;
		var bottom:Bool = (brightBottom != null) ? brightBottom : (FlxG.save.data.downscroll == true); // brilho do lado das setas

		for (i in 0...4)
		{
			var z = MobileSettings.laneZone(i, modern);

			var beam:MobileBeam = new MobileBeam(z.x, 0, Std.int(z.w), FlxG.height, LANE_COLORS[i], bottom);
			beam.peak = peak;
			beam.cameras = [cam];
			beams.push(beam);
			add(beam);

			if (i > 0)
				edges[i - 1] = z.x;
		}

		// ---- botao de pausa (canto superior direito) ----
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
			{
				lastX.remove(p.id);
				continue;
			}

			// pausa: so conta no primeiro frame do toque
			if (inRect(p.x, p.y, pauseR, 16))
			{
				if (p.justPressed)
					pauseNow = true;
				lastX.remove(p.id);
				continue;
			}

			// toque fora da tela do jogo (faixa preta do celular): ignora
			var b:Int = laneAt(p.x);
			if (b < 0 || p.y < 0 || p.y >= FlxG.height || blocked(p.x, p.y))
			{
				lastX.remove(p.id);
				continue;
			}

			// colunas que o dedo atravessou desde o frame anterior (deslizar pega as vizinhas)
			var a:Int = b;
			if (!p.justPressed && lastX.exists(p.id))
			{
				a = laneAt(lastX.get(p.id));
				if (a < 0)
					a = b;
			}
			lastX.set(p.id, p.x);

			var lo:Int = a < b ? a : b;
			var hi:Int = a < b ? b : a;
			for (l in lo...(hi + 1))
				cur[l] = true;
		}

		for (i in 0...4)
		{
			MobileInput.set(i, cur[i]);
			beams[i].setDown(cur[i]);
		}

		MobileInput.setPause(pauseNow);
		pauseBox.setDown(pauseNow);
	}

	/** Coluna (0..3) numa posicao x da tela do jogo; -1 = fora da tela do jogo (faixas pretas). */
	function laneAt(x:Float):Int
	{
		if (x < 0 || x >= FlxG.width)
			return -1;
		if (x < edges[0])
			return 0;
		if (x < edges[1])
			return 1;
		if (x < edges[2])
			return 2;
		return 3;
	}

	function blocked(x:Float, y:Float):Bool
	{
		for (r in blockers)
			if (inRect(x, y, r, 6))
				return true;
		return false;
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
