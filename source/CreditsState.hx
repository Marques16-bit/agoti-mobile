package;

import Controls.KeyboardScheme;
import Controls.Control;
import flash.text.TextField;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxGridOverlay;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import lime.utils.Assets;

class CreditsState extends MusicBeatState
{
	var selector:FlxText;
	var curSelected:Int = 0;

	var controlsStrings:Array<String> = [];
	private var grpControls:FlxTypedGroup<Alphabet>;

	var bg:FlxSprite;

	var backBtn:MobileButton;

	override function create()
	{
		controlsStrings = CoolUtil.coolStringFile('AGOTI - MUSIC' + "\n" + "SUGARRATIO - ART" + "\n" + 'BRIGHTFYRE - PROGRAMMING' + "\n" + 'KULLIX - CHARTING');
		
		trace(controlsStrings);

		var menuBG:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuBGBlue'));
		menuBG.setGraphicSize(Std.int(menuBG.width * 1.1));
		menuBG.updateHitbox();
		menuBG.screenCenter();
		menuBG.antialiasing = true;
		add(menuBG);

		grpControls = new FlxTypedGroup<Alphabet>();
		add(grpControls);

		for (i in 0...controlsStrings.length)
		{
				var controlLabel:Alphabet = new Alphabet(0, (70 * i) + 30, controlsStrings[i], true, false);
				controlLabel.isMenuItem = true;
				controlLabel.targetY = i;
				grpControls.add(controlLabel);
			// DONT PUT X IN THE FIRST PARAMETER OF new ALPHABET() !!
		}

		// celular: botao de voltar na tela (o botao voltar do Android tambem funciona)
		if (MobileSettings.ENABLED)
		{
			backBtn = new MobileButton(12, FlxG.height - 66, 150, 52, "BACK", 0xFF8A2BE2);
			add(backBtn);
		}

		super.create();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		// ---- toque: tocar numa linha seleciona; tocar na selecionada abre o link; arrastar rola ----
		var touchAccept:Bool = false;
		var touchBack:Bool = false;
		var ev = TouchUtil.poll();

		if (ev.steps != 0)
			changeSelection(ev.steps);

		if (ev.tap)
		{
			if (backBtn != null && backBtn.tapped(ev))
			{
				touchBack = true;
			}
			else
			{
				var row:Int = TouchUtil.rowAt(grpControls, ev.y);
				if (row >= 0)
				{
					if (row == curSelected)
					{
						touchAccept = true;
						TouchUtil.flash(grpControls.members[row]);
					}
					else
						changeSelection(row - curSelected);
				}
			}
		}

			if (controls.BACK || touchBack)
				FlxG.switchState(new MainMenuState());
			if (controls.UP_P)
				changeSelection(-1);
			if (controls.DOWN_P)
				changeSelection(1);
	

			if (controls.ACCEPT || touchAccept)
			{
				switch(curSelected)
				{
					case 0:
						#if (linux && !mobile)
						Sys.command('/usr/bin/xdg-open', ["https://www.youtube.com/channel/UCPM7_b1BzPxOerSEJmKxZCw", "&"]);
						#else
						FlxG.openURL('https://www.youtube.com/channel/UCPM7_b1BzPxOerSEJmKxZCw');
						#end
						
					case 1:
						#if (linux && !mobile)
						Sys.command('/usr/bin/xdg-open', ["https://www.youtube.com/channel/UC4-mqbe0P-NaWya4W79k5rg", "&"]);
						#else
						FlxG.openURL('https://www.youtube.com/channel/UC4-mqbe0P-NaWya4W79k5rg');
						#end
					case 2:
						#if (linux && !mobile)
						Sys.command('/usr/bin/xdg-open', ["https://linktr.ee/BrightFyre", "&"]);
						#else
						FlxG.openURL('https://linktr.ee/BrightFyre');
						#end
					case 3:
						#if (linux && !mobile)
						Sys.command('/usr/bin/xdg-open', ["https://www.youtube.com/channel/UCdJKWxltBKHdOltbvi6SGQg", "&"]);
						#else
						FlxG.openURL('https://www.youtube.com/channel/UCdJKWxltBKHdOltbvi6SGQg');
						#end
				}
			}
	}

	var isSettingControl:Bool = false;

	function changeSelection(change:Int = 0)
	{
		#if !switch
		// NGio.logEvent('Fresh');
		#end
		
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		curSelected += change;

		if (curSelected < 0)
			curSelected = grpControls.length - 1;
		if (curSelected >= grpControls.length)
			curSelected = 0;

		// selector.y = (70 * curSelected) + 30;

		var bullShit:Int = 0;

		for (item in grpControls.members)
		{
			item.targetY = bullShit - curSelected;
			bullShit++;

			item.alpha = 0.6;
			// item.setGraphicSize(Std.int(item.width * 0.8));

			if (item.targetY == 0)
			{
				item.alpha = 1;
				// item.setGraphicSize(Std.int(item.width));
			}
		}
	}
}
