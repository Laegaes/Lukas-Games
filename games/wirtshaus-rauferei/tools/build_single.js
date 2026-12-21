// Baut das Spiel als eine einzige HTML-Datei (Stile, Skripte, Schriften und Bilder eingebettet):
// node tools/build_single.js  ->  dist/wirtshaus-rauferei.html
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..');
const read = (f) => fs.readFileSync(path.join(root, f), 'utf8');
let html = read('index.html');
const css = read('style.css').replace(/url\(fonts\/([\w.-]+\.woff2)\)/g, (_, f) => 'url(data:font/woff2;base64,' + fs.readFileSync(path.join(root, 'fonts', f)).toString('base64') + ')');
html = html.replace('<link rel="stylesheet" href="style.css">', () => '<style>' + css + '</style>');
const files = {};
for (const f of fs.readdirSync(path.join(root, 'assets')).sort()) {
  if (/^(hero|head)_[a-z]+\.webp$/.test(f)) files[f.replace('.webp', '')] = 'data:image/webp;base64,' + fs.readFileSync(path.join(root, 'assets', f)).toString('base64');
}
for (const f of ['lib/peerjs.min.js', 'sim.js', 'game.js']) {
  let code = read(f).replace(/<\/script/gi, '<\\/script');
  if (f === 'sim.js') code = 'window.WR_FILES = ' + JSON.stringify(files) + ';\n' + code;
  html = html.replace(`<script src="${f}"></script>`, () => '<script>' + code + '</script>');
}
if (/<script src=|href="style/.test(html)) throw new Error('Nicht alles eingebettet');
fs.mkdirSync(path.join(root, 'dist'), { recursive: true });
fs.writeFileSync(path.join(root, 'dist', 'wirtshaus-rauferei.html'), html);
console.log(Object.keys(files).length, 'Bilder eingebettet,', Math.round(html.length / 1024), 'KB');
