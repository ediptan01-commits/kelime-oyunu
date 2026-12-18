#!/usr/bin/env python3
"""Turn raw app captures into 1080x1920 Google Play phone screenshots.

usage: compose.py RAW_DIR OUT_DIR FONT_DIR
RAW_DIR holds the captures shot.js writes (1170x2532 PNG each);
FONT_DIR holds Roboto-Black.ttf and Roboto-Medium.ttf.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1080, 1920
SHOTS = [  # file, headline (two lines), subline
    ("game", "Harfleri birleştir,\nkelimeyi bul!", "Türkçe kelime bulmacası"),
    ("home", "Türkiye'yi\nkelimelerle gez", "50 durak · 800 bölüm"),
    ("map", "Rotanı haritada\ntakip et", "İstanbul'dan Kaçkarlar'a"),
    ("album", "Her durakta\nkartpostal kazan", "Gerçek fotoğraflar, ilginç bilgiler"),
    ("daily", "Her gün yeni\nbir bulmaca", "Seriyi sürdür, ödülü kap"),
    ("spin", "Şans çarkını\nçevir", "Her gün bedava altın ve ipucu"),
    ("time", "Zamana karşı\nyarış", "60 saniyede rekorunu kır"),
    ("quests", "Görevleri\ntamamla", "Her gün yeni hedefler, yeni ödüller"),
]
GOLD = (255, 204, 92)
TOP, BOTTOM = (16, 52, 96), (5, 16, 36)


def background():
    bg = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)))
    # a soft golden glow behind the phone
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).ellipse([W * 0.08, H * 0.36, W * 0.92, H * 1.05], fill=90)
    glow = glow.filter(ImageFilter.GaussianBlur(160))
    return Image.composite(Image.new("RGB", (W, H), (70, 110, 170)), bg, glow)


def rounded(im, radius):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, im.width - 1, im.height - 1], radius, fill=255)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    return out


def phone(raw, width):
    """The capture inside a slim dark phone body with a gold rim."""
    bezel = 22
    screen = raw.convert("RGB").resize((width - 2 * bezel, round((width - 2 * bezel) * raw.height / raw.width)),
                                       Image.LANCZOS)
    body = Image.new("RGBA", (width, screen.height + 2 * bezel), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle([0, 0, body.width - 1, body.height - 1], 92, fill=(10, 14, 22), outline=GOLD, width=5)
    body.alpha_composite(rounded(screen, 70), (bezel, bezel))
    return body


def compose(raw_dir, out_dir, font_dir):
    black = ImageFont.truetype(str(font_dir / "Roboto-Black.ttf"), 92)
    medium = ImageFont.truetype(str(font_dir / "Roboto-Medium.ttf"), 46)
    out_dir.mkdir(parents=True, exist_ok=True)
    for i, (name, head, sub) in enumerate(SHOTS, 1):
        canvas = background().convert("RGBA")
        d = ImageDraw.Draw(canvas)
        d.multiline_text((W / 2, 92), head, font=black, fill=(255, 255, 255), anchor="ma", align="center",
                         spacing=10)
        d.text((W / 2, 330), sub, font=medium, fill=GOLD, anchor="ma")
        body = phone(Image.open(raw_dir / f"{name}.png"), 680)
        x, y = (W - body.width) // 2, 430
        shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle([x + 10, y + 30, x + body.width + 10, y + body.height + 30], 92,
                                                 fill=(0, 0, 0, 150))
        canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(30)))
        canvas.alpha_composite(body, (x, y))
        canvas.convert("RGB").save(out_dir / f"{i:02d}_{name}.png", optimize=True)


if __name__ == "__main__":
    compose(*(Path(a) for a in sys.argv[1:4]))
