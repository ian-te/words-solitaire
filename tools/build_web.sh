#!/bin/sh
# Exports the web build and makes a compact copy in build/dist (engine gzipped: 44 MB -> ~10 MB).
# Usage: GODOT=/path/to/godot tools/build_web.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web build/dist
touch build/.gdignore
"${GODOT:-godot}" --headless --path . --export-release Web build/web/index.html >/dev/null 2>&1 || true
test -f build/web/index.wasm
cp build/web/index.js build/web/index.pck build/web/*.worklet.js build/web/*.png build/dist/
gzip -9 -c build/web/index.wasm > build/dist/engine.bin
python3 - <<'PY'
html = open("build/web/index.html", encoding="utf-8").read()
shim = """<script>
// The engine is shipped gzipped as engine.bin; unpack it on the fly when Godot asks for index.wasm.
(function () {
	const realFetch = window.fetch.bind(window);
	window.fetch = function (url, opts) {
		if (String(url).split('?')[0].endsWith('index.wasm')) {
			return realFetch('engine.bin', opts).then(function (r) {
				const body = r.body.pipeThrough(new DecompressionStream('gzip'));
				return new Response(body, { status: 200, headers: { 'Content-Type': 'application/wasm' } });
			});
		}
		return realFetch(url, opts);
	};
})();
</script>
"""
assert '<script src="index.js"></script>' in html
html = html.replace('<script src="index.js"></script>', shim + '<script src="index.js"></script>')
open("build/dist/index.html", "w", encoding="utf-8").write(html)
PY
ls -la build/dist
