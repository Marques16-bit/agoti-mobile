package;

import openfl.utils.Assets as OpenFlAssets;

/**
 * Resolve IDs de assets ignorando maiusculas/minusculas.
 *
 * No Windows "Songs/Agoti/inst.ogg" e "songs/agoti/Inst.ogg" sao o mesmo arquivo; no Android
 * (e no Linux) NAO sao, e o asset "nao existe". Como o mod foi feito no PC, e comum ter
 * pastas/arquivos com caixa diferente da que o codigo pede (ex.: a musica nao carrega).
 *
 * `fix(id)` devolve o ID real do asset quando so a caixa difere; se o ID ja existe (ou nao
 * existe de nenhum jeito) devolve o mesmo ID, entao nao muda nada para quem ja esta certo.
 */
class AssetCase
{
	static var table:Map<String, String>; // "biblioteca:caminho" em minusculas -> ID real
	static var cache:Map<String, String> = new Map();

	public static function fix(id:String):String
	{
		if (id == null)
			return id;

		var cached:String = cache.get(id);
		if (cached != null)
			return cached;

		var result:String = id;
		try
		{
			if (!OpenFlAssets.exists(id))
			{
				if (table == null)
					build();

				var real:String = table.get(id.toLowerCase());
				if (real != null)
				{
					result = real;
					trace("AssetCase: '" + id + "' -> '" + real + "'");
				}
			}
		}
		catch (e:Dynamic) {}

		cache.set(id, result);
		return result;
	}

	/** Lista todos os assets de todas as libraries carregadas (so na primeira vez que algo nao e achado). */
	static function build():Void
	{
		table = new Map();

		try
		{
			@:privateAccess var paths = lime.utils.Assets.libraryPaths;
			var names:Array<String> = [];
			for (name in paths.keys())
				names.push(name);
			if (names.indexOf("default") < 0)
				names.push("default");

			for (name in names)
			{
				var lib = lime.utils.Assets.getLibrary(name);
				if (lib == null)
					continue;

				var prefix:String = (name == "default") ? "" : name + ":";
				for (assetId in lib.list(null))
				{
					var full:String = prefix + assetId;
					table.set(full.toLowerCase(), full);
				}
			}
		}
		catch (e:Dynamic)
		{
			trace("AssetCase: nao consegui listar os assets: " + e);
		}

		var n:Int = 0;
		for (_ in table.keys())
			n++;
		trace("AssetCase: " + n + " assets indexados");
	}
}
