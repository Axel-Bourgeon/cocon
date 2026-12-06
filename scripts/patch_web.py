"""Adapte le projet web généré par `flutter create` (exécuté en CI).

- titre, langue et réglages « appli » d'iPhone dans index.html
- manifest.json (nom, couleurs, affichage plein écran)
- icônes (scripts/web_res, générées par scripts/icon/make_icons.py)
"""
import json
import pathlib
import re
import shutil

ROOT = pathlib.Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
COLOR = "#6B8E7F"
DESCRIPTION = "Jeux, outils et espace partagé pour un couple."

shutil.copytree(ROOT / "scripts" / "web_res", WEB, dirs_exist_ok=True)

index = WEB / "index.html"
html = index.read_text(encoding="utf-8")
html = re.sub(r"<html[^>]*>", '<html lang="fr">', html, count=1)
html = re.sub(r"<title>.*?</title>", "<title>Cocon</title>", html, count=1, flags=re.S)
html = re.sub(r'(<meta name="description" content=")[^"]*', r"\g<1>" + DESCRIPTION, html, count=1)
html = re.sub(r'(<meta name="apple-mobile-web-app-title" content=")[^"]*', r"\g<1>Cocon", html, count=1)
html = re.sub(r'<link rel="apple-touch-icon"[^>]*>', '<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">', html, count=1)
extra = (
    f'  <meta name="theme-color" content="{COLOR}">\n'
    '  <meta name="mobile-web-app-capable" content="yes">\n'
    '  <meta name="apple-mobile-web-app-capable" content="yes">\n'
    '  <meta name="apple-mobile-web-app-status-bar-style" content="default">\n'
)
if 'name="theme-color"' not in html:
    html = html.replace("</head>", extra + "</head>", 1)
index.write_text(html, encoding="utf-8")

manifest = WEB / "manifest.json"
m = json.loads(manifest.read_text(encoding="utf-8"))
m.update(
    name="Cocon",
    short_name="Cocon",
    description=DESCRIPTION,
    lang="fr",
    start_url=".",
    display="standalone",
    background_color=COLOR,
    theme_color=COLOR,
)
manifest.write_text(json.dumps(m, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(html)
print(manifest.read_text(encoding="utf-8"))
