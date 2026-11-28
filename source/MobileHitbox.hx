package;

import flixel.FlxSprite;
import flixel.util.FlxColor;
import openfl.display.BitmapData;

/**
 * Hitbox / botão desenhado inteiramente por código: não usa nenhum asset.
 * Retângulo de cantos arredondados, gradiente vertical e contorno claro.
 *
 * Para áreas grandes (colunas de tela cheia) a imagem é gerada na metade da
 * resolução e esticada (antialiasing ligado), o que deixa a criação bem leve.
 */
class MobileHitbox extends FlxSprite
{
	/** Opacidade em repouso. */
	public var baseAlpha(default, set):Float;

	/** Quanto a opacidade sobe enquanto está pressionada. */
	public var downBoost:Float = 0.35;

	public var isDown(default, null):Bool = false;

	/**
	 * @param w,h     tamanho final em pixels do jogo
	 * @param tint    cor principal
	 * @param radius  raio dos cantos (pixels do jogo)
	 * @param half    true = gera a imagem na metade da resolução (áreas grandes)
	 */
	public function new(x:Float, y:Float, w:Int, h:Int, tint:FlxColor, radius:Float = 28, half:Bool = false)
	{
		super(x, y);

		// (atribuido aqui, depois do super(), porque o setter mexe em `alpha`)
		baseAlpha = 0.3;

		var div:Int = half ? 2 : 1;
		var bw:Int = Std.int(Math.max(4, Math.ceil(w / div)));
		var bh:Int = Std.int(Math.max(4, Math.ceil(h / div)));

		makeGraphic(bw, bh, FlxColor.TRANSPARENT, true);
		drawPanel(pixels, tint, radius / div, Math.max(1.5, 4 / div), 0.22, 0.80);

		setGraphicSize(w, h);
		updateHitbox();

		antialiasing = true;
		scrollFactor.set();
		alpha = baseAlpha;
	}

	function set_baseAlpha(v:Float):Float
	{
		baseAlpha = v;
		if (!isDown)
			alpha = v;
		return v;
	}

	/** Liga/desliga o visual de "pressionado". */
	public function setDown(value:Bool):Void
	{
		if (value == isDown)
			return;

		isDown = value;
		alpha = value ? Math.min(1, baseAlpha + downBoost) : baseAlpha;
	}

	/**
	 * Desenha o painel no bitmap: retângulo arredondado (distância assinada ao
	 * retângulo, com suavização de 1px), gradiente vertical de `aTop` para
	 * `aBottom` e contorno de `border` pixels numa cor mais clara.
	 */
	public static function drawPanel(bd:BitmapData, tint:FlxColor, radius:Float, border:Float, aTop:Float, aBottom:Float):Void
	{
		var w:Int = bd.width;
		var h:Int = bd.height;
		var hw:Float = w / 2;
		var hh:Float = h / 2;
		var r:Float = Math.min(radius, Math.min(hw, hh));

		var fr:Int = tint.red;
		var fg:Int = tint.green;
		var fb:Int = tint.blue;

		// contorno: mistura da cor com branco
		var br:Int = Std.int(fr + (255 - fr) * 0.6);
		var bgc:Int = Std.int(fg + (255 - fg) * 0.6);
		var bb:Int = Std.int(fb + (255 - fb) * 0.6);

		bd.lock();
		for (py in 0...h)
		{
			var fy:Float = py + 0.5;
			var fillA:Float = aTop + (aBottom - aTop) * (py / h);

			for (px in 0...w)
			{
				var fx:Float = px + 0.5;

				// distância assinada ao retângulo arredondado (negativa = dentro)
				var dx:Float = Math.abs(fx - hw) - (hw - r);
				var dy:Float = Math.abs(fy - hh) - (hh - r);
				var ox:Float = dx > 0 ? dx : 0;
				var oy:Float = dy > 0 ? dy : 0;
				var inner:Float = dx > dy ? dx : dy;
				if (inner > 0)
					inner = 0;
				var d:Float = Math.sqrt(ox * ox + oy * oy) + inner - r;

				var cover:Float = 0.5 - d;
				if (cover <= 0)
					continue; // fora: continua transparente
				if (cover > 1)
					cover = 1;

				// quanto deste pixel pertence ao contorno (0 = preenchimento, 1 = contorno)
				var m:Float = d + border + 0.5;
				if (m < 0)
					m = 0;
				if (m > 1)
					m = 1;

				var red:Int = Std.int(fr + (br - fr) * m);
				var green:Int = Std.int(fg + (bgc - fg) * m);
				var blue:Int = Std.int(fb + (bb - fb) * m);
				var a:Float = (fillA + (1.0 - fillA) * m) * cover;

				bd.setPixel32(px, py, FlxColor.fromRGB(red, green, blue, Std.int(a * 255)));
			}
		}
		bd.unlock();
	}
}
