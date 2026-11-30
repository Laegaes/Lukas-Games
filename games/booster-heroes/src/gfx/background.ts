import Phaser from 'phaser';
import { FIELD, PAL, PORTALS, TOWER, TOPBAR_H } from '../data/config';
import { mulberry32 } from '../util/rng';

/** Zeichnet das Spielfeld einmalig in eine Textur: dunkles Gras, Pfade von den Portalen, Plaza, Bäume. */
export function generateBackground(scene: Phaser.Scene, key = 'field_bg'): void {
  if (scene.textures.exists(key)) scene.textures.remove(key);
  const tex = scene.textures.createCanvas(key, FIELD.w, FIELD.h);
  if (!tex) return;
  const c = tex.getContext(); c.imageSmoothingEnabled = false;
  const rnd = mulberry32(1337);
  const rect = (x: number, y: number, w: number, h: number, col: string) => { c.fillStyle = col; c.fillRect(Math.round(x), Math.round(y), w, h); };

  // Gras in 8x8-Kacheln mit leichter Variation
  for (let y = 0; y < FIELD.h; y += 8) for (let x = 0; x < FIELD.w; x += 8)
    rect(x, y, 8, 8, PAL.grass[Math.floor(rnd() * PAL.grass.length)]);
  for (let i = 0; i < 380; i++) { // Halme
    const x = rnd() * FIELD.w, y = rnd() * FIELD.h; rect(x, y, 1, 2, PAL.grassTuft); if (rnd() < 0.3) rect(x + 2, y + 1, 1, 1, PAL.grassTuft);
  }
  for (let i = 0; i < 26; i++) rect(rnd() * FIELD.w, rnd() * FIELD.h, 2, 2, rnd() < 0.5 ? '#3a2a5a' : '#5a3a4a'); // dunkle Blümchen

  // Pfade: von jedem Portal zum Turm
  const distToPath = (x: number, y: number): number => {
    let m = 1e9;
    for (const p of PORTALS) {
      const dx = TOWER.x - p.x, dy = TOWER.y - p.y, l2 = dx * dx + dy * dy;
      const t = Math.max(0, Math.min(1, ((x - p.x) * dx + (y - p.y) * dy) / l2));
      m = Math.min(m, Math.hypot(x - p.x - dx * t, y - p.y - dy * t));
    }
    return m;
  };
  for (const p of PORTALS) {
    const dx = TOWER.x - p.x, dy = TOWER.y - p.y, len = Math.hypot(dx, dy);
    for (let s = 0; s <= len; s += 2) {
      const x = p.x + (dx / len) * s + Math.sin(s * 0.09) * 4, y = p.y + (dy / len) * s + Math.cos(s * 0.07) * 3;
      c.fillStyle = PAL.path; c.beginPath(); c.arc(x, y, 9, 0, 7); c.fill();
    }
    for (let s = 0; s <= len; s += 6) {
      const x = p.x + (dx / len) * s + Math.sin(s * 0.09) * 4, y = p.y + (dy / len) * s + Math.cos(s * 0.07) * 3;
      rect(x + (rnd() - 0.5) * 12, y + (rnd() - 0.5) * 12, 2, 1, PAL.pathHi);
    }
  }
  // Plaza um den Turm
  c.fillStyle = PAL.plaza; c.beginPath(); c.arc(TOWER.x, TOWER.y + 4, 40, 0, 7); c.fill();
  c.fillStyle = '#332f3f'; c.beginPath(); c.arc(TOWER.x, TOWER.y + 4, 34, 0, 7); c.fill();
  for (let i = 0; i < 40; i++) { const a = rnd() * 6.28, r = 8 + rnd() * 28; rect(TOWER.x + Math.cos(a) * r, TOWER.y + 4 + Math.sin(a) * r, 2, 1, '#241f2e'); }

  // Dunkle Fichten und Steine, nicht auf Pfaden/Plaza/Portalen
  const items: { x: number; y: number }[] = [];
  for (let i = 0; i < 400 && items.length < 46; i++) {
    const x = 8 + rnd() * (FIELD.w - 16), y = TOPBAR_H + 8 + rnd() * (FIELD.h - TOPBAR_H - 16);
    if (distToPath(x, y) < 22 || Math.hypot(x - TOWER.x, y - TOWER.y) < 54) continue;
    if (PORTALS.some(p => Math.hypot(x - p.x, y - p.y) < 30)) continue;
    if (items.some(o => Math.hypot(o.x - x, o.y - y) < 22)) continue;
    items.push({ x, y });
  }
  items.sort((a, b) => a.y - b.y).forEach(o => {
    const rock = rnd() < 0.25;
    c.fillStyle = 'rgba(0,0,0,.35)'; c.beginPath(); c.ellipse(o.x, o.y + 1, 7, 2.5, 0, 0, 7); c.fill();
    if (rock) { rect(o.x - 4, o.y - 4, 8, 5, '#3a3548'); rect(o.x - 3, o.y - 5, 5, 2, '#4a4560'); rect(o.x - 4, o.y - 4, 8, 1, '#4a4560'); }
    else {
      rect(o.x - 1, o.y - 3, 3, 4, '#2a1c14');
      for (let i = 0; i < 4; i++) { const w = 12 - i * 3; rect(o.x - w / 2, o.y - 6 - i * 4, w, 4, i % 2 ? '#1c3a2a' : '#17301f'); rect(o.x - w / 2, o.y - 6 - i * 4, w, 1, '#24482f'); }
    }
  });
  tex.refresh();
}
