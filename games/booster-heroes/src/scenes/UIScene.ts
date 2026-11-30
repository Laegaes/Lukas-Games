import Phaser from 'phaser';
import { CARD_IDS, HEROES, PACKS, PACK_IDS, SPELLS, SPELL_IDS, isHero, type PackId } from '../data/cards';
import { BALANCE } from '../data/balance';
import { CHAPTERS, chapterDef } from '../data/chapters';
import { PAL, SIDEBAR, TOPBAR_H, VIEW } from '../data/config';
import { sfx } from '../audio/sfx';
import { bagCount, bagPrice, canBuyToBag, packAvailable } from '../systems/packs';
import { spellCooldown } from '../systems/spells';
import { formatNumber } from '../util/format';
import { pixelText } from '../util/text';
import type { GameScene } from './GameScene';

interface PackBtn { id: PackId; rect: Phaser.GameObjects.Rectangle; name: Phaser.GameObjects.Text; price: Phaser.GameObjects.Text; icon: Phaser.GameObjects.Image; sub: Phaser.GameObjects.Text }
interface SpellBtn { rect: Phaser.GameObjects.Rectangle; icon: Phaser.GameObjects.Image; cd: Phaser.GameObjects.Rectangle; key: Phaser.GameObjects.Text; cnt: Phaser.GameObjects.Text }

/** HUD: oben Kasse/Mastery/Welle/Turm-HP; rechts in der Vorbereitung der Shop, in der Schlacht Zauber und Armee. */
export class UIScene extends Phaser.Scene {
  private g!: GameScene;
  private coin!: Phaser.GameObjects.Text;
  private loot!: Phaser.GameObjects.Text;
  private mastery!: Phaser.GameObjects.Text;
  private wave!: Phaser.GameObjects.Text;
  private hpGfx!: Phaser.GameObjects.Graphics;
  private hpTxt!: Phaser.GameObjects.Text;
  private speedTxt!: Phaser.GameObjects.Text;
  private packs: PackBtn[] = [];
  private spells: SpellBtn[] = [];
  private tip!: Phaser.GameObjects.Text;
  private autoTxt!: Phaser.GameObjects.Text;
  private bagTxt!: Phaser.GameObjects.Text;
  private chTxt!: Phaser.GameObjects.Text;
  private prep: Phaser.GameObjects.GameObject[] = [];
  private battle: Phaser.GameObjects.GameObject[] = [];
  private army: Phaser.GameObjects.Image[] = [];
  private armyTxt: Phaser.GameObjects.Text[] = [];
  private rerollTxt!: Phaser.GameObjects.Text;

  constructor() { super('ui'); }

