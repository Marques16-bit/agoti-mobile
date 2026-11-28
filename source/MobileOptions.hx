package;

import Options;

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
			new MobileHitboxOpacityOption("Hitbox opacity (tap to cycle). Only affects Classic mode.")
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
