"""Prepare the Godot PWA for offline navigation to its Pages directory URL."""
from pathlib import Path

web = Path(__file__).resolve().parents[1] / "dist/web"
worker = web / "index.service.worker.js"
source = worker.read_text()
install = "cache.addAll(CACHED_FILES)"
assert source.count(install) == 1, "Review the service worker template after upgrading Godot"
source = source.replace(install, 'cache.addAll([...FULL_CACHE, "index.png", "index.manifest.json", "index.144x144.png", "index.180x180.png", "index.512x512.png"])')
lookup = "let cached = await cache.match(event.request);"
assert source.count(lookup) == 1
source = source.replace(lookup, lookup + """
                if (!cached && isNavigate && new URL(url).pathname === new URL(self.registration.scope).pathname) {
                    cached = await cache.match('index.html');
                }""")
worker.write_text(source)
