import Phaser from 'phaser';
import { HEROES, PACKS, RARITY_NAME, SPELLS, cardName, isHero, type CardId, type PackId, type Rarity } from '../data/cards';
import { PAL, RARITY_COLOR, VIEW } from '../data/config';
import { sfx } from '../audio/sfx';
import type { Pull } from '../systems/packs';
import { pixelText } from '../util/text';

export interface PackSceneData {
  packId: PackId;
  pull: Pull;
  rerolls: number;
  /** Wie viele Packs (inklusive diesem) in der Runde noch zu oeffnen sind */
  remaining: number;
  reroll: () => Pull | null;
  accept: (pull: Pull) => void;
  skipAll: (pull: Pull) => void;
}

const CW = 112, CH = 184;
const hex = (r: Rarity): number => Phaser.Display.Color.HexStringToColor(RARITY_COLOR[r]).color;

/** Pack-Opening: Pack fällt, wackelt, reisst auf, Karte dreht sich um und leuchtet je nach Seltenheit. */
export class PackScene extends Phaser.Scene {
  private data0!: PackSceneData;
  private pull!: Pull;
  private rerollsLeft = 0;
  private card?: Phaser.GameObjects.Container;
  private fx: Phaser.GameObjects.GameObject[] = [];
  private ui: Phaser.GameObjects.GameObject[] = [];
  private busy = true;

  constructor() { super('pack'); }

  init(data: PackSceneData): void { this.data0 = data; this.pull = data.pull; this.rerollsLeft = data.rerolls; this.busy = true; this.fx = []; this.ui = []; }

  create(): void {
    const cx = VIEW.w / 2, cy = VIEW.h / 2;
    this.add.rectangle(0, 0, VIEW.w, VIEW.h, 0x05030a, 0.88).setOrigin(0).setInteractive();
    const pack = PACKS[this.data0.packId];
    pixelText(this, cx, 22, pack.name + ' PACK', { size: 16, color: PAL.gold, origin: [0.5, 0.5] });
    if (this.data0.remaining > 1) {
      pixelText(this, cx, 44, `noch ${this.data0.remaining - 1} Pack${this.data0.remaining > 2 ? 's' : ''} danach`, { size: 8, color: PAL.dim, origin: [0.5, 0.5] });
      const sk = this.add.rectangle(VIEW.w - 8, 8, 150, 18, 0x171226).setOrigin(1, 0).setStrokeStyle(2, 0x4a3b6e).setInteractive({ useHandCursor: true });
      pixelText(this, VIEW.w - 83, 17, 'ALLE ÜBERSPRINGEN', { size: 8, color: PAL.dim, origin: [0.5, 0.5] });
      sk.on('pointerdown', () => { if (!this.busy || this.ui.length) { this.busy = true; sfx('buy'); this.data0.skipAll(this.pull); } });
    }

    const body = this.add.image(cx, -80, 'pack_' + pack.id).setScale(4);
    const top = this.add.image(cx, -80 - 16 * 4, 'packtop_' + pack.id).setScale(4);
    const glow = this.add.image(cx, cy, 'orb').setScale(0).setTint(pack.color).setAlpha(0.5).setBlendMode(Phaser.BlendModes.ADD);
    this.tweens.add({ targets: [body], y: cy + 10, duration: 450, ease: 'Bounce.out' });
    this.tweens.add({ targets: [top], y: cy + 10 - 17 * 4, duration: 450, ease: 'Bounce.out' });
    this.tweens.add({ targets: glow, scale: 26, duration: 450 });

    // Wackeln mit steigender Frequenz
    this.time.delayedCall(560, () => {
      let n = 0;
      const wob = () => {
        const dir = n % 2 ? -1 : 1, amp = 3 + n * 1.4;
        sfx('wobble');
        this.tweens.add({
          targets: [body, top], angle: dir * amp, duration: Math.max(45, 130 - n * 14), ease: 'Sine.inOut',
          onComplete: () => { n++; if (n < 8) wob(); else this.tear(body, top, glow); }
        });
      };
      wob();
    });
    this.input.keyboard!.on('keydown-SPACE', () => this.onKey());
    this.input.keyboard!.on('keydown-ENTER', () => this.onKey());
  }

  private onKey(): void { if (!this.busy && this.ui.length) this.finish(); }

