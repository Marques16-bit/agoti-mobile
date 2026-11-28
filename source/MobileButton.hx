package;

import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import TouchUtil;

/**
 * Botão de toque desenhado por código (MobileHitbox + texto).
 * Use `tapped(ev)` no update, com o `ev` vindo de TouchUtil.poll().
 */
class MobileButton extends FlxGroup
{
	public var bg:MobileHitbox;
	public var label:FlxText;

	public function new(x:Float, y:Float, w:Int, h:Int, text:String, tint:FlxColor = 0xFF4B5BD6, textSize:Int = 24)
	{
		super();

		bg = new MobileHitbox(x, y, w, h, tint, Math.min(w, h) * 0.3);
		bg.baseAlpha = 0.85;
		add(bg);

		label = new FlxText(x, y + (h - textSize) / 2 - 2, w, text, textSize);
		label.setFormat("VCR OSD Mono", textSize, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.scrollFactor.set();
		add(label);
	}

	public function setText(text:String):Void
	{
		label.text = text;
	}

	/** true se o toque (tap) caiu em cima do botão; já faz a animação de "apertar". */
	public function tapped(ev:TouchPoll, pad:Float = 10):Bool
	{
		if (!ev.tap || !visible || !exists)
			return false;

		if (TouchUtil.hits(ev.x, ev.y, bg, pad))
		{
			TouchUtil.bump(bg);
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			return true;
		}
		return false;
	}

	/** true se o ponto está em cima do botão (sem considerar tap/solta). */
	public function over(x:Float, y:Float, pad:Float = 10):Bool
	{
		return visible && exists && TouchUtil.hits(x, y, bg, pad);
	}
}
