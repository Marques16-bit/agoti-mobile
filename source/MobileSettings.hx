package;

import flixel.FlxG;

/**
 * Configurações do menu "Mobile Settings".
 *
 * Tudo fica salvo em FlxG.save.data (chaves com prefixo "mob"), com valores
 * padrão seguros. Pode ser lido de qualquer lugar sem checar null.
 *
 * ENABLED só é true no celular (ou no PC se compilar com -DMOBILE_CONTROLS,
 * útil para testar os controles de toque usando o mouse).
 */
class MobileSettings
{
	public static inline var ENABLED:Bool = #if (mobile || MOBILE_CONTROLS) true #else false #end;

	// Modos de controle
	public static inline var MODE_CLASSIC:Int = 0; // hitboxes visíveis na tela
	public static inline var MODE_MODERN:Int = 1; // toque direto nas colunas das setas (estilo FNF oficial)

	/** Presets de opacidade das hitboxes (usados pelo menu, que só mostra letras). */
	public static final ALPHA_PRESETS:Array<Float> = [0.15, 0.30, 0.50, 0.75];
	public static final ALPHA_NAMES:Array<String> = ["Low", "Medium", "High", "Max"];

	/** Chame uma vez depois de FlxG.save.bind() (feito em KadeEngineData.initSave). */
	public static function init():Void
	{
		var d:Dynamic = FlxG.save.data;

		if (d.mobControlMode == null)
			d.mobControlMode = MODE_CLASSIC;
		if (d.mobHitboxAlpha == null)
			d.mobHitboxAlpha = 0.30;

		// Garante que valores velhos/corrompidos ficam dentro dos limites
		controlMode = controlMode;
		hitboxAlpha = hitboxAlpha;
	}

	public static var controlMode(get, set):Int;

	static function get_controlMode():Int
	{
		var v:Int = Std.int(FlxG.save.data.mobControlMode);
		return (v == MODE_MODERN) ? MODE_MODERN : MODE_CLASSIC;
	}

	static function set_controlMode(v:Int):Int
	{
		FlxG.save.data.mobControlMode = (v == MODE_MODERN) ? MODE_MODERN : MODE_CLASSIC;
		return FlxG.save.data.mobControlMode;
	}

	public static var hitboxAlpha(get, set):Float;

	static function get_hitboxAlpha():Float
	{
		var v:Float = FlxG.save.data.mobHitboxAlpha;
		if (Math.isNaN(v))
			v = 0.30;
		return clampF(v, 0.05, 0.9);
	}

	static function set_hitboxAlpha(v:Float):Float
	{
		FlxG.save.data.mobHitboxAlpha = clampF(v, 0.05, 0.9);
		return FlxG.save.data.mobHitboxAlpha;
	}

	/** Índice do preset mais próximo (para o menu ciclar valores). */
	public static function nearestIndex(presets:Array<Float>, value:Float):Int
	{
		var best:Int = 0;
		var bestDiff:Float = Math.POSITIVE_INFINITY;
		for (i in 0...presets.length)
		{
			var diff:Float = Math.abs(presets[i] - value);
			if (diff < bestDiff)
			{
				bestDiff = diff;
				best = i;
			}
		}
		return best;
	}

	public static inline function clampF(v:Float, min:Float, max:Float):Float
	{
		return v < min ? min : (v > max ? max : v);
	}
}
