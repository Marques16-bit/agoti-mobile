#!/usr/bin/env python3
"""
Converte shaders .frag / .vert de PC (GLSL desktop) para GLSL ES (mobile).

Roda SO durante o build no GitHub Actions: altera apenas a copia do repositorio
que esta no runner (nada e commitado). Se nao houver nenhum .frag/.vert, nao faz nada.

O que faz (de forma conservadora e idempotente):
  - remove linhas "#version ..." (o OpenFL/Lime coloca o cabecalho certo sozinho)
  - texture(...)  -> texture2D(...)
  - 'in'/'out' (GLSL 1.30+) -> 'varying'/'attribute' e 'out vec4 x;' -> gl_FragColor
  - garante "precision" no fragment shader (mediump; highp quando a GPU suporta)
  - "float x = 1;" -> "float x = 1.0;" (GLSL ES nao converte int para float sozinho)
  - avisa (sem quebrar) sobre recursos que o GLSL ES 1.00 nao tem
    (texelFetch, textureLod, layout(...), dFdx/dFdy sem extensao, etc.)

Uso: convert_shaders.py <pasta_assets> [--report arquivo.txt]
"""
import os
import re
import sys

PRECISION_BLOCK = (
    "#ifdef GL_ES\n"
    "#ifdef GL_FRAGMENT_PRECISION_HIGH\n"
    "precision highp float;\n"
    "#else\n"
    "precision mediump float;\n"
    "#endif\n"
    "#endif\n"
)

UNSUPPORTED = [
    (r"\btexelFetch\s*\(", "texelFetch nao existe no GLSL ES 1.00"),
    (r"\btextureLod\s*\(", "textureLod nao existe no GLSL ES 1.00 fragment"),
    (r"\blayout\s*\(", "layout(...) nao existe no GLSL ES 1.00"),
    (r"\b(dFdx|dFdy|fwidth)\s*\(", "derivadas precisam de #extension GL_OES_standard_derivatives"),
    (r"\buniform\s+(sampler2DRect|sampler3D|samplerCube)\b", "tipo de sampler nao suportado"),
    (r"\bgl_FragData\b", "gl_FragData (MRT) nao suportado"),
    (r"\bdouble\b|\bdvec[234]\b", "double nao existe no GLSL ES"),
]


def convert(src: str, kind: str):
    notes = []
    out = src.lstrip("\ufeff")

    # #version
    if re.search(r"^[ \t]*#version\b", out, flags=re.M):
        out = re.sub(r"^[ \t]*#version[^\n]*\n?", "", out, flags=re.M)
        notes.append("removido #version")

    # texture( -> texture2D(   (nao toca em texture2D( nem textureCube( etc.)
    if re.search(r"\btexture\s*\(", out):
        out = re.sub(r"\btexture\s*\(", "texture2D(", out)
        notes.append("texture() -> texture2D()")

    if kind == "frag":
        # 'out vec4 nome;'  ->  usa gl_FragColor
        m = re.search(r"^[ \t]*out\s+(?:highp\s+|mediump\s+|lowp\s+)?vec4\s+(\w+)\s*;[ \t]*\n?", out, flags=re.M)
        if m:
            name = m.group(1)
            out = re.sub(re.escape(m.group(0)), "", out, count=1)
            out = re.sub(r"\b%s\b" % re.escape(name), "gl_FragColor", out)
            notes.append("out vec4 %s -> gl_FragColor" % name)
        # 'in tipo nome;' -> 'varying tipo nome;'
        if re.search(r"^[ \t]*in\s+\w+", out, flags=re.M):
            out = re.sub(r"^([ \t]*)in(\s+(?:highp\s+|mediump\s+|lowp\s+)?\w+\s+\w+)", r"\1varying\2", out, flags=re.M)
            notes.append("in -> varying")
    else:  # vert
        if re.search(r"^[ \t]*in\s+\w+", out, flags=re.M):
            out = re.sub(r"^([ \t]*)in(\s+(?:highp\s+|mediump\s+|lowp\s+)?\w+\s+\w+)", r"\1attribute\2", out, flags=re.M)
            notes.append("in -> attribute")
        if re.search(r"^[ \t]*out\s+\w+", out, flags=re.M):
            out = re.sub(r"^([ \t]*)out(\s+(?:highp\s+|mediump\s+|lowp\s+)?\w+\s+\w+)", r"\1varying\2", out, flags=re.M)
            notes.append("out -> varying")

    # float x = 1;  ->  float x = 1.0;
    new = re.sub(r"(\bfloat\s+\w+\s*=\s*)(-?\d+)(\s*;)", r"\1\2.0\3", out)
    if new != out:
        out = new
        notes.append("literais inteiros em float -> .0")

    # precisao no fragment shader (so se nao usa '#pragma header', que ja traz a precisao)
    if kind == "frag" and "#pragma header" not in out and not re.search(r"\bprecision\s+\w+\s+float\b", out):
        out = PRECISION_BLOCK + out
        notes.append("adicionada precisao de float")

    warns = []
    for pat, msg in UNSUPPORTED:
        if re.search(pat, out):
            warns.append(msg)

    return out, notes, warns


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    report_path = None
    if "--report" in sys.argv:
        i = sys.argv.index("--report")
        if i + 1 < len(sys.argv):
            report_path = sys.argv[i + 1]
            if report_path in args:
                args.remove(report_path)

    root = args[0] if args else "assets"
    lines = []
    total = changed = warned = 0

    if not os.path.isdir(root):
        lines.append("Pasta '%s' nao existe: nada a converter." % root)
    else:
        for dirpath, _dirs, files in os.walk(root):
            for fn in sorted(files):
                low = fn.lower()
                if not (low.endswith(".frag") or low.endswith(".vert")):
                    continue
                kind = "frag" if low.endswith(".frag") else "vert"
                path = os.path.join(dirpath, fn)
                total += 1
                try:
                    with open(path, "r", encoding="utf-8", errors="replace") as f:
                        src = f.read()
                    out, notes, warns = convert(src, kind)
                    if out != src:
                        with open(path, "w", encoding="utf-8", newline="\n") as f:
                            f.write(out)
                        changed += 1
                    if warns:
                        warned += 1
                    status = "convertido" if out != src else "ja compativel"
                    lines.append("%s: %s%s%s" % (
                        path, status,
                        (" [" + "; ".join(notes) + "]") if notes else "",
                        ("  ATENCAO: " + "; ".join(warns)) if warns else ""))
                except Exception as e:  # nunca quebra o build por causa de um shader
                    lines.append("%s: ERRO ao converter (%s) - arquivo mantido como estava" % (path, e))

        lines.insert(0, "Shaders encontrados: %d | convertidos: %d | com avisos: %d" % (total, changed, warned))
        if total == 0:
            lines.append("(nenhum .frag/.vert em '%s' - nada a fazer)" % root)

    text = "\n".join(lines) + "\n"
    print(text)
    if report_path:
        with open(report_path, "w", encoding="utf-8") as f:
            f.write(text)


if __name__ == "__main__":
    main()
