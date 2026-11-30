import Phaser from 'phaser';
import { HEROES, SPELLS, SPELL_IDS, type PackId, type SpellId } from '../data/cards';
import { chapterDef } from '../data/chapters';
import { FIELD, PAL, TOWER, TOPBAR_H } from '../data/config';
import { BALANCE } from '../data/balance';
import { sfx, setSoundEnabled, unlockAudio } from '../audio/sfx';
import { buySkill, createMeta, loadMeta, saveMeta, type MetaState } from '../systems/meta';
import { applyPull, beginBattle, buyToBag, openingQueue, reroll, rollCard, type Pull } from '../systems/packs';
import { createRun, cursorAttack, initRun, stepRun } from '../systems/run';
import { castSpell, canCast } from '../systems/spells';
import type { Enemy, GameEvent, Proj, RunState, Unit } from '../systems/state';
import { setWave } from '../systems/waves';
import { AUTOSAVE_SECONDS } from '../data/config';
import { Menu } from '../ui/menu';
import { formatNumber } from '../util/format';
import { pixelText } from '../util/text';
import { DebugOverlay } from './DebugOverlay';
import type { PackSceneData } from './PackScene';

interface EView { img: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; phase: number; flash: number; e: Enemy }
interface UView { img: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; spark?: Phaser.GameObjects.Image; phase: number; u: Unit; lx: number; ly: number }

/** Spielfeld: zeichnet nur, die Regeln stehen in /systems. */
export class GameScene extends Phaser.Scene {
  meta!: MetaState;
  run!: RunState;
  speed = 1;
  armed: SpellId | null = null;
  packOpen = false;
  phase: 'prep' | 'opening' | 'battle' | 'ended' = 'prep';
  private openQ: PackId[] = [];
  private prepBanner?: Phaser.GameObjects.Container;
  menu!: Menu;
  private eviews = new Map<number, EView>();
  private uviews = new Map<number, UView>();
  private pviews = new Map<number, Phaser.GameObjects.Image>();
  private tower!: Phaser.GameObjects.Image;
  private flag!: Phaser.GameObjects.Image;
  private bars!: Phaser.GameObjects.Graphics;
  private cursorGfx!: Phaser.GameObjects.Graphics;
  private shieldGfx!: Phaser.GameObjects.Graphics;
  private overlay?: Phaser.GameObjects.Container;
  private debug!: DebugOverlay;
  private saveT = 0;
  private bg!: Phaser.GameObjects.Image;
  private hitBudget = 0;

  constructor() { super('game'); }