  create(): void {
    this.g = this.scene.get('game') as GameScene;
    const gfx = this.add.graphics();
    gfx.fillStyle(0x171226, 1).fillRect(0, 0, VIEW.w, TOPBAR_H).fillStyle(0x4a3b6e, 1).fillRect(0, TOPBAR_H - 1, VIEW.w, 1);
    gfx.fillStyle(0x120e20, 1).fillRect(SIDEBAR.x, TOPBAR_H, SIDEBAR.w, VIEW.h - TOPBAR_H).fillStyle(0x4a3b6e, 1).fillRect(SIDEBAR.x, TOPBAR_H, 1, VIEW.h - TOPBAR_H);

    this.coin = pixelText(this, 8, 4, 'COINS 0', { color: PAL.gold });
    this.loot = pixelText(this, 8, 13, '', { color: '#6ee08a', stroke: false });
    this.mastery = pixelText(this, 150, 8, 'MASTERY 0', { color: '#b86bff' });
    this.wave = pixelText(this, 262, 8, 'VORBEREITUNG');
    this.hpGfx = this.add.graphics();
    this.hpTxt = pixelText(this, 508, 8, '', {});
    this.speedTxt = pixelText(this, 604, 8, '', { color: PAL.dim });

    // ---------- Vorbereitung: Shop ----------
    const P = this.prep;
    P.push(pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 5, 'PACKS KAUFEN', { color: PAL.dim }));
    PACK_IDS.forEach((id, i) => {
      const y = TOPBAR_H + 20 + i * 37, x = SIDEBAR.x + 6, w = SIDEBAR.w - 12;
      const rect = this.add.rectangle(x, y, w, 34, 0x171226).setOrigin(0).setStrokeStyle(2, PACKS[id].color).setInteractive({ useHandCursor: true });
      const icon = this.add.image(x + 15, y + 17, 'pack_' + id).setScale(0.72);
      const name = pixelText(this, x + 34, y + 5, PACKS[id].name, { color: PAL.text });
      const sub = pixelText(this, x + 34, y + 19, '', { color: PAL.dim, stroke: false });
      const price = pixelText(this, x + w - 6, y + 5, '', { color: PAL.gold, origin: [1, 0] });
      rect.on('pointerdown', () => this.g.buyBag(id));
      rect.on('pointerover', () => this.setTip(this.packTip(id)));
      rect.on('pointerout', () => this.setTip(''));
      this.packs.push({ id, rect, name, price, icon, sub });
      P.push(rect, icon, name, sub, price);
    });
    this.bagTxt = pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 172, '', { color: PAL.text });
    P.push(this.bagTxt);
    // Kapitel-Auswahl
    const arrow = (x: number, label: string, d: number) => {
      const r = this.add.rectangle(x, TOPBAR_H + 192, 18, 18, 0x171226).setOrigin(0).setStrokeStyle(2, 0x4a3b6e).setInteractive({ useHandCursor: true });
      const t = pixelText(this, x + 9, TOPBAR_H + 201, label, { origin: [0.5, 0.5] });
      r.on('pointerdown', () => { const m = this.g.meta, nx = Math.max(1, Math.min(m.cleared + 1, CHAPTERS.length, m.chapter + d)); if (nx !== m.chapter) { m.chapter = nx; sfx('click'); this.g.enterPrep(); } });
      P.push(r, t);
    };
    arrow(SIDEBAR.x + 6, '<', -1); arrow(SIDEBAR.x + SIDEBAR.w - 24, '>', 1);
    this.chTxt = pixelText(this, SIDEBAR.x + SIDEBAR.w / 2, TOPBAR_H + 201, '', { origin: [0.5, 0.5] });
    P.push(this.chTxt);
    const start = this.add.rectangle(SIDEBAR.x + 6, TOPBAR_H + 218, SIDEBAR.w - 12, 30, 0x4a3300).setOrigin(0).setStrokeStyle(2, 0xffd24a).setInteractive({ useHandCursor: true });
    const startT = pixelText(this, SIDEBAR.x + SIDEBAR.w / 2, TOPBAR_H + 233, 'RUNDE STARTEN', { color: PAL.gold, origin: [0.5, 0.5] });
    start.on('pointerover', () => start.setFillStyle(0x6a4a00)); start.on('pointerout', () => start.setFillStyle(0x4a3300)); start.on('pointerdown', () => this.g.startRound());
    this.tweens.add({ targets: [start, startT], alpha: 0.7, yoyo: true, repeat: -1, duration: 700 });
    P.push(start, startT);

    // ---------- Schlacht: Zauber + Armee ----------
    const B = this.battle;
    B.push(pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 5, 'ZAUBER', { color: PAL.dim }));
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
      B.push(rect, icon, cd, key, cnt);
    });
    B.push(pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 60, 'ARMEE', { color: PAL.dim }));
    this.rerollTxt = pixelText(this, SIDEBAR.x + SIDEBAR.w - 8, TOPBAR_H + 60, '', { color: '#6ee08a', origin: [1, 0], stroke: false });
    B.push(this.rerollTxt);
    const heroIds = CARD_IDS.filter(isHero);
    heroIds.forEach((id, i) => {
      const col = i % 6, row = Math.floor(i / 6), x = SIDEBAR.x + 8 + col * 30, y = TOPBAR_H + 76 + row * 36;
      const img = this.add.image(x + 14, y + 12, id).setScale(1.2);
      const t = pixelText(this, x + 14, y + 26, '', { size: 8, origin: [0.5, 0], color: PAL.gold, stroke: false });
      this.army.push(img); this.armyTxt.push(t); B.push(img, t);
    });

    this.tip = pixelText(this, SIDEBAR.x + 8, TOPBAR_H + 258, '', { size: 8, color: PAL.dim, stroke: false });
    this.tip.setWordWrapWidth(SIDEBAR.w - 16).setLineSpacing(3);

    // Knoepfe unten
    const btn = (x: number, label: string, fn: () => void): Phaser.GameObjects.Text => {
      const w = 56, y = VIEW.h - 30;
      const r = this.add.rectangle(x, y, w, 22, 0x171226).setOrigin(0).setStrokeStyle(2, 0x4a3b6e).setInteractive({ useHandCursor: true });
      const t = pixelText(this, x + w / 2, y + 11, label, { size: 8, origin: [0.5, 0.5] });
      r.on('pointerover', () => r.setFillStyle(0x2a2142)); r.on('pointerout', () => r.setFillStyle(0x171226)); r.on('pointerdown', () => { sfx('click'); fn(); });
      return t;
    };
    btn(SIDEBAR.x + 6, 'MENÜ', () => this.g.openMenu());
    this.autoTxt = btn(SIDEBAR.x + 68, 'AUTO', () => { this.g.meta.settings.autoCommons = !this.g.meta.settings.autoCommons; });
    btn(SIDEBAR.x + 130, 'TEMPO', () => { this.g.speed = this.g.speed === 1 ? 2 : this.g.speed === 2 ? 3 : 1; });
  }

  private setTip(s: string): void { this.tip?.setText(s); }

  private packTip(id: PackId): string {
    const d = PACKS[id], m = this.g.meta;
    if (!packAvailable(m, id)) return d.limit && m.bought[id] >= d.limit ? 'Limit für diese Runde erreicht.' : `Gesperrt: besiege den Boss von Kapitel ${d.unlockClears}.`;
    return `${d.name}: ${d.pool.length} Karten im Pool${d.limit ? `, max. ${d.limit} pro Runde` : ''}. Wird zu Rundenbeginn geöffnet. Preis steigt mit jedem Kauf.`;
  }

  update(): void {
    const g = this.g; if (!g.run) return;
    const r = g.run, m = g.meta, inBattle = g.phase === 'battle' || g.phase === 'ended';
    this.prep.forEach(o => (o as unknown as Phaser.GameObjects.Components.Visible).setVisible(g.phase === 'prep'));
    this.battle.forEach(o => (o as unknown as Phaser.GameObjects.Components.Visible).setVisible(inBattle));

    this.coin.setText('COINS ' + formatNumber(m.coins));
    this.loot.setText(inBattle ? '+' + formatNumber(r.coins) + ' Beute' : '');
    this.mastery.setText('MASTERY ' + formatNumber(m.mastery));
    this.wave.setText(inBattle ? `K${r.chapter} WELLE ${r.wave}` : g.phase === 'opening' ? 'PACKS ÖFFNEN' : 'VORBEREITUNG');
    const w = 110, x = 388, y = 8, f = Math.max(0, r.tower.hp / r.tower.max);
    this.hpGfx.clear().fillStyle(0x33121a, 1).fillRect(x, y, w, 8).fillStyle(r.tower.shieldT > 0 ? 0x4da3ff : 0xe0364a, 1).fillRect(x, y, Math.round(w * f), 8)
      .fillStyle(0xffffff, 0.35).fillRect(x, y, Math.round(w * f), 2);
    if (r.tower.aegis > 0) this.hpGfx.fillStyle(0x8ac0ff, 0.9).fillRect(x, y + 6, Math.round(w * Math.min(1, r.tower.aegis / (r.tower.max * 0.5))), 2);
    this.hpGfx.lineStyle(1, 0x0b0812, 1).strokeRect(x - 0.5, y - 0.5, w + 1, 9);
    this.hpTxt.setText(formatNumber(Math.ceil(r.tower.hp)));
    this.speedTxt.setText(g.speed > 1 ? 'x' + g.speed : '');

    if (g.phase === 'prep') {
      for (const b of this.packs) {
        const avail = packAvailable(m, b.id), can = canBuyToBag(m, b.id);
        b.price.setText(avail ? formatNumber(bagPrice(m, b.id)) : '');
        b.sub.setText(avail ? `Tasche: ${m.bag[b.id]}` : `ab K${PACKS[b.id].unlockClears + 1}`);
        const dim = avail ? (can ? 1 : 0.55) : 0.3;
        b.rect.setAlpha(dim); b.icon.setAlpha(dim); b.name.setAlpha(dim); b.price.setAlpha(dim); b.sub.setAlpha(dim);
        b.rect.setStrokeStyle(2, can ? PACKS[b.id].color : 0x3a3050);
      }
      const free = BALANCE.freeStartPacks;
      this.bagTxt.setText(`TASCHE ${bagCount(m)} (+${free} gratis)`);
      const ch = chapterDef(m.chapter);
      this.chTxt.setText('K' + ch.id + ' ' + ch.name.toUpperCase().slice(0, 9));
    }
    if (inBattle) {
      SPELL_IDS.forEach((id, i) => {
        const b = this.spells[i], s = r.spells[id];
        b.icon.setAlpha(s ? 1 : 0.12); b.key.setAlpha(s ? 1 : 0.4);
        b.rect.setStrokeStyle(2, g.armed === id ? 0xffd24a : s && s.cd <= 0 ? 0x6ee08a : 0x4a3b6e);
        const cdMax = s ? spellCooldown(r, id) : 1;
        b.cd.setSize(26, s && s.cd > 0 ? Math.round(26 * Math.min(1, s.cd / cdMax)) : 0);
        b.cnt.setText(s && s.count > 1 ? 'x' + s.count : '');
      });
      CARD_IDS.filter(isHero).forEach((id, i) => {
        const n = r.units.filter(u => !u.minion && u.id === id).length, got = r.hand.includes(id);
        this.army[i].setAlpha(n > 0 ? 1 : got ? 0.3 : 0.1); this.armyTxt[i].setText(n > 0 ? 'x' + n : '');
      });
      this.rerollTxt.setText('');
    }
    this.autoTxt.setColor(m.settings.autoCommons ? PAL.gold : PAL.dim);
    void HEROES;
  }
}
