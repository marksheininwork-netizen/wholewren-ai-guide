#!/usr/bin/env python3
"""Build an offline-first asset bundle from the checked-in web release."""
from pathlib import Path
import argparse, json, re, shutil, struct
p = argparse.ArgumentParser()
p.add_argument("--web", type=Path)
p.add_argument("--output", type=Path)
args = p.parse_args()
here = Path(__file__).resolve().parent
web = (args.web or here.parent / "web").resolve()
output = (args.output or here / "Staged").resolve()
icon = here.parent / "brand" / "wholewren-ai-guide-1024.png"
if not (web / "index.html").is_file():
    raise SystemExit(f"No offline entrypoint at {web / 'index.html'}")
if output in (web, here, here.parent) or web in output.parents:
    raise SystemExit("Choose a separate staging destination")
raw = icon.read_bytes()
if raw[:8] != b"\x89PNG\r\n\x1a\n" or struct.unpack(">II", raw[16:24]) != (1024, 1024):
    raise SystemExit("App icon must be a 1024x1024 PNG")
csp = ("default-src study-guide://local; script-src study-guide://local 'unsafe-inline'; style-src study-guide://local 'unsafe-inline'; "
       "img-src study-guide://local data:; font-src study-guide://local; connect-src https://wholewren-client-portal.marksheininwork.workers.dev; object-src 'none'; frame-src 'none'; "
       "form-action 'none'; base-uri 'none'")
allowed = {".html", ".css", ".js", ".mjs", ".json", ".webmanifest", ".svg", ".png", ".jpg", ".jpeg", ".webp", ".woff2", ".ico", ".txt"}
for item in sorted(web.rglob("*")):
    if item.is_symlink():
        raise SystemExit(f"Symlink cannot be bundled: {item.relative_to(web)}")
    rel = item.relative_to(web)
    if not item.is_file() or item.suffix.lower() not in allowed or any(k.startswith(".") for k in rel.parts):
        continue
    dst = output / "Web" / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    if item.suffix.lower() == ".html":
        html = item.read_text()
        html = re.sub(r'<meta\s+http-equiv="Content-Security-Policy"[^>]*>', "", html, flags=re.I)
        html, n = re.subn(r'(<head(?:\s[^>]*)?>)', lambda m: f'{m[1]}<meta http-equiv="Content-Security-Policy" content="{csp}">', html, count=1, flags=re.I)
        if not n:
            raise SystemExit(f"Missing <head> in {rel}")
        motion = "<style>html[data-reduce-motion=true] *,html[data-reduce-motion=true] *::before,html[data-reduce-motion=true] *::after{scroll-behavior:auto!important;animation-duration:.001ms!important;transition-duration:.001ms!important}</style>"
        html = html.replace("</head>", motion + "</head>", 1)
        dst.write_text(html)
    else:
        shutil.copyfile(item, dst)
assetdir = output / "Assets.xcassets"
appicon = assetdir / "AppIcon.appiconset"
appicon.mkdir(parents=True, exist_ok=True)
( assetdir / "Contents.json").write_text(json.dumps({"info":{"author":"xcode","version":1}}))
(appicon / "Contents.json").write_text(json.dumps({"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}))
shutil.copyfile(icon, appicon / "AppIcon.png")
print(f"Offline iOS staging: {output}")