  create(): void {
    this.meta = loadMeta();
    setSoundEnabled(this.meta.settings.sound);
    this.cameras.main.setViewport(0, 0, FIELD.w, FIELD.h);
    this.bg = this.add.image(0, 0, 'field_bg').setOrigin(0).setDepth(0);
    this.input.setDefaultCursor('crosshair');

    this.tower = this.add.image(TOWER.x, TOWER.y + 30, 'tower').setOrigin(0.5, 1).setDepth(TOWER.y + 30);
    this.flag = this.add.image(TOWER.x - 17, TOWER.y - 22, 'flag').setOrigin(0, 0.5).setDepth(TOWER.y + 31);
    this.tweens.add({ targets: this.flag, scaleX: { from: 1, to: 0.7 }, yoyo: true, duration: 380, repeat: -1 });
    this.shieldGfx = this.add.graphics().setDepth(TOWER.y + 40);
    this.bars = this.add.graphics().setDepth(8000);
    this.cursorGfx = this.add.graphics().setDepth(8500);

    this.debug = new DebugOverlay(this, {
      info: () => `${Math.round(this.game.loop.actualFps)}FPS K${this.run.chapter} W${this.run.wave} x${this.speed}\nMonster ${this.run.enemies.length} Helden ${this.run.units.length}\nKasse ${formatNumber(this.meta.coins)} Beute ${formatNumber(this.run.coins)}`,
      setSpeed: n => { this.speed = n; },
      addWave: d => setWave(this.run, this.run.wave + d),
      healTower: () => { this.run.tower.hp = this.run.tower.max; },
      killAll: () => { this.run.enemies.forEach(e => { e.dead = true; }); },
      restart: () => this.enterPrep(),
      addCoins: () => { this.meta.coins += Math.max(100, this.meta.coins); saveMeta(this.meta); },
      addMastery: () => { this.meta.mastery += 100; saveMeta(this.meta); }
    });

    const kb = this.input.keyboard!;
    kb.on('keydown-SPACE', () => { if (this.menu.isOpen || this.packOpen) return; if (this.run.ended) this.enterPrep(); else if (this.phase === 'prep') this.startRound(); });
    kb.on('keydown-ESC', () => { if (this.armed) this.armed = null; else this.openMenu(); });
    kb.on('keydown-M', () => this.openMenu());
    SPELL_IDS.forEach((_id, i) => kb.on('keydown-' + (i + 1 === 1 ? 'ONE' : i + 1 === 2 ? 'TWO' : i + 1 === 3 ? 'THREE' : i + 1 === 4 ? 'FOUR' : i + 1 === 5 ? 'FIVE' : 'SIX'), () => { if (!this.debug.visible) this.useSpellSlot(i); }));
    this.input.on('pointerdown', (p: Phaser.Input.Pointer) => { unlockAudio(); this.onPointer(p); });
    window.addEventListener('beforeunload', () => saveMeta(this.meta));
    document.addEventListener('visibilitychange', () => { if (document.hidden) saveMeta(this.meta); });

    this.menu = new Menu({
      meta: () => this.meta, run: () => this.run,
      iconUrl: key => this.iconUrl(key), inPrep: () => this.phase === 'prep',
      close: () => { /* Spiel läuft weiter */ },
      startChapter: ch => { this.meta.chapter = ch; this.enterPrep(); },
      save: () => saveMeta(this.meta),
      wipe: () => { localStorage.clear(); this.meta = createMeta(); this.enterPrep(); },
      settingsChanged: () => { setSoundEnabled(this.meta.settings.sound); saveMeta(this.meta); }
    });

    this.enterPrep();
    (window as unknown as { __game?: unknown }).__game = this;
  }

  private iconCache = new Map<string, string>();
  iconUrl(key: string): string {
    let u = this.iconCache.get(key);
    if (!u) { const img = this.textures.get(key).getSourceImage() as HTMLCanvasElement; u = img.toDataURL(); this.iconCache.set(key, u); }
    return u;
  }

  openMenu(tab?: 'troops' | 'skills'): void { if (!this.menu.isOpen && !this.packOpen && performance.now() - this.menu.closedAt > 200) { sfx('click'); this.armed = null; this.menu.open(tab); } }

  /** Vorbereitung: Packs kaufen, Truppen verbessern, Kapitel waehlen. Die Schlacht beginnt erst mit startRound(). */
  enterPrep(): void {
    this.eviews.forEach(v => { v.img.destroy(); v.shadow.destroy(); }); this.eviews.clear();
    this.uviews.forEach(v => { v.img.destroy(); v.shadow.destroy(); v.spark?.destroy(); }); this.uviews.clear();
    this.pviews.forEach(v => v.destroy()); this.pviews.clear();
    this.overlay?.destroy(); this.overlay = undefined; this.armed = null; this.packOpen = false; this.openQ = [];
    this.run = initRun(createRun({ meta: this.meta }));
    this.phase = 'prep';
    this.bg.setTint(chapterDef(this.run.chapter).tint);
    this.showPrepBanner();
    saveMeta(this.meta);
  }

