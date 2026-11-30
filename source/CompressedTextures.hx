package;

#if mobile
import flixel.FlxG;
import lime.graphics.RenderContext;
import lime.graphics.opengl.GL;
import lime.utils.UInt8Array;
import openfl.display.BitmapData;
import openfl.display3D.Context3DTextureFormat;

/**
 * Texturas ASTC 6x6 (so no celular).
 *
 * No BUILD (GitHub Actions) cada PNG de assets/.../images/ vira um .astc ao lado dele
 * (script .github/scripts/astc_compress.py). Aqui, quando o jogo pede uma imagem
 * (Paths.image), este codigo:
 *   1. ve se existe o .astc;
 *   2. manda os blocos comprimidos direto para a GPU (glCompressedTexImage2D);
 *   3. registra a textura no cache do Flixel com o MESMO nome do PNG, entao o resto do
 *      jogo (FlxSprite, atlas Sparrow...) usa a textura comprimida sem saber de nada.
 *
 * DETECCAO: nao confiamos so na lista de extensoes (no Lime ela pode vir com outros nomes).
 * Se a lista nao mostrar ASTC, fazemos um TESTE de verdade: subimos um bloco 6x6 e vemos se a
 * GPU reclama. Num APK "so ASTC" (PNGs removidos no build) a gente simplesmente TENTA subir a
 * textura, mesmo que a deteccao diga "nao"; o aviso so aparece se o envio falhar de verdade.
 *
 * Com PNG de reserva no APK: se o ASTC nao funcionar, usa o PNG. Se a GPU perder o contexto
 * (app foi para segundo plano), as texturas sao recarregadas.
 *
 * Os dados no .astc sao PRE-MULTIPLICADOS pelo alpha (como o OpenFL espera).
 */
class CompressedTextures
{
	// GL_COMPRESSED_RGBA_ASTC_6x6_KHR
	static inline var GL_ASTC_6x6:Int = 0x93B4;

	static var checked:Bool = false;
	static var supported:Bool = false;
	static var diag:String = "";
	static var failed:Map<String, Bool> = new Map();
	static var loaded:Map<String, String> = new Map(); // "x.png" -> "x.astc" (para recarregar)
	static var warned:Bool = false;

	public static function init():Void
	{
		try
		{
			lime.app.Application.current.window.onRenderContextRestored.add(onContextRestored);
		}
		catch (e:Dynamic)
		{
			trace("ASTC: nao consegui ouvir a restauracao do contexto GL: " + e);
		}
	}

	/** A GPU aceita ASTC LDR? (lista de extensoes OU teste real de envio) */
	public static function isSupported():Bool
	{
		if (checked)
			return supported;

		var context = FlxG.stage.context3D;
		if (context == null)
		{
			diag = "context3D ainda nao esta pronto";
			return false; // nao guarda: tenta de novo na proxima
		}

		checked = true;
		supported = false;
		diag = "";

		// 1) lista de extensoes: aceita qualquer nome que tenha "astc" (com ou sem prefixo GL_/WEBGL_)
		try
		{
			var ext:Array<String> = GL.getSupportedExtensions();
			var found:Array<String> = [];
			if (ext != null)
			{
				for (e in ext)
					if (e != null && e.toLowerCase().indexOf("astc") >= 0)
						found.push(e);
			}
			diag = "extensoes=" + (ext == null ? "nulo" : Std.string(ext.length)) + " astc=[" + found.join(",") + "]";
			supported = found.length > 0;
		}
		catch (e:Dynamic)
		{
			diag = "erro ao listar extensoes: " + e;
		}

		// 2) teste de verdade: sobe um bloco 6x6 e ve se a GPU reclama
		if (!supported)
		{
			try
			{
				var tex = context.createRectangleTexture(6, 6, Context3DTextureFormat.BGRA, false);
				var ok:Bool = uploadAstc(context, tex, 6, 6, 16, new UInt8Array(16));
				tex.dispose();
				supported = ok;
				diag += " teste=" + (ok ? "ok" : "falhou");
			}
			catch (e:Dynamic)
			{
				diag += " teste-erro=" + e;
			}
		}

		trace("ASTC suportado pela GPU: " + supported + " (" + diag + ")");
		return supported;
	}

	/**
	 * Chamado por Paths.image(). Se existir o .astc desse PNG, deixa a textura comprimida
	 * pronta no cache do Flixel; senao nao faz nada (o PNG e carregado normalmente).
	 */
	public static function prepare(path:String):Void
	{
		if (FlxG.save == null || FlxG.save.data == null)
			return;
		if (path == null || !StringTools.endsWith(path, ".png"))
			return;
		if (failed.exists(path))
			return;

		var astcId:String = path.substr(0, path.length - 4) + ".astc";
		if (!lime.utils.Assets.exists(astcId))
			return; // esse PNG nao foi convertido (pequeno, fora de /images/...): usa o PNG normal

		// APK "so ASTC": o PNG foi removido no build, entao NAO ha plano B e a opcao do menu e ignorada
		var astcOnly:Bool = !lime.utils.Assets.exists(path);

		if (!astcOnly && !MobileSettings.astcEnabled)
			return;

		// com PNG de reserva, so usa ASTC se a GPU aceitar; sem PNG, TENTA de qualquer jeito
		if (!isSupported() && !astcOnly)
			return;

		if (FlxG.bitmap.checkCache(path))
			return; // ja esta no cache

		try
		{
			var bd:BitmapData = load(astcId);
			if (bd == null)
			{
				failed.set(path, true);
				trace("ASTC: nao consegui carregar " + astcId);
				if (astcOnly)
					warnNoAstc(astcId);
				return;
			}
			FlxG.bitmap.add(bd, false, path);
			loaded.set(path, astcId);
		}
		catch (e:Dynamic)
		{
			failed.set(path, true);
			trace("ASTC falhou em " + path + ": " + e);
			if (astcOnly)
				warnNoAstc(astcId + " (" + e + ")");
		}
	}

