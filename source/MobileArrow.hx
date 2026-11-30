package;

import flixel.FlxSprite;
import flixel.util.FlxColor;
import openfl.display.BitmapData;

/**
 * Seta desenhada por codigo (sem assets), usada na tela de teste de controles.
 * dir: 0 = esquerda, 1 = baixo, 2 = cima, 3 = direita (mesma ordem das colunas).
 */
class MobileArrow extends FlxSprite
{
	public function new(x:Float, y:Float, size:Int, tint:FlxColor, dir:Int)
	{
		super(x, y);
		makeGraphic(size, size, FlxColor.TRANSPARENT, true);
		drawArrow(pixels, tint, dir);
		antialiasing = true;
		scrollFactor.set();
	}

	/** Seta apontando para CIMA num quadrado unitario: a = eixo lateral, b = eixo da seta (0 = ponta). */
	static function inside(a:Float, b:Float):Bool
	{
		if (b >= 0.06 && b < 0.50)
			return Math.abs(a - 0.5) <= (b - 0.06) / 0.44 * 0.44; // cabeca (triangulo)
		if (b >= 0.50 && b <= 0.94)
			return Math.abs(a - 0.5) <= 0.17; // haste
		return false;
	}

	public static function drawArrow(bd:BitmapData, tint:FlxColor, dir:Int):Void
	{
		var n:Int = bd.width;
		bd.lock();
		for (py in 0...n)
		{
			for (px in 0...n)
			{
				var cover:Int = 0;
				// 2x2 amostras por pixel (suaviza as bordas)
				for (sy in 0...2)
				{
					for (sx in 0...2)
					{
						var u:Float = (px + (sx + 0.5) / 2) / n;
						var v:Float = (py + (sy + 0.5) / 2) / n;
						var a:Float;
						var b:Float;
						if (dir == 0) // esquerda
						{
							a = v;
							b = u;
						}
						else if (dir == 1) // baixo
						{
							a = u;
							b = 1 - v;
						}
						else if (dir == 2) // cima
						{
							a = u;
							b = v;
						}
						else // direita
						{
							a = v;
							b = 1 - u;
						}
						if (inside(a, b))
							cover++;
					}
				}
				if (cover > 0)
					bd.setPixel32(px, py, FlxColor.fromRGB(tint.red, tint.green, tint.blue, Std.int(cover * 255 / 4)));
			}
		}
		bd.unlock();
	}
}
