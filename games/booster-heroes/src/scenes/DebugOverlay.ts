import Phaser from 'phaser';
import { TOPBAR_H } from '../data/config';
import { pixelText } from '../util/text';

export interface DebugApi {
  info(): string;
  setSpeed(n: number): void;
  addWave(d: number): void;
  healTower(): void;
  killAll(): void;
  restart(): void;
  addCoins(): void;
  addMastery(): void;
}

/** Debug-Modus (Taste D): Mastery/Coins geben, Welle springen, Tempo 1x/2x/5x. */
export class DebugOverlay {
  private text: Phaser.GameObjects.Text;
  private bg: Phaser.GameObjects.Rectangle;
  visible = false;

  constructor(scene: Phaser.Scene, private api: DebugApi) {
    this.bg = scene.add.rectangle(2, TOPBAR_H + 2, 232, 112, 0x000000, 0.78).setOrigin(0).setDepth(2000);
    this.text = pixelText(scene, 6, TOPBAR_H + 6, '', { size: 8, color: '#9dffb0' }).setDepth(2001);
    const kb = scene.input.keyboard!;
    kb.on('keydown-D', () => this.toggle());
    const on = (k: string, fn: () => void) => kb.on('keydown-' + k, () => { if (this.visible) fn(); });
    on('ONE', () => api.setSpeed(1)); on('TWO', () => api.setSpeed(2)); on('FIVE', () => api.setSpeed(5));
    on('N', () => api.addWave(1)); on('B', () => api.addWave(-1));
    on('H', () => api.healTower()); on('K', () => api.killAll()); on('R', () => api.restart());
    on('C', () => api.addCoins()); on('A', () => api.addMastery());
    this.toggle(false);
  }

  toggle(v = !this.visible): void { this.visible = v; this.text.setVisible(v); this.bg.setVisible(v); }

  update(): void {
    if (!this.visible) return;
    this.text.setText(this.api.info() + '\n1/2/5 Tempo  N/B Welle\nC Coins  A Mastery\nH Heilen  K Töten  R Neu');
  }
}