  private showPrepBanner(): void {
    this.prepBanner?.destroy();
    const ch = chapterDef(this.run.chapter), c = this.add.container(0, 0).setDepth(9000);
    c.add(pixelText(this, FIELD.w / 2, 52, 'VORBEREITUNG', { size: 16, color: PAL.gold, origin: [0.5, 0.5] }));
    c.add(pixelText(this, FIELD.w / 2, 76, `Kapitel ${ch.id}: ${ch.name}`, { size: 8, origin: [0.5, 0.5] }));
    const hint = pixelText(this, FIELD.w / 2, 330, 'Kaufe Packs rechts, dann RUNDE STARTEN [LEERTASTE]', { size: 8, color: PAL.dim, origin: [0.5, 0.5] });
    c.add(hint); this.tweens.add({ targets: hint, alpha: 0.4, yoyo: true, repeat: -1, duration: 800 });
    this.prepBanner = c;
  }

  /** Pack in die Tasche kaufen (nur in der Vorbereitung). */
  buyBag(id: PackId): void {
    if (this.phase !== 'prep' || this.paused) return;
    if (!buyToBag(this.meta, id)) { sfx('deny'); return; }
    sfx('buy'); saveMeta(this.meta);
  }

  /** Runde starten: erst werden alle Packs aus der Tasche geoeffnet, dann beginnt die Schlacht. */
  startRound(): void {
    if (this.phase !== 'prep' || this.paused) return;
    unlockAudio();
    this.prepBanner?.destroy(); this.prepBanner = undefined;
    this.openQ = openingQueue(this.run);
    this.phase = 'opening';
    this.openNext();
  }

  private openNext(): void {
    const id = this.openQ.shift();
    if (!id) { this.beginBattle(); return; }
    const pull = rollCard(this.run, id);
    if (this.meta.settings.autoCommons && pull.rarity === 'common' && !pull.foil && !pull.isNew) { applyPull(this.run, pull); sfx('pop'); this.time.delayedCall(60, () => this.openNext()); return; }
    this.packOpen = true;
    const total = this.openQ.length + 1;
    const data: PackSceneData = {
      packId: id, pull, rerolls: this.run.rerollsLeft, remaining: total,
      reroll: () => reroll(this.run, id),
      accept: (final: Pull) => { applyPull(this.run, final); this.packOpen = false; this.scene.stop('pack'); this.time.delayedCall(80, () => this.openNext()); },
      skipAll: (final: Pull) => {
        applyPull(this.run, final);
        for (const q of this.openQ) applyPull(this.run, rollCard(this.run, q));
        this.openQ = []; this.packOpen = false; this.scene.stop('pack'); this.time.delayedCall(80, () => this.openNext());
      }
    };
    this.scene.launch('pack', data);
  }

  private beginBattle(): void {
    beginBattle(this.run); this.phase = 'battle'; saveMeta(this.meta);
    this.announce(`WELLE 1`);
  }

  get paused(): boolean { return this.packOpen || this.menu.isOpen; }

  // ---------- Eingabe ----------
  private inField(p: Phaser.Input.Pointer): boolean { return p.x >= 0 && p.x < FIELD.w && p.y > TOPBAR_H; }

  private onPointer(p: Phaser.Input.Pointer): void {
    if (this.paused || !this.inField(p) || this.phase !== 'battle' || this.run.ended) return;
    if (this.armed) {
      if (castSpell(this.run, this.armed, p.x, p.y)) this.armed = null; else sfx('deny');
      return;
    }
    if (cursorAttack(this.run, p.x, p.y)) this.cursorPulse = 1;
  }
  private cursorPulse = 0;

  useSpellSlot(i: number): void {
    const id = SPELL_IDS[i]; if (this.paused || this.phase !== 'battle' || this.run.ended || !this.run.spells[id]) return;
    this.castOrArm(id);
  }
  castOrArm(id: SpellId): void {
    if (!canCast(this.run, id)) { sfx('deny'); return; }
    if (SPELLS[id].target === 'area') { this.armed = this.armed === id ? null : id; sfx('click'); }
    else { this.armed = null; castSpell(this.run, id); }
  }

