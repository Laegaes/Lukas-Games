import Phaser from 'phaser';
import { CARD_IDS, SPELLS, SPELL_IDS, isHero } from '../data/cards';
import { BUILDINGS, BUILDING_IDS } from '../data/buildings';
import { PAL, SIDEBAR, TOPBAR_H, VIEW } from '../data/config';
import { sfx } from '../audio/sfx';
import { buildingInterval, buildingLevel } from '../systems/buildings';
import { spellCooldown } from '../systems/spells';
import { formatNumber } from '../util/format';
import { pixelText } from '../util/text';
import type { GameScene } from './GameScene';

interface SpellBtn { rect: Phaser.GameObjects.Rectangle; icon: Phaser.GameObjects.Image; cd: Phaser.GameObjects.Rectangle; key: Phaser.GameObjects.Text; cnt: Phaser.GameObjects.Text }

/** Kampf-HUD: oben Mastery/Welle/Turm-HP, rechts Zauber, Armee, Pack-Zaehler und Gebaeude-Timer. */
export class UIScene extends Phaser.Scene {
  private g!: GameScene;
  private gems!: Phaser.GameObjects.Text;
  private mastery!: Phaser.GameObjects.Text;
  private wave!: Phaser.GameObjects.Text;
  private hpGfx!: Phaser.GameObjects.Graphics;
  private hpTxt!: Phaser.GameObjects.Text;
  private speedTxt!: Phaser.GameObjects.Text;
  private spells: SpellBtn[] = [];
  private tip!: Phaser.GameObjects.Text;
  private army: Phaser.GameObjects.Image[] = [];
  private armyTxt: Phaser.GameObjects.Text[] = [];
  private packTxt!: Phaser.GameObjects.Text;
  private bGfx!: Phaser.GameObjects.Graphics;
  private bTxt: Phaser.GameObjects.Text[] = [];

  constructor() { super('ui'); }

  create(): void {
    this.g = this.scene.get('game') as GameScene;
    const gfx = this.add.graphics();
    gfx.fillStyle(0x171226, 1).fillRect(0, 0, VIEW.w, TOPBAR_H).fillStyle(0x4a3b6e, 1).fillRect(0, TOPBAR_H - 1, VIEW.w, 1);
    gfx.fillStyle(0x120e20, 1).fillRect(SIDEBAR.x, TOPBAR_H, SIDEBAR.w, VIEW.h - TOPBAR_H).fillStyle(0x4a3b6e, 1).fillRect(SIDEBAR.x, TOPBAR_H, 1, VIEW.h - TOPBAR_H);

    this.mastery = pixelText(this, 8, 8, 'MASTERY 0', { color: '#b86bff' });
    this.gems = pixelText(this, 150, 8, 'GEMS 0', { color: '#ff9a2a' });
    this.wave = pixelText(this, 252, 8, 'WELLE 1');
    this.hpGfx = this.add.graphics();
    this.hpTxt = pixelText(this, 508, 8, '', {});
    this.speedTxt = pixelText(this, 604, 8, '', { color: PAL.dim });

    pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 5, 'ZAUBER', { color: PAL.dim });
    SPELL_IDS.forEach((id, i) => {
      const x = SIDEBAR.x + 8 + i * 30, y = TOPBAR_H + 20;
      const rect = this.add.rectangle(x, y, 28, 28, 0x171226).setOrigin(0).setStrokeStyle(2, 0x4a3b6e).setInteractive({ useHandCursor: true });
      const icon = this.add.image(x + 14, y + 14, 'spell_' + id).setScale(1.5);
      const cd = this.add.rectangle(x + 1, y + 27, 26, 0, 0x000000, 0.7).setOrigin(0, 1);
      const key = pixelText(this, x + 2, y + 1, String(i + 1), { size: 8 });
      const cnt = pixelText(this, x + 26, y + 18, '', { size: 8, color: PAL.gold, origin: [1, 0] });
      rect.on('pointerdown', () => this.g.useSpellSlot(i));
      rect.on('pointerover', () => this.setTip(`${SPELLS[id].name}: ${SPELLS[id].desc}`));
      rect.on('pointerout', () => this.setTip(''));
      this.spells.push({ rect, icon, cd, key, cnt });
    });

    pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 60, 'ARMEE', { color: PAL.dim });
    CARD_IDS.filter(isHero).forEach((id, i) => {
      const col = i % 6, row = Math.floor(i / 6), x = SIDEBAR.x + 8 + col * 30, y = TOPBAR_H + 74 + row * 34;
      this.army.push(this.add.image(x + 14, y + 11, id).setScale(1.2));
      this.armyTxt.push(pixelText(this, x + 14, y + 24, '', { size: 8, origin: [0.5, 0], color: PAL.gold, stroke: false }));
    });

    this.packTxt = pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 148, '', { color: PAL.gold });
    pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 166, 'GEBÄUDE', { color: PAL.dim });
    this.bGfx = this.add.graphics();
    BUILDING_IDS.forEach((_id, i) => this.bTxt.push(pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 180 + i * 20, '', { size: 8, color: PAL.text, stroke: false })));
    void BUILDINGS;

    this.tip = pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 262, '', { size: 8, color: PAL.dim, stroke: false });
    this.tip.setWordWrapWidth(SIDEBAR.w - 16).setLineSpacing(3);

    const btn = (x: number, label: string, fn: () => void): void => {
      const w = 88, y = VIEW.h - 30;
      const r = this.add.rectangle(x, y, w, 22, 0x171226).setOrigin(0).setStrokeStyle(2, 0x4a3b6e).setInteractive({ useHandCursor: true });
      pixelText(this, x + w / 2, y + 11, label, { size: 8, origin: [0.5, 0.5] });
      r.on('pointerover', () => r.setFillStyle(0x2a2142)); r.on('pointerout', () => r.setFillStyle(0x171226)); r.on('pointerdown', () => { sfx('click'); fn(); });
    };
    btn(SIDEBAR.x + 6, 'UPGRADES', () => this.g.openView());
    btn(SIDEBAR.x + 100, 'TEMPO', () => { this.g.speed = this.g.speed === 1 ? 2 : this.g.speed === 2 ? 3 : 1; });
  }

  private setTip(s: string): void { this.tip?.setText(s); }

  update(): void {
    const g = this.g; if (!g.run) return;
    const r = g.run, m = g.meta, battle = g.phase !== 'prep';
    this.mastery.setText('MASTERY ' + formatNumber(m.mastery)); this.gems.setText('GEMS ' + formatNumber(m.gems));
    this.wave.setText(battle ? `K${r.chapter} WELLE ${r.wave}` : 'VORBEREITUNG');
    const w = 110, x = 388, y = 8, f = Math.max(0, r.tower.hp / r.tower.max);
    this.hpGfx.clear().fillStyle(0x33121a, 1).fillRect(x, y, w, 8).fillStyle(r.tower.shieldT > 0 ? 0x4da3ff : 0xe0364a, 1).fillRect(x, y, Math.round(w * f), 8).fillStyle(0xffffff, 0.35).fillRect(x, y, Math.round(w * f), 2);
    if (r.tower.aegis > 0) this.hpGfx.fillStyle(0x8ac0ff, 0.9).fillRect(x, y + 6, Math.round(w * Math.min(1, r.tower.aegis / (r.tower.max * 0.5))), 2);
    this.hpGfx.lineStyle(1, 0x0b0812, 1).strokeRect(x - 0.5, y - 0.5, w + 1, 9);
    this.hpTxt.setText(formatNumber(Math.ceil(r.tower.hp)));
    this.speedTxt.setText(g.speed > 1 ? 'x' + g.speed : '');
    SPELL_IDS.forEach((id, i) => {
      const b = this.spells[i], s = r.spells[id];
      b.icon.setAlpha(s ? 1 : 0.12); b.key.setAlpha(s ? 1 : 0.4);
      b.rect.setStrokeStyle(2, g.armed === id ? 0xffd24a : s && s.cd <= 0 ? 0x6ee08a : 0x4a3b6e);
      const cdMax = s ? spellCooldown(r, id) : 1;
      b.cd.setSize(26, s && s.cd > 0 ? Math.round(26 * Math.min(1, s.cd / cdMax)) : 0);
      b.cnt.setText(s && s.count > 1 ? 'x' + s.count : r.thunderT > 0 && id === 'thunder' ? Math.ceil(r.thunderT) + 's' : '');
    });
    CARD_IDS.filter(isHero).forEach((id, i) => {
      const n = r.units.filter(u => !u.minion && u.id === id).length, got = r.hand.includes(id);
      this.army[i].setAlpha(n > 0 ? 1 : got ? 0.3 : 0.1); this.armyTxt[i].setText(n > 0 ? 'x' + n : '');
    });
    this.packTxt.setText(`PACKS AUF DEM FELD: ${r.fieldPacks.length}`);
    this.bGfx.clear();
    BUILDING_IDS.forEach((id, i) => {
      const lvl = buildingLevel(r, id), t = this.bTxt[i];
      if (lvl <= 0) { t.setText(i === 0 ? 'Skill-Baum: Taverne ...' : ''); t.setColor(PAL.dim); return; }
      const every = buildingInterval(r, id), left = r.buildingT[id] ?? every, y = TOPBAR_H + 180 + i * 20;
      t.setText(`${BUILDINGS[id].name} ${lvl > 1 ? 'II' : ''}`).setColor(PAL.text);
      this.bGfx.fillStyle(0x33121a, 1).fillRect(SIDEBAR.x + 100, y + 1, 80, 6).fillStyle(0xffd24a, 1).fillRect(SIDEBAR.x + 100, y + 1, Math.round(80 * (1 - left / every)), 6);
    });
  }
}
