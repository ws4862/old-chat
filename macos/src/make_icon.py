#!/usr/bin/env python3
"""Gera logo-tight.png e AppIcon-1024.png a partir do thumbnail do logo.svg.

Uso: make_icon.py <thumb.png> <dir-de-saida>
O fundo branco do thumbnail vira transparente e a arte e aparada (bbox alpha).
"""
import os
import sys

from PIL import Image


def main():
    thumb, outdir = sys.argv[1], sys.argv[2]
    im = Image.open(thumb).convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if r >= 248 and g >= 248 and b >= 248:
                px[x, y] = (255, 255, 255, 0)
    bbox = im.getbbox()
    tight = im.crop(bbox) if bbox else im
    tight.save(os.path.join(outdir, "logo-tight.png"))

    S = 1024
    pad = int(S * 0.07)
    avail = S - 2 * pad
    tw, th = tight.size
    scale = min(avail / tw, avail / th)
    nw, nh = max(1, int(tw * scale)), max(1, int(th * scale))
    icon = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    r = tight.resize((nw, nh), Image.LANCZOS)
    icon.paste(r, ((S - nw) // 2, (S - nh) // 2), r)
    icon.save(os.path.join(outdir, "AppIcon-1024.png"))
    print("icon ok:", tight.size, "->", (nw, nh))


if __name__ == "__main__":
    main()
