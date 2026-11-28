package;

import flixel.FlxG;

/**
 * Estado das hitboxes virtuais. MobileControls escreve aqui a cada frame e
 * Controls.hx lê (LEFT/DOWN/UP/RIGHT = faixas 0/1/2/3).
 *
 * Fora da PlayState (ou no PC sem MobileControls) tudo fica false, então não
 * muda nada no comportamento normal do jogo.
 */
class MobileInput
{
	// faixas: 0 = LEFT, 1 = DOWN, 2 = UP, 3 = RIGHT
	static var down:Array<Bool> = [false, false, false, false];
	static var justDown:Array<Bool> = [false, false, false, false];
	static var justUp:Array<Bool> = [false, false, false, false];

	static var pauseJust:Bool = false;

	public static inline function isDown(lane:Int):Bool
	{
		return down[lane];
	}

	public static inline function isJustDown(lane:Int):Bool
	{
		return justDown[lane];
	}

	public static inline function isJustUp(lane:Int):Bool
	{
		return justUp[lane];
	}

	/** Botão de pausa da tela OU botão "voltar" do Android. */
	public static function pauseJustPressed():Bool
	{
		#if android
		if (FlxG.android != null && FlxG.android.justReleased.BACK)
			return true;
		#end
		return pauseJust;
	}

	/** Chamado pelo MobileControls todo frame. */
	public static function set(lane:Int, isDownNow:Bool):Void
	{
		justDown[lane] = isDownNow && !down[lane];
		justUp[lane] = !isDownNow && down[lane];
		down[lane] = isDownNow;
	}

	public static function setPause(v:Bool):Void
	{
		pauseJust = v;
	}

	/** Zera tudo (ao abrir pausa/game over, trocar de estado, etc). */
	public static function clear():Void
	{
		for (i in 0...4)
		{
			down[i] = false;
			justDown[i] = false;
			justUp[i] = false;
		}
		pauseJust = false;
	}
}