  /** Aufreissen: oberer Streifen fliegt weg, Blitz, Konfetti. */
  private tear(body: Phaser.GameObjects.Image, top: Phaser.GameObjects.Image, glow: Phaser.GameObjects.Image): void {
    sfx('tear');
    const pack = PACKS[this.data0.packId];
    this.cameras.main.flash(140, 255, 255, 255);
    this.cameras.main.shake(140, 0.004);
    body.setAngle(0); top.setAngle(0);
    this.tweens.add({ targets: top, y: top.y - 90, x: top.x + 80, angle: 540, alpha: 0, duration: 520, ease: 'Cubic.out' });
    this.tweens.add({ targets: body, scale: 6, alpha: 0, duration: 380, ease: 'Cubic.out', onComplete: () => body.destroy() });
    this.tweens.add({ targets: glow, alpha: 0, duration: 400, onComplete: () => glow.destroy() });
    this.add.particles(VIEW.w / 2, VIEW.h / 2, 'px', {
      speed: { min: 80, max: 260 }, lifespan: 700, scale: { start: 2, end: 0 }, tint: [pack.color, 0xffffff, 0xffd24a], emitting: false
    }).explode(36);
    this.time.delayedCall(420, () => this.showCard(this.pull, false));
  }

  private makeCard(pull: Pull, faceUp: boolean): Phaser.GameObjects.Container {
    const c = this.add.container(VIEW.w / 2, VIEW.h / 2 - 6);
    const col = hex(pull.rarity);
    if (!faceUp) {
      c.add(this.add.rectangle(0, 0, CW, CH, 0x1a1230).setStrokeStyle(3, 0x8d7bff));
      const pat = this.add.tileSprite(0, 0, CW - 10, CH - 10, 'rainbow').setAlpha(0.12).setTint(0x8d7bff);
      c.add(pat); c.add(pixelText(this, 0, 0, '?', { size: 24, color: '#8d7bff', origin: [0.5, 0.5] }));
      return c;
    }
    c.add(this.add.rectangle(0, 0, CW, CH, 0x120e20).setStrokeStyle(3, col));
    c.add(this.add.rectangle(0, -40, CW - 10, 70, 0x05030a));
    const art = this.add.image(0, -42, this.textureOf(pull.card)).setScale(4);
    c.add(art);
    if (pull.foil) {
      const foil = this.add.tileSprite(0, -40, CW - 10, 70, 'rainbow').setAlpha(0.32).setBlendMode(Phaser.BlendModes.ADD);
      c.add(foil); this.tweens.add({ targets: foil, tilePositionX: 64, tilePositionY: 64, duration: 1600, repeat: -1 });
      c.add(pixelText(this, CW / 2 - 6, -CH / 2 + 6, 'FOIL', { size: 8, color: '#ffffff', origin: [1, 0] }));
    }
    c.add(pixelText(this, 0, 8, cardName(pull.card), { size: 8, origin: [0.5, 0] }));
    c.add(pixelText(this, 0, 22, RARITY_NAME[pull.rarity], { size: 8, color: RARITY_COLOR[pull.rarity], origin: [0.5, 0], stroke: false }));
    const info = isHero(pull.card) ? `${HEROES[pull.card].role}\n${HEROES[pull.card].desc}` : `Zauber\n${SPELLS[pull.card as keyof typeof SPELLS].desc}`;
    const t = pixelText(this, 0, 38, info, { size: 8, color: PAL.dim, origin: [0.5, 0], stroke: false }); t.setWordWrapWidth(CW - 10).setAlign('center').setLineSpacing(4);
    c.add(t);
    if (pull.isNew) c.add(pixelText(this, -CW / 2 - 2, -CH / 2 - 2, 'NEU!', { size: 8, color: '#6ee08a', origin: [0, 1] }));
    return c;
  }

  private textureOf(id: CardId): string { return isHero(id) ? id : 'spell_' + id; }

  private showCard(pull: Pull, isReroll: boolean): void {
    this.pull = pull;
    this.ui.forEach(o => o.destroy()); this.ui = [];
    this.card?.destroy();
    const back = this.makeCard(pull, false);
    back.setScale(0); this.card = back;
    this.tweens.add({
      targets: back, scale: 1, duration: isReroll ? 160 : 320, ease: 'Back.out',
      onComplete: () => this.time.delayedCall(isReroll ? 60 : 380, () => this.flip(pull))
    });
  }

  private flip(pull: Pull): void {
    sfx('flip');
    const back = this.card!;
    this.tweens.add({
      targets: back, scaleX: 0, duration: 130, ease: 'Sine.in',
      onComplete: () => {
        back.destroy();
        const front = this.makeCard(pull, true); front.scaleX = 0; this.card = front;
        this.tweens.add({ targets: front, scaleX: 1, duration: 200, ease: 'Back.out', onComplete: () => this.reveal(pull) });
      }
    });
  }

