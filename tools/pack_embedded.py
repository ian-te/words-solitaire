#!/usr/bin/env python3
"""Makes build/embedded from build/web: engine and game data wrapped in .js files.
For hosts that only serve html/js/png (no .pck, and no files over 32 MB). Run tools/build_web.sh first."""
import base64, gzip, os, shutil
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src, dst = os.path.join(root, "build/web"), os.path.join(root, "build/embedded")
os.makedirs(dst, exist_ok=True)
for f in os.listdir(src):
    if f.endswith(".png") or f.endswith(".worklet.js") or f == "index.js":
        shutil.copy(os.path.join(src, f), dst)
def wrap(name, out, var):
    data = gzip.compress(open(os.path.join(src, name), "rb").read(), 9)
    open(os.path.join(dst, out), "w").write('window.%s="%s";\n' % (var, base64.b64encode(data).decode()))
wrap("index.wasm", "engine.js", "__WP_ENGINE")
wrap("index.pck", "gamedata.js", "__WP_PCK")
shim = """<script src="engine.js"></script>
<script src="gamedata.js"></script>
<script>
// Engine and game data arrive as gzipped base64 inside .js files; hand them to Godot when it fetches them.
(function () {
	const realFetch = window.fetch.bind(window);
	function unpack(b64, type) {
		const bin = atob(b64);
		const bytes = new Uint8Array(bin.length);
		for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
		const body = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
		return Promise.resolve(new Response(body, { status: 200, headers: { 'Content-Type': type } }));
	}
	window.fetch = function (url, opts) {
		const u = String(url).split('?')[0];
		if (u.endsWith('index.wasm')) return unpack(window.__WP_ENGINE, 'application/wasm');
		if (u.endsWith('index.pck')) return unpack(window.__WP_PCK, 'application/octet-stream');
		return realFetch(url, opts);
	};
})();
</script>
"""
html = open(os.path.join(src, "index.html"), encoding="utf-8").read()
assert '<script src="index.js"></script>' in html
open(os.path.join(dst, "index.html"), "w", encoding="utf-8").write(html.replace('<script src="index.js"></script>', shim + '<script src="index.js"></script>'))
print(sorted((f, os.path.getsize(os.path.join(dst, f))) for f in os.listdir(dst)))
