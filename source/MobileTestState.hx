package;

import TouchUtil;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Tela de TESTE DE CONTROLES (Options -> Mobile Settings -> Test Controls).
 *
 * Mostra as colunas de toque do modo Classic ou Modern exatamente como na musica:
 *  - a moldura azul e a TELA DO JOGO: so dentro dela os toques contam;
 *  - as setas mostram onde ficam os alvos; ao tocar a coluna acende e a seta fica colorida;
 *  - notas de teste caem; toque na coluna quando chegarem na seta (conta acertos e erros);
 *  - deslize o dedo por varias colunas para testar o "pegar a seta do lado".
 * Botoes: CLASSIC / MODERN trocam o modo na hora; NOTES liga/desliga as notas de teste.
 * Sair: botao II (canto superior direito) ou o botao voltar do Android.
 */
class MobileTestState extends MusicBeatState
{
	static inline var NOTE_SPEED:Float = 380; // pixels por segundo
	static inline var SPAWN_EVERY:Float = 0.6; // segundos

	var layer:FlxGroup; // tudo que depende do modo (colunas, setas, notas)
	var touch:MobileControls;

	var idle:Array<MobileArrow> = [];
	var lit:Array<MobileArrow> = [];
	var notes:Array<{spr:MobileArrow, lane:Int}> = [];

	var btnClassic:MobileButton;
	var btnModern:MobileButton;
	var btnNotes:MobileButton;
	var info:FlxText;

	var modern:Bool = false;
	var scrollDown:Bool = false;
	var notesOn:Bool = true;
	var strumY:Float = 50;
	var spawnTimer:Float = 0.4;
	var hits:Int = 0;
	var misses:Int = 0;

	override function create()
	{
		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF14141C);
		bg.scrollFactor.set();
		add(bg);

		// moldura = limite da tela do jogo (onde os toques contam)
		var t:Int = 4;
		for (r in [
			{x: 0, y: 0, w: FlxG.width, h: t},
			{x: 0, y: FlxG.height - t, w: FlxG.width, h: t},
			{x: 0, y: 0, w: t, h: FlxG.height},
			{x: FlxG.width - t, y: 0, w: t, h: FlxG.height}
		])
		{
			var line:FlxSprite = new FlxSprite(r.x, r.y).makeGraphic(r.w, r.h, 0xFF4B5BD6);
			line.scrollFactor.set();
			add(line);
		}

		layer = new FlxGroup();
		add(layer);

		btnClassic = new MobileButton(16, 250, 160, 48, "CLASSIC", 0xFF4B5BD6, 20);
		btnModern = new MobileButton(16, 306, 160, 48, "MODERN", 0xFF4B5BD6, 20);
		btnNotes = new MobileButton(16, 362, 160, 48, "NOTES", 0xFFB06A00, 20);
		add(btnClassic);
		add(btnModern);
		add(btnNotes);

