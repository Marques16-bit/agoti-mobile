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

	/** Presets de opacidade do brilho da hitbox ao tocar (o menu so mostra letras). */
	public static final ALPHA_PRESETS:Array<Float> = [0.30, 0.50, 0.75, 1.0];
	public static final ALPHA_NAMES:Array<String> = ["Low", "Medium", "High", "Max"];

	// Layout Moderno: distancia (em pixels do jogo) entre as setas do jogador
	public static inline var MODERN_SPACING:Float = 200;

	/** Chame uma vez depois de FlxG.save.bind() (feito em KadeEngineData.initSave). */
	public static function init():Void
	{
		var d:Dynamic = FlxG.save.data;

		if (d.mobControlMode == null)
			d.mobControlMode = MODE_CLASSIC;
		if (d.mobHitboxAlpha == null)
			d.mobHitboxAlpha = 0.75;
		if (d.mobModernDown == null)
			d.mobModernDown = true;
		if (d.mobAstc == null)
			d.mobAstc = true;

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
			v = 0.75;
		return clampF(v, 0.05, 1.0);
	}

	static function set_hitboxAlpha(v:Float):Float
	{
		FlxG.save.data.mobHitboxAlpha = clampF(v, 0.05, 1.0);
		return FlxG.save.data.mobHitboxAlpha;
	}

	/** No layout Moderno a rolagem das notas fica para BAIXO (como no FNF do celular). */
	public static var modernDownscroll(get, set):Bool;

	static function get_modernDownscroll():Bool
	{
		return FlxG.save.data.mobModernDown != false;
	}

	static function set_modernDownscroll(v:Bool):Bool
	{
		FlxG.save.data.mobModernDown = v;
		return v;
	}

	/** Usar texturas ASTC quando o APK tiver arquivos .astc e a GPU suportar. */
	public static var astcEnabled(get, set):Bool;

	static function get_astcEnabled():Bool
	{
		return FlxG.save.data.mobAstc != false;
	}

	static function set_astcEnabled(v:Bool):Bool
	{
		FlxG.save.data.mobAstc = v;
		return v;
	}

	// ---------------- layout Moderno ----------------

	/** x (borda esquerda) da seta da lane i no layout Moderno: as 4 setas ficam centralizadas na tela. */
	public static function modernArrowX(i:Int):Float
	{
		var span:Float = MODERN_SPACING * 3 + Note.swagWidth;
		return (FlxG.width - span) / 2 + MODERN_SPACING * i;
	}

	/** x da seta do jogador no layout padrao do Kade. */
	public static function defaultPlayerArrowX(i:Int):Float
	{
		return FlxG.width / 2 + 50 + Note.swagWidth * i;
	}

	/** Quanto mover (em x) a seta/nota do jogador da lane i para ir do layout padrao ao Moderno. */
	public static function modernShiftX(i:Int):Float
	{
		return modernArrowX(i) - defaultPlayerArrowX(i);
	}

	/**
	 * Zona de toque da lane i (x e largura, em pixels do jogo).
	 * Classico: 4 colunas iguais na tela. Moderno: uma faixa centralizada em cada seta.
	 * As zonas sao coladas uma na outra (sem buracos entre elas).
	 */
	public static function laneZone(i:Int, modern:Bool):{x:Float, w:Float}
	{
		if (modern)
		{
			var pad:Float = (MODERN_SPACING - Note.swagWidth) / 2;
			return {x: modernArrowX(i) - pad, w: MODERN_SPACING};
		}

		var w:Float = FlxG.width / 4;
		return {x: w * i, w: w};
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