  // ---------- Schleife ----------
  update(_t: number, delta: number): void {
    if (!this.paused) {
      const dt = Math.min(delta / 1000, 0.1) * this.speed;
      const steps = Math.max(1, Math.ceil(dt / 0.05));
      for (let i = 0; i < steps; i++) stepRun(this.run, dt / steps);
      // Cursor gedrückt halten = Dauerfeuer
      const p = this.input.activePointer;
      if (p.isDown && this.inField(p) && !this.armed && this.phase === 'battle' && !this.run.ended && cursorAttack(this.run, p.x, p.y)) this.cursorPulse = 1;
    }
    this.hitBudget = 6;
    const ev = this.run.events; this.run.events = [];
    for (const e of ev) this.handle(e);
    this.syncViews(delta / 1000);
    this.drawBars();
    this.drawCursor(delta / 1000);

    this.saveT += delta / 1000;
    if (this.saveT >= AUTOSAVE_SECONDS) { this.saveT = 0; saveMeta(this.meta); }
    this.debug.update();
  }

  // ---------- Ereignisse ----------
  private handle(e: GameEvent): void {
    switch (e.t) {
      case 'spawn': this.addEView(e.enemy); break;
      case 'unitSpawn': this.addUView(e.unit); break;
      case 'wave': this.announce(e.boss ? 'BOSS!' : `WELLE ${e.wave}`, e.boss ? 20 : 16); sfx(e.boss ? 'boss' : 'horn'); if (e.boss) this.cameras.main.shake(300, 0.004); break;
      case 'towerHit': this.onTowerHit(e.dmg, e.blocked); break;
      case 'hit': this.onHit(e); break;
      case 'heal': this.floatText(e.x, e.y, '+' + formatNumber(e.amount), '#6ee08a'); this.sparks(e.x, e.y, 0x6ee08a, 5); break;
      case 'enemyDie': this.onEnemyDie(e.enemy); break;
      case 'unitDie': this.onUnitDie(e.unit); break;
      case 'cursor': this.ring(e.x, e.y, e.r + 4, 0xffffff, 160); if (e.hits) sfx('hit'); break;
      case 'spell': this.onSpell(e.id, e.x, e.y, e.r); break;
      case 'bolt': this.bolt(e.pts); sfx('spell'); break;
      case 'leap': this.leapTrail(e.x1, e.y1, e.x2, e.y2); break;
      case 'coin': if (e.amount >= 2.5) this.floatText(e.x, e.y - 6, '+' + formatNumber(e.amount), PAL.gold, 0.8); this.sparks(e.x, e.y - 4, 0xffd24a, 2); sfx('coin'); break;
      case 'shot': sfx('shoot'); break;
      case 'quest': this.announce('QUEST: ' + e.name, 8); sfx('quest'); break;
      case 'end': this.onEnd(e.won); break;
    }
  }

  private onHit(e: Extract<GameEvent, { t: 'hit' }>): void {
    const v = this.eviews.get(e.uid); if (v) v.flash = 0.07;
    sfx('hit');
    if (e.boss) this.cameras.main.shake(50, 0.0025);
    if ((e.crit || e.boss || Math.random() < 0.22) && this.hitBudget > 0) {
      this.hitBudget--; this.floatText(e.x + (Math.random() - 0.5) * 8, e.y - 12, formatNumber(e.dmg) + (e.crit ? '!' : ''), e.crit ? '#ffe14a' : '#ffffff', e.crit ? 1 : 0.85);
    }
  }

  /** Kurzes violettes Riss-Leuchten, wo ein Monster erscheint. */
  private rift(x: number, y: number, boss: boolean): void {
    const r = this.add.image(x, y - 4, 'portal').setDepth(y - 1).setScale(0.2).setAlpha(0.9);
    this.tweens.add({ targets: r, scale: boss ? 1.4 : 0.7, alpha: 0, angle: 180, duration: 520, ease: 'Cubic.out', onComplete: () => r.destroy() });
    this.sparks(x, y - 4, 0x9a5af0, boss ? 14 : 4);
  }

  private onEnemyDie(en: Enemy): void {
    sfx('pop');
    this.sparks(en.x, en.y - 4, en.boss ? 0xff6a4a : 0xffffff, en.boss ? 30 : 8);
    this.sparks(en.x, en.y - 4, 0x9a5af0, en.boss ? 20 : 5);
    if (en.boss) { this.cameras.main.shake(500, 0.01); this.cameras.main.flash(260, 255, 200, 120); }
  }