		info = new FlxText(16, 16, 280, "", 20);
		info.setFormat("VCR OSD Mono", 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		info.scrollFactor.set();
		add(info);

		var hint:FlxText = new FlxText(16, FlxG.height - 44, 460, "Exit: II (top right) or Back", 18);
		hint.setFormat("VCR OSD Mono", 18, FlxColor.GRAY, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hint.scrollFactor.set();
		add(hint);

		modern = MobileSettings.controlMode == MobileSettings.MODE_MODERN;
		rebuild();

		super.create();
	}

	/** (Re)monta colunas, setas e notas de acordo com o modo atual. */
	function rebuild():Void
	{
		for (m in layer.members)
			if (m != null)
				m.destroy();
		layer.clear();
		idle = [];
		lit = [];
		notes = [];
		hits = 0;
		misses = 0;
		MobileInput.clear();

		// mesma regra do jogo: Moderno usa a rolagem do menu; Classic usa o downscroll normal
		scrollDown = modern ? MobileSettings.modernDownscroll : (FlxG.save.data.downscroll == true);
		strumY = scrollDown ? FlxG.height - 165 : 50;

		touch = new MobileControls(FlxG.camera, modern, scrollDown);
		touch.blockers = [{x: 8, y: 240, w: 180, h: 180}];
		layer.add(touch);

		var size:Int = Std.int(Note.swagWidth);
		for (i in 0...4)
		{
			var x:Float = modern ? MobileSettings.modernArrowX(i) : MobileSettings.defaultPlayerArrowX(i);

			var base:MobileArrow = new MobileArrow(x, strumY, size, 0xFF8A98A3, i);
			base.alpha = 0.55;
			layer.add(base);
			idle.push(base);

			var on:MobileArrow = new MobileArrow(x, strumY, size, MobileControls.LANE_COLORS[i], i);
			on.alpha = 0;
			layer.add(on);
			lit.push(on);
		}

		btnClassic.setText(modern ? "CLASSIC" : "CLASSIC *");
		btnModern.setText(modern ? "MODERN *" : "MODERN");
		btnNotes.setText(notesOn ? "NOTES ON" : "NOTES OFF");
	}

	function setMode(isModern:Bool):Void
	{
		if (modern == isModern)
			return;
		modern = isModern;
		MobileSettings.controlMode = isModern ? MobileSettings.MODE_MODERN : MobileSettings.MODE_CLASSIC;
		FlxG.save.flush();
		rebuild();
	}

	function spawnNote():Void
	{
		var lane:Int = FlxG.random.int(0, 3);
		var size:Int = Std.int(Note.swagWidth);
		var x:Float = modern ? MobileSettings.modernArrowX(lane) : MobileSettings.defaultPlayerArrowX(lane);
		var y:Float = scrollDown ? -size : FlxG.height + size;

		var n:MobileArrow = new MobileArrow(x, y, size, MobileControls.LANE_COLORS[lane], lane);
		layer.add(n);
		notes.push({spr: n, lane: lane});
	}

	function removeNote(i:Int):Void
	{
		var n = notes[i];
		layer.remove(n.spr, true);
		n.spr.destroy();
		notes.splice(i, 1);
	}

	function goBack():Void
	{
		FlxG.save.flush();
		FlxG.switchState(new OptionsMenu());
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var ev = TouchUtil.poll(100000);

		if (btnClassic.tapped(ev))
			setMode(false);
		else if (btnModern.tapped(ev))
			setMode(true);
		else if (btnNotes.tapped(ev))
		{
			notesOn = !notesOn;
			btnNotes.setText(notesOn ? "NOTES ON" : "NOTES OFF");
			if (!notesOn)
				while (notes.length > 0)
					removeNote(notes.length - 1);
		}

		if (MobileInput.pauseJustPressed() || controls.BACK)
		{
			goBack();
			return;
		}

		// setas acendem quando a coluna esta tocada
		for (i in 0...4)
			lit[i].alpha = MobileInput.isDown(i) ? 1 : 0;

		// notas de teste
		if (notesOn)
		{
			spawnTimer -= elapsed;
			if (spawnTimer <= 0)
			{
				spawnNote();
				spawnTimer = SPAWN_EVERY;
			}
		}

		var i:Int = notes.length - 1;
		while (i >= 0)
		{
			var n = notes[i];
			n.spr.y += (scrollDown ? 1 : -1) * NOTE_SPEED * elapsed;
			var dist:Float = Math.abs(n.spr.y - strumY);
			var passed:Bool = scrollDown ? (n.spr.y > strumY + 90) : (n.spr.y < strumY - 90);

			if (MobileInput.isJustDown(n.lane) && dist < 80)
			{
				hits++;
				removeNote(i);
			}
			else if (passed)
			{
				misses++;
				removeNote(i);
			}
			i--;
		}

		var pressed:String = "";
		var names:Array<String> = ["L", "D", "U", "R"];
		for (k in 0...4)
			pressed += MobileInput.isDown(k) ? names[k] + " " : ". ";

		info.text = "Mode: " + (modern ? "MODERN" : "CLASSIC") + "\nScroll: " + (scrollDown ? "down" : "up") + "\nPressed: " + pressed + "\nHits: " + hits
			+ "  Misses: " + misses;
	}
}