	/** APK so com ASTC e o envio para a GPU falhou de verdade: avisa uma vez, com detalhes. */
	static function warnNoAstc(detail:String):Void
	{
		if (warned)
			return;
		warned = true;

		var msg:String = "Este APK foi gerado SO com texturas ASTC e nao consegui subir uma textura para a GPU.\n\n"
			+ "Arquivo: " + detail + "\nDetalhes: " + diag + "\n\n"
			+ "Gere o APK de novo com 'astc_remove_png' DESLIGADA (o APK leva os PNGs junto) e me mande um print desta tela.";
		trace(msg);
		try
		{
			lime.app.Application.current.window.alert(msg, "Texturas ASTC");
		}
		catch (e:Dynamic) {}
	}

	/** Le o .astc e cria um BitmapData cuja textura ja esta na GPU, comprimida. */
	static function load(astcId:String):BitmapData
	{
		var bytes = lime.utils.Assets.getBytes(astcId);
		if (bytes == null || bytes.length < 16)
			return null;

		// cabecalho .astc: magic 13 AB A1 5C | bloco x,y,z | largura/altura/profundidade (3 bytes cada)
		if (bytes.get(0) != 0x13 || bytes.get(1) != 0xAB || bytes.get(2) != 0xA1 || bytes.get(3) != 0x5C)
			return null;
		if (bytes.get(4) != 6 || bytes.get(5) != 6 || bytes.get(6) != 1)
			return null; // so ASTC 6x6

		var w:Int = bytes.get(7) | (bytes.get(8) << 8) | (bytes.get(9) << 16);
		var h:Int = bytes.get(10) | (bytes.get(11) << 8) | (bytes.get(12) << 16);
		if (w <= 0 || h <= 0)
			return null;

		var dataLen:Int = Math.ceil(w / 6) * Math.ceil(h / 6) * 16;
		if (bytes.length < 16 + dataLen)
			return null;

		var context = FlxG.stage.context3D;
		if (context == null)
			return null;

		// textura do OpenFL (para ele cuidar do filtro, do desenho e de liberar depois)
		var tex = context.createRectangleTexture(w, h, Context3DTextureFormat.BGRA, false);
		var data:UInt8Array = UInt8Array.fromBytes(bytes, 16, dataLen);

		if (!uploadAstc(context, tex, w, h, dataLen, data))
		{
			tex.dispose();
			return null;
		}

		return BitmapData.fromTexture(tex);
	}

	/**
	 * Sobe os blocos ASTC para a textura. Devolve false se a GPU der erro de GL.
	 * Usa o "bind" do proprio OpenFL (mantem o cache de estado dele certo); se nao achar, GL direto.
	 */
	static function uploadAstc(context:Dynamic, tex:Dynamic, w:Int, h:Int, dataLen:Int, data:UInt8Array):Bool
	{
		var glTex:Dynamic = Reflect.field(tex, "__textureID");
		if (glTex == null)
		{
			diag += " (sem __textureID)";
			return false;
		}

		var bind:Dynamic = Reflect.field(context, "__bindGLTexture2D");

		// limpa erros antigos do GL (de outras partes do jogo) para nao dar falso negativo
		var guard:Int = 0;
		while (GL.getError() != 0 && guard < 16)
			guard++;

		if (bind != null)
			Reflect.callMethod(context, bind, [glTex]);
		else
			GL.bindTexture(GL.TEXTURE_2D, glTex);

		// Lime 7.9: (target, level, formato, largura, altura, borda, TAMANHO em bytes, dados)
		GL.compressedTexImage2D(GL.TEXTURE_2D, 0, GL_ASTC_6x6, w, h, 0, dataLen, data);
		var err:Int = GL.getError();

		if (err == 0)
		{
			GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_MIN_FILTER, GL.LINEAR);
			GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_MAG_FILTER, GL.LINEAR);
			GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_WRAP_S, GL.CLAMP_TO_EDGE);
			GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_WRAP_T, GL.CLAMP_TO_EDGE);
		}

		if (bind != null)
			Reflect.callMethod(context, bind, [null]);
		else
			GL.bindTexture(GL.TEXTURE_2D, null);

		if (err != 0)
		{
			diag += " (erro GL " + err + ")";
			trace("ASTC: erro de GL " + err + " ao subir uma textura " + w + "x" + h);
			return false;
		}
		return true;
	}

	/** O contexto de GL foi recriado (app voltou do segundo plano): sobe as texturas de novo. */
	static function onContextRestored(_:RenderContext):Void
	{
		checked = false;
		isSupported();

		for (path => astcId in loaded)
		{
			try
			{
				var g = FlxG.bitmap.get(path);
				if (g == null)
					continue;
				var bd:BitmapData = load(astcId);
				if (bd != null)
					g.bitmap = bd;
			}
			catch (e:Dynamic)
			{
				trace("ASTC: falha ao recarregar " + path + ": " + e);
			}
		}
	}
}
#else
/** No PC nao ha ASTC: tudo vira "nao faz nada". */
class CompressedTextures
{
	public static function init():Void {}

	public static function prepare(path:String):Void {}
}
#end
