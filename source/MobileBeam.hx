package;

import flixel.FlxSprite;
import flixel.util.FlxColor;
import openfl.display.BitmapData;

/**
 * Hitbox "feixe de luz": fica INVISIVEL ate o dedo tocar na coluna; ai acende rapido,
 * com um brilho forte perto das setas que vai sumindo para o lado oposto, e apaga suave
 * ao soltar. Desenhada 100% por codigo (sem assets).
 */
class MobileBeam extends FlxSprite
{
	/** Opacidade maxima quando tocada (vem do menu: Hitbox Opacity). */
	public var peak:Float = 0.8;

	public var isDown(default, null):Bool = false;

	var target:Float = 0;

	/**
	 * @param brightAtBottom true = o brilho forte fica embaixo (rolagem para baixo, setas embaixo)
	 */
	public function new(x:Float, y:Float, w:Int, h:Int, tint:FlxColor, brightAtBottom:Bool)
	{
		super(x, y);

		// imagem gerada na metade da resolucao e esticada (antialiasing): bem mais leve
		var bw:Int = Std.int(Math.max(8, Math.ceil(w / 2)));
		var bh:Int = Std.int(Math.max(8, Math.ceil(h / 2)));

		makeGraphic(bw, bh, FlxColor.TRANSPARENT, true);
		drawBeam(pixels, tint, brightAtBottom);

		setGraphicSize(w, h);
		updateHitbox();

		antialiasing = true;
		scrollFactor.set();
		alpha = 0;
	}

	public function setDown(value:Bool):Void
	{
		isDown = value;
		target = value ? peak : 0;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		// acende rapido, apaga mais devagar
		var rate:Float = (target > alpha) ? 45 : 11;
		alpha += (target - alpha) * Math.min(1, elapsed * rate);
		if (Math.abs(target - alpha) < 0.01)
			alpha = target;
	}

	/**
	 * Vertical: brilho forte no lado das setas, sumindo com a distancia (curva ^1.7).
	 * Horizontal: bordas suaves (smoothstep) e um nucleo mais claro no meio.
	 * Uma faixa fina bem clara marca o lado das setas.
	 */
	public static function drawBeam(bd:BitmapData, tint:FlxColor, brightAtBottom:Bool):Void
	{
		var w:Int = bd.width;
		var h:Int = bd.height;
		var tr:Int = tint.red;
		var tg:Int = tint.green;
		var tb:Int = tint.blue;

		bd.lock();
		for (py in 0...h)
		{
			var yy:Float = (py + 0.5) / h; // 0 = topo, 1 = base
			var t:Float = brightAtBottom ? (1 - yy) : yy; // 0 = lado das setas, 1 = longe
			var vert:Float = Math.pow(1 - t, 1.7);
			var cap:Float = t < 0.045 ? 1 : 0;

			for (px in 0...w)
			{
				var u:Float = (px + 0.5) / w;
				var edge:Float = Math.min(u, 1 - u); // 0 na borda .. 0.5 no centro
				var s:Float = Math.min(1, edge / 0.22);
				var horiz:Float = s * s * (3 - 2 * s);
				var d:Float = (u - 0.5) / 0.16;
				var core:Float = Math.exp(-d * d) * 0.30;

				var a:Float = vert * (0.50 + core) * horiz;
				a = Math.max(a, cap * 0.95 * horiz);
				if (a > 1)
					a = 1;
				if (a <= 0.004)
					continue;

				var white:Float = 0.55 * vert * vert * vert + cap * 0.4;
				if (white > 1)
					white = 1;

				var r:Int = Std.int(tr + (255 - tr) * white);
				var g:Int = Std.int(tg + (255 - tg) * white);
				var b:Int = Std.int(tb + (255 - tb) * white);

				bd.setPixel32(px, py, FlxColor.fromRGB(r, g, b, Std.int(a * 255)));
			}
		}
		bd.unlock();
	}
}
