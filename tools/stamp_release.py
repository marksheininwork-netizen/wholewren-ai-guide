"""Stamp the packaged service worker with the content digest for this release."""
from pathlib import Path
from hashlib import sha256
import re
root=Path(__file__).resolve().parent.parent / "web"
digest=sha256()
for path in sorted(root.rglob("*")):
    if path.is_file() and path.name != "sw.js":
        digest.update(str(path.relative_to(root)).encode())
        digest.update(path.read_bytes())
sw=root/"sw.js"
text=sw.read_text()
sw.write_text(re.sub(r'const CACHE="wren-ai-[^"]+";', 'const CACHE="wren-ai-'+digest.hexdigest()[:20]+'";', text, count=1))
print("Offline release cache:",digest.hexdigest()[:20])
