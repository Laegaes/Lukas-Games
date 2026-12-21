// Baut eine einzige HTML-Datei: node tools/build_single.js -> dist/maulwurf-gmbh.html
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..');
const read = (f) => fs.readFileSync(path.join(root, f), 'utf8');
let html = read('index.html').replace('<link rel="stylesheet" href="style.css">', () => '<style>' + read('style.css') + '</style>');
for (const f of ['data.js', 'core.js', 'game.js']) html = html.replace(`<script src="${f}"></script>`, () => '<script>' + read(f).replace(/<\/script/gi, '<\\/script') + '</script>');
if (/<script src=|href="style/.test(html)) throw new Error('Nicht alles eingebettet');
fs.mkdirSync(path.join(root, 'dist'), { recursive: true });
fs.writeFileSync(path.join(root, 'dist', 'maulwurf-gmbh.html'), html);
console.log(Math.round(html.length / 1024), 'KB');
