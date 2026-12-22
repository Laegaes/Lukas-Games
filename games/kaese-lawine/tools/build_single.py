#!/usr/bin/env python3
"""Exportiert die Web-Version und packt alles in EINE HTML-Datei (läuft per Doppelklick, ohne Server).
Aufruf: python3 tools/build_single.py"""
import base64, gzip, pathlib, subprocess
root = pathlib.Path(__file__).resolve().parent.parent
web = root / "dist/web"
web.mkdir(parents=True, exist_ok=True)
subprocess.run(["godot", "--headless", "--path", str(root), "--export-release", "Web", str(web / "index.html")], check=True)
html = (web / "index.html").read_text()
js = (web / "index.js").read_text().replace("</script", "<\\/script")
tag = '<script src="index.js"></script>'
assert tag in html
b64 = {n: base64.b64encode(gzip.compress((web / n).read_bytes(), 9)).decode() for n in ("index.wasm", "index.pck")}
net = "<script>" + "\n".join((root / "lib" / f).read_text().replace("</script", "<\\/script") for f in ("peerjs.min.js", "net.js")) + "</script>\n"
data = net + "".join(f'<script type="text/plain" id="{n}">{d}</script>\n' for n, d in b64.items())
data += "".join(f'<script type="text/plain" id="{f.name}">{base64.b64encode(f.read_bytes()).decode()}</script>\n' for f in web.glob("*.worklet.js"))
shim = """<script>
(() => { const real = window.fetch;
window.fetch = async (url, opt) => {
  const name = String(url && url.url || url).split('?')[0].split('/').pop();
  const el = document.getElementById(name);
  if (!el || !/^index\\.(wasm|pck)$/.test(name)) return real(url, opt);
  const bin = atob(el.textContent), u = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
  const st = new Blob([u]).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(st, { headers: { 'Content-Type': name.endsWith('wasm') ? 'application/wasm' : 'application/octet-stream' } });
};
if (window.AudioWorklet) {           // Ton-Module ebenfalls aus der Datei laden
  const add = AudioWorklet.prototype.addModule;
  AudioWorklet.prototype.addModule = function (url, opt) {
    const el = document.getElementById(String(url).split('?')[0].split('/').pop());
    return add.call(this, el ? 'data:text/javascript;base64,' + el.textContent : url, opt);
  };
} })();
</script>
"""
out = root / "dist/kaese-lawine.html"
out.write_text(html.replace(tag, data + shim + "<script>" + js + "</script>"))
print(out, round(out.stat().st_size / 1e6, 1), "MB")
