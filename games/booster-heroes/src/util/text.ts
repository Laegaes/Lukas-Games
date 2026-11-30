import Phaser from 'phaser';
import { FONT, PAL } from '../data/config';

/** Pixel-Text im Press-Start-2P-Font (8px-Raster bleibt scharf). */
export function pixelText(
  scene: Phaser.Scene, x: number, y: number, str: string,
  opts: { size?: number; color?: string; origin?: [number, number]; stroke?: boolean } = {}
): Phaser.GameObjects.Text {
  const t = scene.add.text(x, y, str, {
    fontFamily: FONT, fontSize: `${opts.size ?? 8}px`, color: opts.color ?? PAL.text,
    stroke: opts.stroke === false ? undefined : PAL.void, strokeThickness: opts.stroke === false ? 0 : 2
  });
  t.setOrigin(...(opts.origin ?? [0, 0]));
  return t;
}