  private onUnitDie(u: Unit): void {
    sfx('pop'); this.sparks(u.x, u.y - 4, 0xff6a7a, 10);
    this.floatText(u.x, u.y - 10, u.minion ? '' : 'X', '#ff6a7a');
  }

  private onTowerHit(dmg: number, blocked: boolean): void {
    if (blocked) { this.ring(TOWER.x, TOWER.y, 34, 0x8ac0ff, 160); return; }
    sfx('tower');
    this.tower.setTint(0xff6a6a); this.time.delayedCall(80, () => this.tower.clearTint());
    this.tweens.add({ targets: this.tower, x: TOWER.x + 1, yoyo: true, duration: 30, repeat: 1, onComplete: () => { this.tower.x = TOWER.x; } });
    if (this.hitBudget > 0) { this.hitBudget--; this.floatText(TOWER.x + (Math.random() - 0.5) * 36, TOWER.y - 20, '-' + formatNumber(dmg), '#ff6a7a'); }
    this.cameras.main.shake(70, 0.002);
  }

  private onSpell(id: SpellId | 'fireball', x: number, y: number, r: number): void {
    sfx('spell');
    const col: Record<string, number> = { fireball: 0xff8a2a, frost: 0x8fe8ff, heal: 0x6ee08a, shield: 0x8ac0ff, stun: 0xb86bff, thunder: 0xffe66a };
    const c = col[id] ?? 0xffffff;
    if (r > 0) { this.ring(x, y, r, c, 360); this.ring(x, y, r * 0.6, 0xffffff, 240); }
    this.sparks(x, y, c, 16);
    if (id === 'fireball' && r > 20) this.cameras.main.shake(120, 0.004);
    if (id === 'thunder') { this.cameras.main.flash(120, 255, 240, 140); this.cameras.main.shake(160, 0.004); }
  }

  // ---------- Effekt-Helfer ----------
  private floatText(x: number, y: number, str: string, color: string, scale = 1): void {
    if (!str) return;
    const t = pixelText(this, x, y, str, { size: 8, color, origin: [0.5, 1] }).setDepth(9000).setScale(scale);
    this.tweens.add({ targets: t, y: y - 16, alpha: 0, duration: 650, ease: 'Cubic.out', onComplete: () => t.destroy() });
  }
  private ring(x: number, y: number, r: number, color: number, dur: number): void {
    const g = this.add.circle(x, y, Math.max(4, r * 0.3), color, 0.18).setStrokeStyle(2, color).setDepth(7000);
    this.tweens.add({ targets: g, radius: r, alpha: 0, duration: dur, ease: 'Cubic.out', onComplete: () => g.destroy() });
  }
  private sparks(x: number, y: number, color: number, n: number): void {
    this.add.particles(x, y, 'px', { speed: { min: 25, max: 90 }, lifespan: 360, scale: { start: 1.4, end: 0 }, tint: color, emitting: false, gravityY: 60 }).setDepth(7500).explode(n);
  }
  private bolt(pts: { x: number; y: number }[]): void {
    const g = this.add.graphics().setDepth(7800);
    g.lineStyle(3, 0xb8e8ff, 1);
    g.beginPath(); g.moveTo(pts[0].x, pts[0].y);
    for (let i = 1; i < pts.length; i++) {
      const a = pts[i - 1], b = pts[i];
      for (let k = 1; k <= 4; k++) { const t = k / 4; g.lineTo(a.x + (b.x - a.x) * t + (k < 4 ? (Math.random() - 0.5) * 9 : 0), a.y + (b.y - a.y) * t + (k < 4 ? (Math.random() - 0.5) * 9 : 0)); }
    }
    g.strokePath(); g.lineStyle(1, 0xffffff, 1); g.strokePath();
    this.tweens.add({ targets: g, alpha: 0, duration: 200, onComplete: () => g.destroy() });
  }
  private leapTrail(x1: number, y1: number, x2: number, y2: number): void {
    const g = this.add.graphics().setDepth(7800); g.lineStyle(2, 0xffd24a, 1); g.lineBetween(x1, y1 - 6, x2, y2 - 6);
    this.tweens.add({ targets: g, alpha: 0, duration: 220, onComplete: () => g.destroy() });
    this.sparks(x2, y2 - 4, 0xffd24a, 10);
  }
  announce(msg: string, size = 16): void {
    const t = pixelText(this, FIELD.w / 2, 70, msg, { size, color: PAL.gold, origin: [0.5, 0.5] }).setDepth(9500).setAlpha(0);
    this.tweens.add({ targets: t, alpha: 1, y: 62, duration: 250, hold: 800, yoyo: true, onComplete: () => t.destroy() });
  }

