"""Génère les icônes de Cocon (Android et web). À relancer si le logo change.

Logo : un cœur au trait blanc, arrondi, sur un disque en dégradé vertical
vert sauge → vert lagon (la couleur par défaut de l'appli). Sorties :
- scripts/android_res/ (icône classique, adaptative, monochrome), copié dans
  android/app/src/main/res par patch_android.py ;
- scripts/web_res/ (icônes de la version web et favicon), copié dans
  build/web par patch_web.py.
"""
import math
import pathlib

from PIL import Image, ImageDraw

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent / "android_res"
WEB = HERE.parent / "web_res"
TOP, BOTTOM = (122, 160, 140), (80, 128, 120)


def heart_mask(size, scale=0.56, width=0.085):
    """Trait du cœur (masque 0-255), dessiné en grand puis réduit."""
    s = size * 4
    m = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(m)
    pts = []
    for i in range(721):
        t = 2 * math.pi * i / 720
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x, -y))
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    k = s * scale / max(w, h)
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    pts = [((x - cx) * k + s / 2, (y - cy) * k + s / 2 + s * 0.02) for x, y in pts]
    # Trait d'épaisseur constante : un disque tamponné le long de la courbe.
    r = s * width / 2
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, round(math.hypot(x1 - x0, y1 - y0) / (r / 4)))
        for j in range(n):
            x, y = x0 + (x1 - x0) * j / n, y0 + (y1 - y0) * j / n
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m.resize((size, size), Image.LANCZOS)


def gradient(w, h, y0, y1):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = min(1.0, max(0.0, (y - y0) / max(1, y1 - y0)))
        c = tuple(round(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)) + (255,)
        d.line([(0, y), (w, y)], fill=c)
    return img


def white(size, **kw):
    img = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    img.putalpha(heart_mask(size, **kw))
    return img


def disc(px):
    """Icône ronde (Android classique, favicon)."""
    s = px * 4
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    circle = Image.new("L", (s, s), 0)
    ImageDraw.Draw(circle).ellipse([0, 0, s - 1, s - 1], fill=255)
    img.paste(gradient(s, s, 0, s), (0, 0), circle)
    img.alpha_composite(white(s))
    return img.resize((px, px), Image.LANCZOS)


def square(px, scale=0.56):
    """Icône pleine (web : iOS arrondit lui-même les coins)."""
    img = gradient(px, px, 0, px)
    img.alpha_composite(white(px, scale=scale))
    return img


def adaptive(px):
    """Calques de 108 dp : la zone visible correspond aux 72 dp du centre."""
    view = round(px * 72 / 108)
    margin = (px - view) // 2
    bg = gradient(px, px, margin, px - margin)
    fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    fg.alpha_composite(white(view), (margin, margin))
    return bg, fg


DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

for name, k in DENSITIES.items():
    d = OUT / f"mipmap-{name}"
    d.mkdir(parents=True, exist_ok=True)
    disc(round(48 * k)).save(d / "ic_launcher.png")
    bg, fg = adaptive(round(108 * k))
    bg.save(d / "ic_launcher_background.png")
    fg.save(d / "ic_launcher_foreground.png")
    fg.save(d / "ic_launcher_monochrome.png")  # trait blanc : teinté par Android

v26 = OUT / "mipmap-anydpi-v26"
v26.mkdir(parents=True, exist_ok=True)
(v26 / "ic_launcher.xml").write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
    '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
    '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />\n'
    '</adaptive-icon>\n',
    encoding="utf-8",
)

icons = WEB / "icons"
icons.mkdir(parents=True, exist_ok=True)
for px in (192, 512):
    square(px).convert("RGB").save(icons / f"Icon-{px}.png")
    square(px, scale=0.46).convert("RGB").save(icons / f"Icon-maskable-{px}.png")
square(180).convert("RGB").save(icons / "apple-touch-icon.png")
disc(64).save(WEB / "favicon.png")
disc(512).save(HERE / "preview.png")
print("ok")
