package;

import openfl.display.BlendMode;
import openfl.text.TextFormat;
import openfl.display.Application;
import flixel.util.FlxColor;
import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxState;
import openfl.Assets;
import openfl.Lib;
import openfl.display.FPS;
import openfl.display.Sprite;
import openfl.events.Event;

class Main extends Sprite
{
	var gameWidth:Int = 1280; // Width of the game in pixels (might be less / more in actual pixels depending on your zoom).
	var gameHeight:Int = 720; // Height of the game in pixels (might be less / more in actual pixels depending on your zoom).
	var initialState:Class<FlxState> = TitleState; // The FlxState the game starts with.
	var zoom:Float = -1; // If -1, zoom is automatically calculated to fit the window dimensions.
	var framerate:Int = 120; // How many frames per second the game should run at.
	var skipSplash:Bool = true; // Whether to skip the flixel splash screen that appears in release mode.
	var startFullscreen:Bool = false; // Whether to start the game in fullscreen on desktop targets

	public static var watermarks = true; // Whether to put Kade Engine liteartly anywhere

	// You can pretty much ignore everything from here on - your code should go in your states.

	public static function main():Void
	{

		// quick checks 

		Lib.current.addChild(new Main());
	}

	public function new()
	{
		super();

		if (stage != null)
		{
			init();
		}
		else
		{
			addEventListener(Event.ADDED_TO_STAGE, init);
		}
	}

	private function init(?E:Event):Void
	{
		if (hasEventListener(Event.ADDED_TO_STAGE))
		{
			removeEventListener(Event.ADDED_TO_STAGE, init);
		}

		setupGame();
	}

	private function setupGame():Void
	{
		var stageWidth:Int = Lib.current.stage.stageWidth;
		var stageHeight:Int = Lib.current.stage.stageHeight;

		#if mobile
		// Celular: o jogo sempre roda em 1280x720 (o layout todo foi desenhado assim).
		// O modo de escala padrao do Flixel mantem a proporcao e deixa faixas pretas
		// nas laterais em telas mais largas (20:9, etc), sem distorcer nada.
		// 60 FPS e o limite seguro para celulares fracos.
		zoom = 1;
		framerate = 60;
		#else
		if (zoom == -1)
		{
			var ratioX:Float = stageWidth / gameWidth;
			var ratioY:Float = stageHeight / gameHeight;
			zoom = Math.min(ratioX, ratioY);
			gameWidth = Math.ceil(stageWidth / zoom);
			gameHeight = Math.ceil(stageHeight / zoom);
		}
		#end

		#if !debug
		initialState = TitleState;
		#end

		game = new FlxGame(gameWidth, gameHeight, initialState, zoom, framerate, framerate, skipSplash, startFullscreen);

		addChild(game);

		TouchUtil.init();

		#if mobile
		CompressedTextures.init();
		#end

		#if mobile
		// Celular: se o jogo der erro, mostra o erro na tela (e salva em crash.txt) em vez de
		// fechar sem avisar. Tire um print dessa tela e mande.
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
		#end

		#if !mobile
		fpsCounter = new FPS(10, 3, 0xFFFFFF);
		addChild(fpsCounter);
		toggleFPS(FlxG.save.data.fps);

		#end
	}

	var game:FlxGame;

	var fpsCounter:FPS;

	#if mobile
	static var crashShown:Bool = false;

	function onCrash(e:openfl.events.UncaughtErrorEvent):Void
	{
		e.preventDefault();
		e.stopImmediatePropagation();

		if (crashShown)
			return;
		crashShown = true;

		var text:String = "Erro: " + Std.string(e.error) + "\n\n" + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
		trace(text);

		try
		{
			sys.io.File.saveContent(lime.system.System.applicationStorageDirectory + "crash.txt", text);
		}
		catch (_:Dynamic) {}

		lime.app.Application.current.window.alert(text, "Erro no jogo - tire um print");
	}
	#end

	public function toggleFPS(fpsEnabled:Bool):Void {
		// no celular o contador de FPS nao existe (fpsCounter == null)
		if (fpsCounter != null)
			fpsCounter.visible = fpsEnabled;
	}

	public function changeFPSColor(color:FlxColor)
	{
		if (fpsCounter != null)
			fpsCounter.textColor = color;
	}

	public function setFPSCap(cap:Float)
	{
		openfl.Lib.current.stage.frameRate = cap;
	}

	public function getFPSCap():Float
	{
		return openfl.Lib.current.stage.frameRate;
	}

	public function getFPS():Float
	{
		// sem contador (celular): usa o limite de FPS configurado
		if (fpsCounter == null)
			return openfl.Lib.current.stage.frameRate;
		return fpsCounter.currentFPS;
	}
}