  // ---------- Views ----------
  private addEView(e: Enemy): void {
    const shadow = this.add.image(e.x, e.y, 'shadow').setAlpha(0.55).setScale(e.boss ? 2 : 1);
    const img = this.add.image(e.x, e.y, e.def.id).setOrigin(0.5, 1);
    const sc = e.def.scale ?? 1;
    img.setScale(0); this.tweens.add({ targets: img, scale: sc, duration: 220, ease: 'Back.out' });
    this.eviews.set(e.uid, { img, shadow, phase: Math.random() * 6, flash: 0, e });
    this.rift(e.x, e.y, e.boss);
  }
  private addUView(u: Unit): void {
    const key = u.minion && u.id !== 'squire' ? 'skeleton' : u.id;
    const shadow = this.add.image(u.x, u.y, 'shadow').setAlpha(0.5);
    const img = this.add.image(u.x, u.y, key).setOrigin(0.5, 1);
    img.setScale(0); this.tweens.add({ targets: img, scale: 1, duration: 260, ease: 'Back.out' });
    const spark = u.foil ? this.add.image(u.x, u.y - 20, 'spark').setDepth(7600) : undefined;
    this.uviews.set(u.uid, { img, shadow, spark, phase: Math.random() * 6, u, lx: u.x, ly: u.y });
    if (!u.minion) { this.ring(u.x, u.y, 22, 0xffd24a, 300); sfx('spawn'); }
  }

