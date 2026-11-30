import Phaser from 'phaser';
import { PAL, SIDEBAR, TOPBAR_H, VIEW } from '../data/config';
import { BALANCE } from '../data/balance';
import { formatNumber } from '../util/format';
import { pixelText } from '../util/text';

/** HUD: oben Coins/Mastery/Welle/Turm-HP, rechts Seitenleiste (Shop und Zauber kommen in Meilenstein 3 und 5). */
export class UIScene extends Phaser.Scene {
  private hpBar!: Phaser.GameObjects.Graphics;
  private waveText!: Phaser.GameObjects.Text;
  private hpText!: Phaser.GameObjects.Text;
  private coinText!: Phaser.GameObjects.Text;
  private masteryText!: Phaser.GameObjects.Text;

  constructor() { super('ui'); }

  create(): void {
    const g = this.add.graphics();
    // Top-Bar
    g.fillStyle(0x171226, 1).fillRect(0, 0, VIEW.w, TOPBAR_H);
    g.fillStyle(0x4a3b6e, 1).fillRect(0, TOPBAR_H - 1, VIEW.w, 1);
    // Seitenleiste
    g.fillStyle(0x120e20, 1).fillRect(SIDEBAR.x, TOPBAR_H, SIDEBAR.w, VIEW.h - TOPBAR_H);
    g.fillStyle(0x4a3b6e, 1).fillRect(SIDEBAR.x, TOPBAR_H, 1, VIEW.h - TOPBAR_H);

    this.coinText = pixelText(this, 8, 8, 'COINS 0', { color: PAL.gold });
    this.masteryText = pixelText(this, 130, 8, 'MASTERY 0', { color: '#b86bff' });
    this.waveText = pixelText(this, 270, 8, 'WELLE 1');
    pixelText(this, 360, 8, 'TURM', { color: PAL.dim });
    this.hpBar = this.add.graphics();
    this.hpText = pixelText(this, 548, 8, '', { size: 8 });

    // Platzhalter-Seitenleiste
    pixelText(this, SIDEBAR.x + SIDEBAR.w / 2, TOPBAR_H + 10, 'SHOP', { size: 8, color: PAL.dim, origin: [0.5, 0] });
    ['BASIC', 'ADVANCED', 'MAGIC', 'ROYAL'].forEach((name, i) => {
      const y = TOPBAR_H + 30 + i * 40;
      g.lineStyle(1, i === 0 ? 0xffd24a : 0x4a3b6e, 1).strokeRect(SIDEBAR.x + 8.5, y + 0.5, SIDEBAR.w - 17, 32);
      pixelText(this, SIDEBAR.x + 16, y + 8, name, { color: i === 0 ? PAL.text : PAL.dim });
      pixelText(this, SIDEBAR.x + 16, y + 20, i === 0 ? 'Meilenstein 3' : 'gesperrt', { color: PAL.dim, size: 8, stroke: false });
    });
    pixelText(this, SIDEBAR.x + SIDEBAR.w / 2, VIEW.h - 22, 'D = Debug', { color: PAL.dim, origin: [0.5, 0], stroke: false });

    const reg = this.registry;
    reg.events.on('changedata', this.refresh, this);
    this.events.once('shutdown', () => reg.events.off('changedata', this.refresh, this));
    this.redraw();
  }

  private refresh(): void { this.redraw(); }

  private redraw(): void {
    const hp = (this.registry.get('hp') as number | undefined) ?? BALANCE.towerBaseHp;
    const max = (this.registry.get('hpMax') as number | undefined) ?? BALANCE.towerBaseHp;
    const wave = (this.registry.get('wave') as number | undefined) ?? 1;
    this.waveText.setText('WELLE ' + wave);
    this.coinText.setText('COINS ' + formatNumber((this.registry.get('coins') as number | undefined) ?? 0));
    this.masteryText.setText('MASTERY ' + formatNumber((this.registry.get('mastery') as number | undefined) ?? 0));
    const w = 120, x = 396, y = 8, f = Math.max(0, hp / max);
    this.hpBar.clear().fillStyle(0x33121a, 1).fillRect(x, y, w, 8).fillStyle(0xe0364a, 1).fillRect(x, y, Math.round(w * f), 8)
      .fillStyle(0xff8a96, 1).fillRect(x, y, Math.round(w * f), 2).lineStyle(1, 0x0b0812, 1).strokeRect(x - 0.5, y - 0.5, w + 1, 9);
    this.hpText.setText('');
  }
}
