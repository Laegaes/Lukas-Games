// Schreibt assets.js: die Liste der vorhandenen Bilder, damit das Spiel ohne Server weiss, was es gibt.
// node tools/build_assets.js
const fs = require('fs');
const path = require('path');
const root = path.join(__dirname, '..');
const files = {};
for (const f of fs.readdirSync(path.join(root, 'assets')).sort()) {
  if (f.endsWith('.webp')) files[f.replace('.webp', '')] = 'assets/' + f;
}
fs.writeFileSync(path.join(root, 'assets.js'), '// Erzeugt von tools/build_assets.js – nicht von Hand ändern.\nconst ArtFiles = ' + JSON.stringify(files, null, 1) + ';\n');
console.log(Object.keys(files).length, 'Bilder eingetragen');
