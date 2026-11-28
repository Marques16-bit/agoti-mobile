package;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
#if FLX_TOUCH
import flixel.input.touch.FlxTouch;
#end

/** Um ponteiro (dedo ou mouse) em coordenadas de tela do jogo. */
typedef TouchPointer =
{
	var x:Float;
	var y:Float;
	var justPressed:Bool;
	var pressed:Bool;
	var justReleased:Bool;
}

/** Resultado de TouchUtil.poll(): toque simples ("tap") e/ou arrasto vertical em passos. */
typedef TouchPoll =
{
	var tap:Bool; // true no frame em que o dedo foi solto sem ter arrastado
	var x:Float; // posição do tap
	var y:Float;
	var steps:Int; // -1 = arrastou para baixo (item anterior), +1 = arrastou para cima (próximo)
}

/**
 * Junta toque (FlxG.touches) e mouse (FlxG.mouse) numa API só.
 * No Android o primeiro dedo também gera eventos de mouse; isso não atrapalha
 * porque os dois apontam para o mesmo lugar.
 */
class TouchUtil
{
	static var _tmp:FlxPoint = FlxPoint.get();

	// estado do arrasto/tap (um único dedo "principal")
	static var _tracking:Bool = false;
	static var _moved:Bool = false;
	static var _startX:Float = 0;
	static var _startY:Float = 0;
	static var _lastY:Float = 0;

	/** Todos os ponteiros ativos neste frame. */
	public static function pointers():Array<TouchPointer>
	{
		var list:Array<TouchPointer> = [];

		#if FLX_TOUCH
		if (FlxG.touches != null)
		{
			for (t in FlxG.touches.list)
			{
				list.push({
					x: t.screenX,
					y: t.screenY,
					justPressed: t.justPressed,
					pressed: t.pressed,
					justReleased: t.justReleased
				});
			}
		}
		#end

		#if FLX_MOUSE
		if (FlxG.mouse != null && (FlxG.mouse.pressed || FlxG.mouse.justPressed || FlxG.mouse.justReleased))
		{
			list.push({
				x: FlxG.mouse.screenX,
				y: FlxG.mouse.screenY,
				justPressed: FlxG.mouse.justPressed,
				pressed: FlxG.mouse.pressed,
				justReleased: FlxG.mouse.justReleased
			});
		}
		#end

		return list;
	}

	/** true se algum dedo/mouse começou a tocar neste frame. */
	public static function justPressed():Bool
	{
		for (p in pointers())
			if (p.justPressed)
				return true;
		return false;
	}

	/**
	 * Chame UMA vez por frame no update do menu. Detecta:
	 *  - tap: dedo solto sem ter se movido mais que ~24 px;
	 *  - steps: arrasto vertical (a cada `dragStep` pixels vira 1 passo).
	 */
	public static function poll(dragStep:Float = 70):TouchPoll
	{
		var ev:TouchPoll = {
			tap: false,
			x: 0,
			y: 0,
			steps: 0
		};

		var list:Array<TouchPointer> = pointers();
		var p:Null<TouchPointer> = null;
		for (q in list)
		{
			if (q.justPressed || q.pressed || q.justReleased)
			{
				p = q;
				break;
			}
		}

		if (p == null)
		{
			_tracking = false;
			return ev;
		}

		if (p.justPressed)
		{
			_tracking = true;
			_moved = false;
			_startX = p.x;
			_startY = p.y;
			_lastY = p.y;
		}

		if (!_tracking)
			return ev;

		if (p.pressed)
		{
			if (Math.abs(p.x - _startX) > 24 || Math.abs(p.y - _startY) > 24)
				_moved = true;

			var dy:Float = p.y - _lastY;
			if (Math.abs(dy) >= dragStep)
			{
				ev.steps = dy > 0 ? -1 : 1;
				_lastY = p.y;
				_moved = true;
			}
		}

		if (p.justReleased)
		{
			if (!_moved)
			{
				ev.tap = true;
				ev.x = p.x;
				ev.y = p.y;
			}
			_tracking = false;
		}

		return ev;
	}

	/**
	 * O ponto (x, y) está sobre o objeto? `pad` aumenta a área de toque em todos os lados.
	 * Usa a posição de tela do objeto (respeita scrollFactor e a câmera).
	 */
	public static function hits(x:Float, y:Float, obj:FlxObject, pad:Float = 0, ?cam:FlxCamera):Bool
	{
		if (obj == null || !obj.alive || !obj.exists)
			return false;

		obj.getScreenPosition(_tmp, cam);
		return x >= _tmp.x - pad && x <= _tmp.x + obj.width + pad && y >= _tmp.y - pad && y <= _tmp.y + obj.height + pad;
	}

	/**
	 * Índice da linha de menu (Alphabet) tocada em `y`, ou -1.
	 * A área de toque é a faixa horizontal inteira da linha (fácil de acertar com o dedo).
	 */
	public static function rowAt(group:FlxTypedGroup<Alphabet>, y:Float):Int
	{
		var best:Int = -1;
		var bestDist:Float = 58;

		for (i in 0...group.members.length)
		{
			var item:Alphabet = group.members[i];
			if (item == null || !item.alive || !item.visible)
				continue;

			var dist:Float = Math.abs(y - (item.y + 55));
			if (dist < bestDist)
			{
				bestDist = dist;
				best = i;
			}
		}
		return best;
	}

	/** Feedback visual de toque em sprites normais: "afunda" e volta com um quique. */
	public static function bump(spr:FlxSprite):Void
	{
		if (spr == null)
			return;

		spr.scale.set(0.9, 0.9);
		FlxTween.tween(spr.scale, {x: 1, y: 1}, 0.2, {ease: FlxEase.backOut});
	}

	/** Feedback visual em grupos (Alphabet): pisca a opacidade. */
	public static function flash(obj:FlxSprite):Void
	{
		if (obj == null)
			return;

		obj.alpha = 0.35;
		FlxTween.tween(obj, {alpha: 1}, 0.22);
	}
}
