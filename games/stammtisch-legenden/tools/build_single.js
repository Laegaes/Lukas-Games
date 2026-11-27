// Baut das Spiel als eine einzige HTML-Datei (Stile, Skripte und Bilder eingebettet): dist/stammtisch-legenden.html
// node tools/build_single.js
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..');
const read = (f) => fs.readFileSync(path.join(root, f), 'utf8');
let html = read('index.html');
const css = read('style.css').replace(/url\(fonts\/([\w.-]+\.woff2)\)/g, (_, f) => 'url(data:font/woff2;base64,' + fs.readFileSync(path.join(root, 'fonts', f)).toString('base64') + ')');
html = html.replace('<link rel="stylesheet" href="style.css">', () => '<style>' + css + '</style>');
const files = {};
for (const f of fs.readdirSync(path.join(root, 'assets')).sort()) {
  if (f.endsWith('.webp')) files[f.replace('.webp', '')] = 'data:image/webp;base64,' + fs.readFileSync(path.join(root, 'assets', f)).toString('base64');
}
html = html.replace('<script src="assets.js"></script>', () => '<script>const ArtFiles = ' + JSON.stringify(files) + ';</script>');
for (const f of ['data.js', 'engine.js', 'art.js', 'audio.js', 'ui.js']) html = html.replace(`<script src="${f}"></script>`, () => '<script>' + read(f) + '</script>');
fs.mkdirSync(path.join(root, 'dist'), { recursive: true });
fs.writeFileSync(path.join(root, 'dist', 'stammtisch-legenden.html'), html);
console.log(Object.keys(files).length, 'Bilder eingebettet,', Math.round(html.length / 1024), 'KB');