  private syncViews(dt: number): void {
    const t = this.time.now / 1000;
    const aliveE = new Set<number>();
    for (const e of this.run.enemies) {
      aliveE.add(e.uid);
      let v = this.eviews.get(e.uid); if (!v) { this.addEView(e); v = this.eviews.get(e.uid)!; }
      const bob = Math.abs(Math.sin(t * (4 + e.def.speed / 12) + v.phase)) * (e.def.id === 'slime' || e.def.id === 'boss_slime' ? 2.5 : 1.5) * (e.stunT > 0 ? 0 : 1);
      v.img.setPosition(Math.round(e.x), Math.round(e.y - bob)).setFlipX(e.facing < 0).setDepth(e.y);
      v.shadow.setPosition(Math.round(e.x), Math.round(e.y)).setDepth(e.y - 1);
      if (v.flash > 0) { v.flash -= dt; v.img.setTintFill(0xffffff); } else if (e.stunT > 0) v.img.setTint(0xb8a0ff); else if (e.slowT > 0) v.img.setTint(0x8fd0ff); else v.img.clearTint();
      if (e.def.invisible) v.img.setAlpha(e.revealT > 0 || Math.hypot(e.x - TOWER.x, e.y - TOWER.y) < 105 ? 0.8 : 0.22);
    }
    for (const [uid, v] of this.eviews) if (!aliveE.has(uid)) { v.img.destroy(); v.shadow.destroy(); this.eviews.delete(uid); }

    const aliveU = new Set<number>();
    for (const u of this.run.units) {
      aliveU.add(u.uid);
      let v = this.uviews.get(u.uid); if (!v) { this.addUView(u); v = this.uviews.get(u.uid)!; }
      const moving = Math.hypot(u.x - v.lx, u.y - v.ly) > 0.15; v.lx = u.x; v.ly = u.y;
      const bob = moving ? Math.abs(Math.sin(t * 11 + v.phase)) * 2 : Math.sin(t * 2 + v.phase) * 0.6;
      const sq = u.atkAnim > 0 ? 1 + u.atkAnim * 0.18 : 1;
      v.img.setPosition(Math.round(u.x), Math.round(u.y - Math.max(0, bob))).setFlipX(u.facing < 0).setDepth(u.y).setScale(sq, 2 - sq);
      v.shadow.setPosition(Math.round(u.x), Math.round(u.y)).setDepth(u.y - 1);
      if (v.spark) { v.spark.setPosition(Math.round(u.x), Math.round(u.y - 22 + Math.sin(t * 3 + v.phase) * 2)); { const c = Phaser.Display.Color.HSVToRGB((t * 0.6 + v.phase) % 1, 0.6, 1) as Phaser.Types.Display.ColorObject; v.spark.setTint(Phaser.Display.Color.GetColor(c.r, c.g, c.b)); } v.spark.setAlpha(0.5 + 0.5 * Math.sin(t * 8 + v.phase)); }
      if (u.buff > 1) v.img.setTint(0xffe9a0); else v.img.clearTint();
    }
    for (const [uid, v] of this.uviews) if (!aliveU.has(uid)) { v.img.destroy(); v.shadow.destroy(); v.spark?.destroy(); this.uviews.delete(uid); }

    // Projektile
    const aliveP = new Set<number>();
    for (const p of this.run.projs) {
      aliveP.add(p.uid);
      let img = this.pviews.get(p.uid);
      if (!img) { img = this.add.image(p.x, p.y, this.projTex(p)).setDepth(7000); if (p.kind !== 'arrow' && p.kind !== 'ball') img.setTint(p.color).setBlendMode(Phaser.BlendModes.ADD); this.pviews.set(p.uid, img); }
      img.setPosition(Math.round(p.x), Math.round(p.y)); if (p.kind === 'arrow') img.setRotation(Math.atan2(p.ty - p.y, p.tx - p.x));
    }
    for (const [uid, img] of this.pviews) if (!aliveP.has(uid)) { img.destroy(); this.pviews.delete(uid); }

    this.flag.setVisible(true);
    this.shieldGfx.clear();
    if (this.run.tower.shieldT > 0) { this.shieldGfx.lineStyle(2, 0x8ac0ff, 0.5 + 0.3 * Math.sin(t * 10)); this.shieldGfx.strokeCircle(TOWER.x, TOWER.y, 34); this.shieldGfx.fillStyle(0x8ac0ff, 0.12); this.shieldGfx.fillCircle(TOWER.x, TOWER.y, 34); }
  }
  private projTex(p: Proj): string { return p.kind === 'arrow' ? 'arrow' : p.kind === 'ball' ? 'ball' : 'orb'; }

  private drawBars(): void {
    const g = this.bars; g.clear();
    const bar = (x: number, y: number, w: number, f: number, col: number) => {
      g.fillStyle(0x0b0812, 1).fillRect(Math.round(x - w / 2) - 1, Math.round(y) - 1, w + 2, 4);
      g.fillStyle(0x33121a, 1).fillRect(Math.round(x - w / 2), Math.round(y), w, 2);
      g.fillStyle(col, 1).fillRect(Math.round(x - w / 2), Math.round(y), Math.max(1, Math.round(w * f)), 2);
    };
    for (const e of this.run.enemies) if (e.boss || e.hp < e.maxHp) bar(e.x, e.y - (e.boss ? 44 : 18 + e.def.radius * 0.4), e.boss ? 40 : 14, Math.max(0, e.hp / e.maxHp), e.boss ? 0xff6a4a : 0x5ee08a);
    for (const u of this.run.units) if (u.hp < u.maxHp) bar(u.x, u.y - 19, 14, Math.max(0, u.hp / u.maxHp), 0x4da3ff);
  }

