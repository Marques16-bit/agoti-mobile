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
 *   1. ve se existe o .astc e se a GPU aceita ASTC;
 *   2. manda os blocos comprimidos direto para a GPU (glCompressedTexImage2D);
 *   3. registra a textura no cache do Flixel com o MESMO nome do PNG, entao o resto do
 *      jogo (FlxSprite, atlas Sparrow...) usa a textura comprimida sem saber de nada.
 *
 * Se qualquer coisa falhar (GPU sem ASTC, arquivo ruim, erro de GL), cai no PNG normal --
 * exceto quando o APK foi gerado SO com ASTC (PNGs removidos no build): ai nao ha PNG para
 * cair, a opcao "Textures" do menu e ignorada e, se a GPU nao suportar, aparece um aviso.
 * Perdeu o contexto de GL (app foi para segundo plano)? As texturas sao recarregadas.
 *
 * Os dados no .astc sao PRE-MULTIPLICADOS pelo alpha (como o OpenFL espera).
 */
class CompressedTextures
{
	// GL_COMPRESSED_RGBA_ASTC_6x6_KHR
	static inline var GL_ASTC_6x6:Int = 0x93B4;

	static var checked:Bool = false;
	static var supported:Bool = false;
	static var failed:Map<String, Bool> = new Map();
	static var loaded:Map<String, String> = new Map(); // "x.png" -> "x.astc" (para recarregar)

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

	/** A GPU aceita ASTC LDR? */
	public static function isSupported():Bool
	{
		if (checked)
			return supported;
		checked = true;

		try
		{
			var ext:Array<String> = GL.getSupportedExtensions();
			supported = ext != null && ext.indexOf("GL_KHR_texture_compression_astc_ldr") >= 0 && FlxG.stage.context3D != null;
		}
		catch (e:Dynamic)
		{
			supported = false;
		}
		trace("ASTC suportado pela GPU: " + supported);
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

		if (!isSupported())
		{
			if (astcOnly)
				warnNoAstc();
			return;
		}

		if (FlxG.bitmap.checkCache(path))
			return; // ja esta no cache

		try
		{
			var bd:BitmapData = load(astcId);
			if (bd == null)
			{
				failed.set(path, true);
				trace("ASTC: arquivo invalido: " + astcId + (astcOnly ? " (APK so com ASTC: a imagem vai faltar)" : ""));
				return;
			}
			FlxG.bitmap.add(bd, false, path);
			loaded.set(path, astcId);
		}
		catch (e:Dynamic)
		{
			failed.set(path, true);
			trace("ASTC falhou em " + path + ": " + e);
		}
	}

	static var warned:Bool = false;

	/** APK so com ASTC numa GPU que nao aceita ASTC: avisa uma vez, claramente. */
	static function warnNoAstc():Void
	{
		if (warned)
			return;
		warned = true;

		var msg:String = "Este APK foi gerado SO com texturas ASTC, mas a GPU deste celular nao suporta ASTC.\n\n"
			+ "Gere o APK de novo com a opcao 'astc_remove_png' DESLIGADA (o APK leva os PNGs junto).";
		trace(msg);
		try
		{
			lime.app.Application.current.window.alert(msg, "Texturas ASTC nao suportadas");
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
		var glTex:Dynamic = Reflect.field(tex, "__textureID");
		if (glTex == null)
		{
			tex.dispose();
			return null;
		}

		// usa o "bind" do proprio OpenFL (mantem o cache de estado dele certo); se nao achar, GL direto
		var bind:Dynamic = Reflect.field(context, "__bindGLTexture2D");

		var data:UInt8Array = UInt8Array.fromBytes(bytes, 16, dataLen);

		if (bind != null)
			Reflect.callMethod(context, bind, [glTex]);
		else
			GL.bindTexture(GL.TEXTURE_2D, glTex);

		// Lime 7.9: (target, level, formato, largura, altura, borda, TAMANHO em bytes, dados)
		GL.compressedTexImage2D(GL.TEXTURE_2D, 0, GL_ASTC_6x6, w, h, 0, dataLen, data);
		GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_MIN_FILTER, GL.LINEAR);
		GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_MAG_FILTER, GL.LINEAR);
		GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_WRAP_S, GL.CLAMP_TO_EDGE);
		GL.texParameteri(GL.TEXTURE_2D, GL.TEXTURE_WRAP_T, GL.CLAMP_TO_EDGE);

		if (bind != null)
			Reflect.callMethod(context, bind, [null]);
		else
			GL.bindTexture(GL.TEXTURE_2D, null);

		var err:Int = GL.getError();
		if (err != 0)
		{
			trace("ASTC: erro de GL " + err + " em " + astcId);
			tex.dispose();
			return null;
		}

		return BitmapData.fromTexture(tex);
	}

	/** O contexto de GL foi recriado (app voltou do segundo plano): sobe as texturas de novo. */
	static function onContextRestored(_:RenderContext):Void
	{
		checked = false;
		if (!isSupported())
			return;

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
