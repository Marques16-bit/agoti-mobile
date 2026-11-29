#!/usr/bin/env python3
"""
Converte os PNGs do jogo em texturas ASTC 6x6 (arquivos .astc ao lado de cada PNG).

Roda SO durante o build no GitHub Actions (nada e commitado). O jogo (CompressedTextures.hx)
carrega o .astc na GPU quando existe e cai no PNG quando nao.

Regras:
  - so converte PNGs dentro de uma pasta chamada "images" (nao mexe em assets/data/*.png,
    que sao lidos como dados pelo ChartParser);
  - ignora imagens pequenas (--min-side, padrao 64 px): ganho minimo e perderiam nitidez;
  - o alpha e PRE-MULTIPLICADO antes de comprimir (o OpenFL desenha texturas pre-multiplicadas);
  - bloco fixo 6x6 (o carregador do jogo so aceita 6x6);
  - --remove-png apaga o PNG original de cada imagem convertida (APK menor; so use depois de
    testar, porque qualquer codigo que carregue o PNG direto deixaria de funcionar).

Uso:
  astc_compress.py --assets assets --astcenc /caminho/astcenc-avx2 [--quality fast]
                   [--min-side 64] [--remove-png] [--exclude trecho1,trecho2] [--report arq.txt]
"""
import argparse
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

try:
    from PIL import Image, ImageChops
except ImportError:
    print("Pillow nao instalado (pip install pillow)")
    sys.exit(1)

BLOCK = "6x6"  # fixo: o carregador do jogo so entende 6x6


def find_pngs(root, excludes):
    out = []
    for dirpath, _dirs, files in os.walk(root):
        parts = dirpath.replace("\\", "/").split("/")
        if "images" not in parts:
            continue
        for fn in files:
            if not fn.lower().endswith(".png"):
                continue
            path = os.path.join(dirpath, fn)
            norm = path.replace("\\", "/")
            if any(x and x in norm for x in excludes):
                continue
            out.append(path)
    out.sort()
    return out


def convert_one(png, astcenc, quality, min_side, tmpdir):
    """Retorna (status, bytes_png, bytes_astc, mensagem)."""
    size_png = os.path.getsize(png)
    try:
        im = Image.open(png)
        im.load()
        w, h = im.size
        if min(w, h) < min_side:
            return ("pequena", size_png, 0, "%dx%d" % (w, h))

        r, g, b, a = im.convert("RGBA").split()
        # pre-multiplica (cor * alpha / 255)
        pm = Image.merge("RGBA", (ImageChops.multiply(r, a), ImageChops.multiply(g, a), ImageChops.multiply(b, a), a))

        fd, tmp = tempfile.mkstemp(suffix=".png", dir=tmpdir)
        os.close(fd)
        pm.save(tmp)

        out = png[:-4] + ".astc"
        cmd = [astcenc, "-cl", tmp, out, BLOCK, "-" + quality, "-silent", "-j", "1"]
        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        os.remove(tmp)
        if res.returncode != 0 or not os.path.isfile(out):
            if os.path.isfile(out):
                os.remove(out)
            return ("erro", size_png, 0, (res.stderr or res.stdout or "astcenc falhou").strip()[:200])

        # confere o cabecalho e o tamanho
        with open(out, "rb") as f:
            head = f.read(16)
        ok = len(head) == 16 and head[:4] == bytes([0x13, 0xAB, 0xA1, 0x5C]) and head[4] == 6 and head[5] == 6 and head[6] == 1
        if ok:
            ow = head[7] | (head[8] << 8) | (head[9] << 16)
            oh = head[10] | (head[11] << 8) | (head[12] << 16)
            expected = 16 + ((ow + 5) // 6) * ((oh + 5) // 6) * 16
            ok = (ow, oh) == (w, h) and os.path.getsize(out) == expected
        if not ok:
            os.remove(out)
            return ("erro", size_png, 0, "arquivo .astc invalido")

        return ("ok", size_png, os.path.getsize(out), "%dx%d" % (w, h))
    except Exception as e:  # nunca derruba o build por causa de uma imagem
        return ("erro", size_png, 0, str(e)[:200])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--assets", default="assets")
    ap.add_argument("--astcenc", required=True)
    ap.add_argument("--quality", default="fast", choices=["fastest", "fast", "medium", "thorough"])
    ap.add_argument("--min-side", type=int, default=64)
    ap.add_argument("--remove-png", action="store_true")
    ap.add_argument("--exclude", default="")
    ap.add_argument("--report", default=None)
    ap.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    args = ap.parse_args()

    if not os.path.isdir(args.assets):
        print("Pasta '%s' nao existe." % args.assets)
        return 0

    excludes = [x.strip() for x in args.exclude.split(",") if x.strip()]
    pngs = find_pngs(args.assets, excludes)
    print("PNGs em pastas 'images': %d (bloco %s, qualidade %s)" % (len(pngs), BLOCK, args.quality))

    stats = {"ok": 0, "pequena": 0, "erro": 0}
    total_png = total_astc = 0
    lines = []

    with tempfile.TemporaryDirectory() as tmpdir:
        with ThreadPoolExecutor(max_workers=args.jobs) as ex:
            futs = [(p, ex.submit(convert_one, p, args.astcenc, args.quality, args.min_side, tmpdir)) for p in pngs]
            for p, fut in futs:
                status, sp, sa, msg = fut.result()
                stats[status] += 1
                if status == "ok":
                    total_png += sp
                    total_astc += sa
                    if args.remove_png:
                        os.remove(p)
                elif status == "erro":
                    lines.append("ERRO %s: %s" % (p, msg))

    mb = lambda n: n / 1048576.0
    summary = [
        "ASTC %s | convertidas: %d | puladas (pequenas): %d | erros: %d" % (BLOCK, stats["ok"], stats["pequena"], stats["erro"]),
        "PNG convertidos: %.1f MB -> ASTC: %.1f MB%s" % (mb(total_png), mb(total_astc), " (PNGs originais removidos)" if args.remove_png else " (PNGs originais mantidos)"),
        "Obs.: o ganho principal do ASTC e MEMORIA de video e tempo de carregamento." + ("" if args.remove_png else " Os PNGs foram mantidos: o APK leva PNG + ASTC."),
    ]
    text = "\n".join(summary + lines) + "\n"
    print(text)
    if args.report:
        with open(args.report, "w", encoding="utf-8") as f:
            f.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