  /** Leuchten je nach Seltenheit. */
  private reveal(pull: Pull): void {
    const cx = VIEW.w / 2, cy = VIEW.h / 2 - 6, col = hex(pull.rarity);
    this.fx.forEach(f => f.destroy()); this.fx = [];
    const ring = (r: number, dur: number, tint = col) => {
      const g = this.add.circle(cx, cy, 10, tint, 0.0).setStrokeStyle(3, tint); this.fx.push(g);
      this.tweens.add({ targets: g, radius: r, alpha: { from: 1, to: 0 }, duration: dur, onComplete: () => g.destroy() });
    };
    const burst = (n: number, tints: number[], speed = 200) => this.add.particles(cx, cy, 'spark', {
      speed: { min: speed * 0.4, max: speed }, lifespan: 900, scale: { start: 1.6, end: 0 }, tint: tints, emitting: false, gravityY: 40
    }).explode(n);
    switch (pull.rarity) {
      case 'common': sfx('flip'); break;
      case 'rare': sfx('rare'); ring(90, 500); burst(14, [col, 0xffffff], 160); break;
      case 'epic': sfx('epic'); ring(120, 600); this.time.delayedCall(140, () => ring(160, 700)); burst(30, [col, 0xffffff, 0xff9aff], 220); this.cameras.main.shake(220, 0.004); break;
      case 'legendary': {
        sfx('legend'); this.cameras.main.flash(220, 255, 220, 120); this.cameras.main.shake(380, 0.008);
        ring(150, 700); this.time.delayedCall(120, () => ring(210, 800)); this.time.delayedCall(260, () => ring(280, 900, 0xffffff));
        burst(60, [col, 0xffffff, 0xffe27a], 280);
        const rays = this.add.graphics({ x: cx, y: cy }).setDepth(-1); this.fx.push(rays);
        rays.fillStyle(col, 0.22);
        for (let i = 0; i < 14; i++) { const a = (i / 14) * Math.PI * 2; rays.beginPath(); rays.moveTo(0, 0); rays.lineTo(Math.cos(a - 0.09) * 300, Math.sin(a - 0.09) * 300); rays.lineTo(Math.cos(a + 0.09) * 300, Math.sin(a + 0.09) * 300); rays.closePath(); rays.fillPath(); }
        this.tweens.add({ targets: rays, angle: 360, duration: 12000, repeat: -1 });
        break;
      }
    }
    if (pull.foil) { this.time.delayedCall(200, () => burst(26, [0xff4a6a, 0xffb84a, 0x4aff8a, 0x4ab8ff, 0xb84aff], 200)); }
    if (pull.rarity !== 'common') {
      const glow = this.add.image(cx, cy, 'orb').setScale(14).setTint(col).setAlpha(0.22).setBlendMode(Phaser.BlendModes.ADD).setDepth(-1);
      this.fx.push(glow); this.tweens.add({ targets: glow, alpha: 0.08, yoyo: true, repeat: -1, duration: 700 });
    }
    this.buttons();
  }

  private buttons(): void {
    this.busy = false;
    const y = VIEW.h - 30, cx = VIEW.w / 2;
    const mk = (x: number, w: number, label: string, fn: () => void, color: string) => {
      const r = this.add.rectangle(x, y, w, 22, 0x171226).setStrokeStyle(2, Phaser.Display.Color.HexStringToColor(color).color).setInteractive({ useHandCursor: true });
      const t = pixelText(this, x, y, label, { size: 8, color, origin: [0.5, 0.5] });
      r.on('pointerover', () => r.setFillStyle(0x2a2142)); r.on('pointerout', () => r.setFillStyle(0x171226)); r.on('pointerdown', fn);
      this.ui.push(r, t);
    };
    mk(this.rerollsLeft > 0 ? cx - 70 : cx, 120, 'BEHALTEN', () => this.finish(), PAL.gold);
    if (this.rerollsLeft > 0) mk(cx + 70, 120, `REROLL (${this.rerollsLeft})`, () => this.doReroll(), '#6ee08a');
  }

  private doReroll(): void {
    if (this.busy) return;
    const p = this.data0.reroll(); if (!p) return;
    this.busy = true; this.rerollsLeft--; sfx('click');
    this.showCard(p, true);
  }

  private finish(): void {
    if (this.busy) return; this.busy = true;
    sfx('buy');
    this.data0.accept(this.pull);
  }
}
