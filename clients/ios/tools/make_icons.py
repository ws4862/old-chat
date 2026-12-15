#!/usr/bin/env python3
"""Gera os PNGs do app iOS a partir do logo.svg do projeto.

Uso: make_icons.py <logo.svg> <dir-de-saida>
- rasteriza com qlmanage (QuickLook do macOS) em 1024px
- remove o fundo branco (vira transparente) e apara a arte
- salva: logo.png (tela de login, fundo transparente),
  Icon.png (57x57), Icon@2x.png (114x114),
  Default.png (320x480) e Default@2x.png (640x960) com fundo amarelo-claro
Requer: Python 3 + Pillow. Os PNGs gerados ficam versionados no repo.
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image


def render_svg(svg_path, size=1024):
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["qlmanage", "-t", "-s", str(size), "-o", tmp, svg_path],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        thumb = os.path.join(tmp, os.path.basename(svg_path) + ".png")
        return Image.open(thumb).convert("RGBA").copy()


def whitekey_and_trim(im):
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if r >= 248 and g >= 248 and b >= 248:
                px[x, y] = (255, 255, 255, 0)
    bbox = im.getbbox()
    return im.crop(bbox) if bbox else im


def main():
    svg, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    tight = whitekey_and_trim(render_svg(svg))
    tight.save(os.path.join(outdir, "logo.png"))

    for name, size in (("Icon.png", 57), ("Icon@2x.png", 114)):
        icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        pad = int(size * 0.07)
        avail = size - 2 * pad
        tw, th = tight.size
        scale = min(avail / float(tw), avail / float(th))
        nw, nh = max(1, int(tw * scale)), max(1, int(th * scale))
        resized = tight.resize((nw, nh), Image.LANCZOS)
        icon.paste(resized, ((size - nw) // 2, (size - nh) // 2), resized)
        icon.save(os.path.join(outdir, name))

    yellow = (255, 255, 224, 255)  # #ffffe0, fundo do tema MSN
    for name, pw, ph in (("Default.png", 320, 480), ("Default@2x.png", 640, 960)):
        canvas = Image.new("RGBA", (pw, ph), yellow)
        avail_w, avail_h = pw - pw // 4, ph // 2
        tw, th = tight.size
        scale = min(avail_w / float(tw), avail_h / float(th))
        nw, nh = max(1, int(tw * scale)), max(1, int(th * scale))
        resized = tight.resize((nw, nh), Image.LANCZOS)
        canvas.paste(resized, ((pw - nw) // 2, (ph - nh) // 2), resized)
        canvas.save(os.path.join(outdir, name))
    print("icones ok:", sorted(os.listdir(outdir)))


if __name__ == "__main__":
    main()
