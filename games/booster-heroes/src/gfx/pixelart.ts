import Phaser from 'phaser';
import { PAL } from '../data/config';

export type Painter = {
  px: (x: number, y: number, c: string) => void;
  rect: (x: number, y: number, w: number, h: number, c: string) => void;
  ellipse: (cx: number, cy: number, rx: number, ry: number, c: string) => void;
};

/** Erzeugt eine Textur aus Pixel-Zeichenbefehlen; optional mit automatischem 1px-Outline. */
export function makeTexture(
  scene: Phaser.Scene, key: string, w: number, h: number,
  paint: (p: Painter) => void, outline = true
): void {
  if (scene.textures.exists(key)) scene.textures.remove(key);
  const tex = scene.textures.createCanvas(key, w, h);
  if (!tex) return;
  const ctx = tex.getContext();
  ctx.imageSmoothingEnabled = false;
  const p: Painter = {
    px: (x, y, c) => { ctx.fillStyle = c; ctx.fillRect(Math.round(x), Math.round(y), 1, 1); },
    rect: (x, y, rw, rh, c) => { ctx.fillStyle = c; ctx.fillRect(Math.round(x), Math.round(y), rw, rh); },
    ellipse: (cx, cy, rx, ry, c) => {
      ctx.fillStyle = c;
      for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++)
        for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
          const nx = (x + 0.5 - cx) / (rx + 0.25), ny = (y + 0.5 - cy) / (ry + 0.25);
          if (nx * nx + ny * ny <= 1) ctx.fillRect(x, y, 1, 1);
        }
    }
  };
  paint(p);
  if (outline) {
    const img = ctx.getImageData(0, 0, w, h), d = img.data;
    const solid = (x: number, y: number) => x >= 0 && y >= 0 && x < w && y < h && d[(y * w + x) * 4 + 3] > 0;
    const mark: [number, number][] = [];
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++)
      if (!solid(x, y) && (solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1))) mark.push([x, y]);
    ctx.fillStyle = PAL.outline;
    for (const [x, y] of mark) ctx.fillRect(x, y, 1, 1);
  }
  tex.refresh();
}
