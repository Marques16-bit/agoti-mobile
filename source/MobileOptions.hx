package;

import Options;
import flixel.FlxG;

/**
 * Categoria "Mobile Settings" do menu de opções.
 *
 * ATENÇÃO: o Alphabet (fonte do menu) só desenha letras e espaços, então os
 * rótulos aqui usam só palavras (Low/Medium/High) e não números.
 */
class MobileOptions
{
	public static function build():Array<Option>
	{
		return [
			new MobileControlModeOption("Classic = visible hitboxes on screen. Modern = tap the arrow columns directly (like the official mobile FNF)."),
			new MobileHitboxOpacityOption("How bright the column lights up when you touch it (tap to cycle)."),
			new MobileModernScrollOption("Modern layout: notes scroll down (like the official mobile FNF) or up."),
			new MobileTestOption("Opens a screen to test your touch zones and the Classic / Modern layouts with falling notes."),
			new MobileTexturesOption("ASTC = compressed textures. PNG = normal (only works if the APK still has PNG files; an ASTC-only APK ignores this). Takes effect on the next screen.")
		];
	}
}

class MobileControlModeOption extends Option
{
	public function new(desc:String)
	{
		super();
		description = desc;
	}

	public override function press():Bool
	{
		MobileSettings.controlMode = (MobileSettings.controlMode == MobileSettings.MODE_CLASSIC) ? MobileSettings.MODE_MODERN : MobileSettings.MODE_CLASSIC;
		display = updateDisplay();
		return true;
	}

	private override function updateDisplay():String
	{
		return (MobileSettings.controlMode == MobileSettings.MODE_CLASSIC) ? "Controls Classic" : "Controls Modern";
	}
}

class MobileHitboxOpacityOption extends Option
{
	public function new(desc:String)
	{
		super();
		description = desc;
	}

	public override function press():Bool
	{
		var i:Int = MobileSettings.nearestIndex(MobileSettings.ALPHA_PRESETS, MobileSettings.hitboxAlpha);
		i = (i + 1) % MobileSettings.ALPHA_PRESETS.length;
		MobileSettings.hitboxAlpha = MobileSettings.ALPHA_PRESETS[i];
		display = updateDisplay();
		return true;
	}

	private override function updateDisplay():String
	{
		var i:Int = MobileSettings.nearestIndex(MobileSettings.ALPHA_PRESETS, MobileSettings.hitboxAlpha);
		return "Hitbox Opacity " + MobileSettings.ALPHA_NAMES[i];
	}
}

class MobileModernScrollOption extends Option
{
	public function new(desc:String)
	{
		super();
		description = desc;
	}

	public override function press():Bool
	{
		MobileSettings.modernDownscroll = !MobileSettings.modernDownscroll;
		display = updateDisplay();
		return true;
	}

	private override function updateDisplay():String
	{
		return MobileSettings.modernDownscroll ? "Modern Scroll Down" : "Modern Scroll Up";
	}
}

class MobileTexturesOption extends Option
{
	public function new(desc:String)
	{
		super();
		description = desc;
	}

	public override function press():Bool
	{
		MobileSettings.astcEnabled = !MobileSettings.astcEnabled;
		display = updateDisplay();
		return true;
	}

	private override function updateDisplay():String
	{
		return MobileSettings.astcEnabled ? "Textures ASTC" : "Textures PNG";
	}
}

class MobileTestOption extends Option
{
	public function new(desc:String)
	{
		super();
		description = desc;
	}

	public override function press():Bool
	{
		FlxG.save.flush();
		FlxG.switchState(new MobileTestState());
		return false;
	}

	private override function updateDisplay():String
	{
		return "Test Controls";
	}
}