  private drawCursor(dt: number): void {
    const g = this.cursorGfx; g.clear();
    const p = this.input.activePointer;
    if (this.paused || !this.inField(p) || this.run.ended) return;
    if (this.armed) {
      const d = SPELLS[this.armed]; g.lineStyle(2, 0xffd24a, 1).strokeCircle(p.x, p.y, d.radius); g.fillStyle(0xffd24a, 0.14).fillCircle(p.x, p.y, d.radius);
      return;
    }
    this.cursorPulse = Math.max(0, this.cursorPulse - dt * 6);
    const r = BALANCE.cursorRadius * this.run.mods.cursorRadius, ready = this.run.cursorCd <= 0;
    g.lineStyle(1, ready ? 0xffffff : 0x8f84b3, 0.8).strokeCircle(p.x, p.y, r + this.cursorPulse * 4);
    if (!ready) { const f = 1 - this.run.cursorCd / (BALANCE.cursorCd * this.run.mods.cursorSpeed); g.lineStyle(2, 0xffd24a, 0.9).beginPath().arc(p.x, p.y, r + 3, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0, Math.min(1, f))).strokePath(); }
  }

  // ---------- Run-Ende ----------
  private onEnd(won: boolean): void {
    this.phase = 'ended'; saveMeta(this.meta);
    sfx(won ? 'win' : 'lose');
    if (!won) this.cameras.main.shake(400, 0.008);
    this.time.delayedCall(won ? 700 : 900, () => this.showEnd(won));
  }

  private showEnd(won: boolean): void {
    this.overlay?.destroy();
    const r = this.run, c = this.add.container(0, 0).setDepth(9800);
    c.add(this.add.rectangle(0, 0, FIELD.w, FIELD.h, 0x05030a, 0.82).setOrigin(0));
    const cx = FIELD.w / 2;
    c.add(pixelText(this, cx, 64, won ? 'KAPITEL GESCHAFFT!' : 'TURM GEFALLEN', { size: 16, color: won ? PAL.gold : '#ff6a7a', origin: [0.5, 0.5] }));
    const lines = [
      `Welle ${r.wave}   Zeit ${Math.floor(r.time / 60)}:${String(Math.floor(r.time % 60)).padStart(2, '0')}`,
      `Kills ${formatNumber(r.stats.kills)}   Packs ${r.stats.packs}   Neu entdeckt ${r.stats.discoveries}`,
      `COINS +${formatNumber(r.coins)}    MASTERY +${formatNumber(r.masteryGain)}`
    ];
    lines.forEach((l, i) => c.add(pixelText(this, cx, 108 + i * 18, l, { size: 8, color: i === 2 ? '#b86bff' : PAL.text, origin: [0.5, 0.5] })));
    if (won) {
      const ch = chapterDef(r.chapter);
      c.add(pixelText(this, cx, 176, ch.unlocksPack ? `Neu: ${ch.unlocksPack.toUpperCase()}-PACK freigeschaltet!` : 'Kapitel besiegt!', { size: 8, color: '#6ee08a', origin: [0.5, 0.5] }));
    }
    const mk = (y: number, label: string, fn: () => void, col: string) => {
      const b = this.add.rectangle(cx, y, 200, 24, 0x171226).setStrokeStyle(2, Phaser.Display.Color.HexStringToColor(col).color).setInteractive({ useHandCursor: true });
      b.on('pointerover', () => b.setFillStyle(0x2a2142)); b.on('pointerout', () => b.setFillStyle(0x171226)); b.on('pointerdown', fn);
      c.add(b); c.add(pixelText(this, cx, y, label, { size: 8, color: col, origin: [0.5, 0.5] }));
    };
    mk(214, 'ZUR VORBEREITUNG [LEERTASTE]', () => this.enterPrep(), PAL.gold);
    mk(246, 'SKILL-BAUM [M]', () => this.menu.open('skills'), '#b86bff');
    this.overlay = c;
  }

  buySkillDebug(id: string): boolean { return buySkill(this.meta, id); }
  get heroCount(): number { return Object.keys(HEROES).length; }
}
