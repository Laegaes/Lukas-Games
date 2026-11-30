import Phaser from 'phaser';
import { HEROES, RARITY_NAME, SPELLS, SPELL_IDS, isHero, type CardId, type SpellId } from '../data/cards';
import { BUILDINGS, BUILDING_IDS } from '../data/buildings';
import { chapterDef } from '../data/chapters';
import { AUTOSAVE_SECONDS, FIELD, PAL, RARITY_COLOR, TOPBAR_H, TOWER } from '../data/config';
import { BALANCE } from '../data/balance';
import { sfx, setSoundEnabled, unlockAudio } from '../audio/sfx';
import { buySkill, createMeta, loadMeta, saveMeta, type MetaState } from '../systems/meta';
import { beginBattle, clickPack } from '../systems/packs';
import { buildingInterval, buildingLevel } from '../systems/buildings';
import { createRun, cursorAttack, initRun, stepRun } from '../systems/run';
import { startPrep } from '../systems/shop';
import { castSpell, canCast } from '../systems/spells';
import type { Enemy, FieldPack, GameEvent, Proj, RunState, Unit } from '../systems/state';
import { setWave } from '../systems/waves';
import { Prep } from '../ui/prep';
import { formatNumber } from '../util/format';
import { mulberry32 } from '../util/rng';
import { pixelText } from '../util/text';
import { DebugOverlay } from './DebugOverlay';

interface EView { img: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; phase: number; flash: number; e: Enemy }
interface UView { img: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; spark?: Phaser.GameObjects.Image; phase: number; u: Unit; lx: number; ly: number }
interface PackView { img: Phaser.GameObjects.Image; pack: string }

/** Spielfeld (nur Schlacht): zeichnet, die Regeln stehen in /systems. Die Vorbereitung ist ein DOM-Bildschirm (ui/prep.ts). */
export class GameScene extends Phaser.Scene {
  meta!: MetaState;
  run!: RunState;
  speed = 1;
  armed: SpellId | null = null;
  phase: 'prep' | 'battle' | 'ended' = 'prep';
  prep!: Prep;
  private eviews = new Map<number, EView>();
  private uviews = new Map<number, UView>();
  private pviews = new Map<number, Phaser.GameObjects.Image>();
  private fpviews = new Map<number, PackView>();
  private bviews: Phaser.GameObjects.Image[] = [];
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
  private packCd = 0;
  private cursorPulse = 0;
  private iconCache = new Map<string, string>();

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
      info: () => `${Math.round(this.game.loop.actualFps)}FPS K${this.run.chapter} W${this.run.wave} x${this.speed}\nMonster ${this.run.enemies.length} Helden ${this.run.units.length}\nPacks ${this.run.fieldPacks.length} Einkommen ${this.meta.income}`,
      setSpeed: n => { this.speed = n; },
      addWave: d => setWave(this.run, this.run.wave + d),
      healTower: () => { this.run.tower.hp = this.run.tower.max; },
      killAll: () => { this.run.enemies.forEach(e => { e.dead = true; }); },
      restart: () => this.enterPrep(),
      addCoins: () => { this.meta.coins += 10; this.meta.gems += 10; saveMeta(this.meta); this.prep.refresh(); },
      addMastery: () => { this.meta.mastery += 200; saveMeta(this.meta); this.prep.refresh(); }
    });

    const kb = this.input.keyboard!;
    kb.on('keydown-SPACE', () => { if (this.prep.isOpen) return; if (this.phase === 'ended') this.enterPrep(); });
    kb.on('keydown-ESC', () => { if (this.armed) this.armed = null; else this.openView(); });
    kb.on('keydown-M', () => this.openView());
    const keyNames = ['ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX'];
    SPELL_IDS.forEach((_id, i) => kb.on('keydown-' + keyNames[i], () => { if (!this.debug.visible) this.useSpellSlot(i); }));
    this.input.on('pointerdown', (p: Phaser.Input.Pointer) => { unlockAudio(); this.onPointer(p); });
    window.addEventListener('beforeunload', () => saveMeta(this.meta));
    document.addEventListener('visibilitychange', () => { if (document.hidden) saveMeta(this.meta); });

    this.prep = new Prep({
      meta: () => this.meta, run: () => this.run,
      iconUrl: key => this.iconUrl(key),
      battle: () => this.startBattle(),
      close: () => { /* Ansicht zu, Schlacht laeuft weiter */ },
      changeChapter: ch => { this.meta.chapter = Math.max(1, Math.min(ch, this.meta.cleared + 1, 5)); this.bg.setTint(chapterDef(this.meta.chapter).tint); saveMeta(this.meta); this.prep.refresh(); },
      save: () => saveMeta(this.meta),
      wipe: () => { localStorage.clear(); this.meta = createMeta(); this.enterPrep(); },
      settingsChanged: () => { setSoundEnabled(this.meta.settings.sound); saveMeta(this.meta); },
      sfx: k => sfx(k)
    });

    this.enterPrep();
    (window as unknown as { __game?: unknown }).__game = this;
    (window as unknown as { __click?: (uid: number) => void }).__click = uid => { if (this.phase === 'battle') clickPack(this.run, uid); };
  }

  iconUrl(key: string): string {
    let u = this.iconCache.get(key);
    if (!u) { const img = this.textures.get(key).getSourceImage() as HTMLCanvasElement; u = img.toDataURL(); this.iconCache.set(key, u); }
    return u;
  }

  get paused(): boolean { return this.prep.isOpen; }

  /** Ansicht (Upgrades, Sammlung, Quests, Optionen) waehrend der Schlacht; die Schlacht pausiert dabei. */
  openView(): void { if (this.phase === 'battle' && !this.prep.isOpen && performance.now() - this.prep.closedAt > 200) { sfx('click'); this.armed = null; this.prep.showView(); } }

  // ---------- Vorbereitung / Schlacht ----------
  /** Vorbereitung: Shop, Upgrades, Kapitelwahl. Alles andere liegt im DOM-Bildschirm. */
  enterPrep(): void {
    this.clearViews();
    this.overlay?.destroy(); this.overlay = undefined; this.armed = null; this.phase = 'prep';
    if (!this.meta.prepActive || !this.meta.offers.length) startPrep(this.meta, mulberry32((Math.random() * 2 ** 32) >>> 0));
    this.run = createRun({ meta: this.meta });
    this.bg.setTint(chapterDef(this.meta.chapter).tint);
    saveMeta(this.meta);
    this.prep.showPrep();
  }

  private clearViews(): void {
    this.eviews.forEach(v => { v.img.destroy(); v.shadow.destroy(); }); this.eviews.clear();
    this.uviews.forEach(v => { v.img.destroy(); v.shadow.destroy(); v.spark?.destroy(); }); this.uviews.clear();
    this.pviews.forEach(v => v.destroy()); this.pviews.clear();
    this.fpviews.forEach(v => v.img.destroy()); this.fpviews.clear();
    this.bviews.forEach(v => v.destroy()); this.bviews = [];
  }

  /** Schlacht starten: frische Mods, gekaufte Packs/Helden aufs Feld, Wellen laufen ohne Pause. */
  startBattle(): void {
    unlockAudio(); this.clearViews();
    this.run = initRun(createRun({ meta: this.meta }));
    beginBattle(this.run);
    this.phase = 'battle'; this.speed = 1;
    this.bg.setTint(chapterDef(this.run.chapter).tint);
    for (const id of BUILDING_IDS) if (buildingLevel(this.run, id) > 0) { const b = BUILDINGS[id]; this.bviews.push(this.add.image(b.x, b.y, 'b_' + id).setOrigin(0.5, 1).setDepth(b.y)); }
    saveMeta(this.meta);
    this.announce(`KAPITEL ${this.run.chapter}: ${chapterDef(this.run.chapter).name.toUpperCase()}`, 12);
    this.time.delayedCall(1400, () => this.announce('WELLE 1'));
  }

  // ---------- Eingabe ----------
  private inField(p: Phaser.Input.Pointer): boolean { return p.x >= 0 && p.x < FIELD.w && p.y > TOPBAR_H; }
  private packAt(x: number, y: number): FieldPack | null {
    let best: FieldPack | null = null, bd = 15;
    for (const fp of this.run.fieldPacks) { const d = Math.hypot(fp.x - x, fp.y - 10 - y); if (d < bd) { bd = d; best = fp; } }
    return best;
  }

  private onPointer(p: Phaser.Input.Pointer): void {
    if (this.paused || !this.inField(p) || this.phase !== 'battle' || this.run.ended) return;
    if (this.armed) { if (castSpell(this.run, this.armed, p.x, p.y)) this.armed = null; else sfx('deny'); return; }
    const fp = this.packAt(p.x, p.y);
    if (fp) { clickPack(this.run, fp.uid); this.packCd = 0.12; return; }
    if (cursorAttack(this.run, p.x, p.y)) this.cursorPulse = 1;
  }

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
    const real = delta / 1000;
    if (!this.paused && this.phase === 'battle') {
      const dt = Math.min(real, 0.1) * this.speed;
      const steps = Math.max(1, Math.ceil(dt / 0.05));
      for (let i = 0; i < steps; i++) stepRun(this.run, dt / steps);
      // Maustaste halten: Packs weiter anklicken, sonst Cursor-Dauerfeuer
      const p = this.input.activePointer; this.packCd -= real;
      if (p.isDown && this.inField(p) && !this.armed && !this.run.ended) {
        const fp = this.packAt(p.x, p.y);
        if (fp) { if (this.packCd <= 0) { clickPack(this.run, fp.uid); this.packCd = 0.12; } }
        else if (cursorAttack(this.run, p.x, p.y)) this.cursorPulse = 1;
      }
    }
    this.hitBudget = 6;
    const ev = this.run.events; this.run.events = [];
    for (const e of ev) this.handle(e);
    this.syncViews(real);
    this.drawBars();
    this.drawCursor(real);
    this.saveT += real;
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
      case 'shot': sfx('shoot'); break;
      case 'packDrop': this.onPackDrop(e.fp); break;
      case 'packHit': this.onPackHit(e.fp); break;
      case 'packOpen': this.onPackOpen(e); break;
      case 'slam': this.onSlam(e.x, e.y, e.r, e.warn); break;
      case 'build': { sfx('pop'); const b = BUILDINGS[e.id]; this.ring(b.x, b.y - 6, 18, 0xffd24a, 300); break; }
      case 'end': this.onEnd(e.won); break;
    }
  }

  private onHit(e: Extract<GameEvent, { t: 'hit' }>): void {
    const v = this.eviews.get(e.uid); if (v) v.flash = 0.07;
    if (e.dmg > 0) sfx('hit');
    if (e.boss) this.cameras.main.shake(50, 0.0025);
    if ((e.crit || e.boss || Math.random() < 0.22 || e.dmg === 0) && this.hitBudget > 0) {
      this.hitBudget--; this.floatText(e.x + (Math.random() - 0.5) * 8, e.y - 12, e.dmg === 0 ? 'BLOCK' : formatNumber(e.dmg) + (e.crit ? '!' : ''), e.crit ? '#ffe14a' : e.dmg === 0 ? '#8ac0ff' : '#ffffff', e.crit ? 1 : 0.85);
    }
  }

  private onEnemyDie(en: Enemy): void {
    sfx('pop');
    this.sparks(en.x, en.y - 4, en.boss ? 0xff6a4a : 0xffffff, en.boss ? 30 : 8);
    this.sparks(en.x, en.y - 4, 0x9a5af0, en.boss ? 20 : 5);
    if (en.boss) { this.cameras.main.shake(500, 0.01); this.cameras.main.flash(260, 255, 200, 120); }
  }
  private onUnitDie(u: Unit): void { sfx('pop'); this.sparks(u.x, u.y - 4, 0xff6a7a, 10); if (!u.minion) this.floatText(u.x, u.y - 10, 'X', '#ff6a7a'); }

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
    if (id === 'thunder') { this.cameras.main.flash(120, 255, 240, 140); this.announce('BLITZSTURM!', 10); }
  }

  // ---------- Packs auf dem Feld ----------
  private onPackDrop(fp: FieldPack): void {
    sfx('pop');
    let v = this.fpviews.get(fp.uid);
    if (!v) { const img = this.add.image(fp.x, fp.y - 200, 'pack_' + fp.pack).setScale(0.6).setDepth(fp.y + 5000); v = { img, pack: fp.pack }; this.fpviews.set(fp.uid, v); this.tweens.add({ targets: img, y: fp.y - 10, duration: 420, ease: 'Bounce.out' }); }
    else { v.img.setTexture('pack_' + fp.pack); v.pack = fp.pack; this.tweens.add({ targets: v.img, scale: { from: 1, to: 0.6 }, duration: 300, ease: 'Back.out' }); this.sparks(fp.x, fp.y - 10, 0xffb830, 16); this.ring(fp.x, fp.y - 10, 20, 0xffb830, 300); }
    if (fp.giant) v.img.setTint(0xffa0a0);
  }
  private onPackHit(fp: FieldPack): void {
    sfx('wobble'); const v = this.fpviews.get(fp.uid); if (!v) return;
    this.tweens.add({ targets: v.img, angle: { from: -14, to: 0 }, scale: { from: 0.78, to: 0.6 }, duration: 160, ease: 'Back.out' });
    this.sparks(fp.x, fp.y - 12, 0xffffff, 3);
  }

  /** Pack geoeffnet: kurzes Karten-Popup (pausiert nichts), Seltenheits-Leuchten, Held tritt heraus. */
  private onPackOpen(e: Extract<GameEvent, { t: 'packOpen' }>): void {
    const fp = e.fp; this.sparks(fp.x, fp.y - 10, 0xffffff, 18); sfx('tear');
    const col = Phaser.Display.Color.HexStringToColor(RARITY_COLOR[e.rarity as keyof typeof RARITY_COLOR]).color;
    const cx = fp.x, cy = fp.y - 44, key = isHero(e.card) ? e.card : 'spell_' + e.card;
    const c = this.add.container(cx, cy).setDepth(9400).setScale(0.2);
    c.add(this.add.rectangle(0, 0, 76, 70, 0x120e20).setStrokeStyle(2, col));
    c.add(this.add.rectangle(0, -10, 68, 34, 0x05030a));
    const art = this.add.image(0, -10, key).setScale(e.giant ? 3 : 2); c.add(art);
    if (e.foil) { const f = this.add.tileSprite(0, -10, 68, 34, 'rainbow').setAlpha(0.35).setBlendMode(Phaser.BlendModes.ADD); c.add(f); this.tweens.add({ targets: f, tilePositionX: 64, duration: 900, repeat: -1 }); }
    const name = isHero(e.card) ? HEROES[e.card].name : SPELLS[e.card as SpellId].name;
    c.add(pixelText(this, 0, 12, name.slice(0, 9), { size: 8, origin: [0.5, 0] }));
    c.add(pixelText(this, 0, 24, RARITY_NAME[e.rarity as keyof typeof RARITY_NAME].slice(0, 9), { size: 8, color: RARITY_COLOR[e.rarity as keyof typeof RARITY_COLOR], origin: [0.5, 0], stroke: false }));
    if (e.isNew) c.add(pixelText(this, 0, -44, 'NEU!', { size: 8, color: '#6ee08a', origin: [0.5, 1] }));
    if (e.foil) c.add(pixelText(this, 0, 36, 'FOIL', { size: 8, color: '#ffffff', origin: [0.5, 0] }));
    this.tweens.add({ targets: c, scale: 1, duration: 220, ease: 'Back.out' });
    this.tweens.add({ targets: c, y: cy - 20, alpha: 0, delay: e.rarity === 'common' ? 700 : 1300, duration: 500, onComplete: () => c.destroy() });
    const ring = (r: number, d: number, t = col) => this.ring(fp.x, fp.y - 10, r, t, d);
    switch (e.rarity) {
      case 'rare': sfx('rare'); ring(40, 400); this.sparks(fp.x, fp.y - 10, col, 12); break;
      case 'epic': sfx('epic'); ring(60, 500); this.time.delayedCall(120, () => ring(80, 600)); this.sparks(fp.x, fp.y - 10, col, 24); this.cameras.main.shake(180, 0.004); break;
      case 'legendary': sfx('legend'); this.cameras.main.flash(220, 255, 220, 120); this.cameras.main.shake(300, 0.007); ring(80, 600); this.time.delayedCall(120, () => ring(120, 700)); this.sparks(fp.x, fp.y - 10, col, 40); this.sparks(fp.x, fp.y - 10, 0xffffff, 16); break;
    }
    if (e.foil) this.sparks(fp.x, fp.y - 10, 0xff4aff, 20);
  }

  private onSlam(x: number, y: number, r: number, warn: boolean): void {
    if (warn) {
      sfx('boom' as never);
      const g = this.add.circle(x, y, r, 0xff3a3a, 0.18).setStrokeStyle(2, 0xff6a6a).setDepth(7000);
      this.tweens.add({ targets: g, alpha: { from: 0.1, to: 0.5 }, yoyo: true, repeat: 3, duration: BALANCE.bossSlamWarn * 125, onComplete: () => g.destroy() });
      this.announce('ACHTUNG: STAMPFER!', 8);
    } else { sfx('boss'); this.ring(x, y, r + 10, 0xff6a4a, 360); this.sparks(x, y, 0xff6a4a, 30); this.cameras.main.shake(260, 0.009); }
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
    g.lineStyle(3, 0xb8e8ff, 1); g.beginPath(); g.moveTo(pts[0].x, pts[0].y);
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
    if (this.eviews.has(e.uid)) return;
    const shadow = this.add.image(e.x, e.y, 'shadow').setAlpha(0.55).setScale(e.boss ? 2 : 1);
    const img = this.add.image(e.x, e.y, e.def.id).setOrigin(0.5, 1);
    img.setScale(0); this.tweens.add({ targets: img, scale: e.def.scale ?? 1, duration: 220, ease: 'Back.out' });
    this.eviews.set(e.uid, { img, shadow, phase: Math.random() * 6, flash: 0, e });
    const r = this.add.image(e.x, e.y - 4, 'portal').setDepth(e.y - 1).setScale(0.2).setAlpha(0.9);
    this.tweens.add({ targets: r, scale: e.boss ? 1.4 : 0.7, alpha: 0, angle: 180, duration: 520, ease: 'Cubic.out', onComplete: () => r.destroy() });
  }
  private addUView(u: Unit): void {
    if (this.uviews.has(u.uid)) return;
    const key = u.minion && u.id !== 'squire' ? 'skeleton' : u.id, sc = u.giant ? 1.45 : 1;
    const shadow = this.add.image(u.x, u.y, 'shadow').setAlpha(0.5).setScale(sc);
    const img = this.add.image(u.x, u.y, key).setOrigin(0.5, 1);
    img.setScale(0); this.tweens.add({ targets: img, scale: sc, duration: 260, ease: 'Back.out' });
    const spark = u.foil ? this.add.image(u.x, u.y - 20, 'spark').setDepth(7600) : undefined;
    this.uviews.set(u.uid, { img, shadow, spark, phase: Math.random() * 6, u, lx: u.x, ly: u.y });
    if (!u.minion) this.ring(u.x, u.y, 22, 0xffd24a, 300);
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
      const sq = u.atkAnim > 0 ? 1 + u.atkAnim * 0.18 : 1, g = u.giant ? 1.45 : 1;
      v.img.setPosition(Math.round(u.x), Math.round(u.y - Math.max(0, bob))).setFlipX(u.facing < 0).setDepth(u.y).setScale(sq * g, (2 - sq) * g);
      v.shadow.setPosition(Math.round(u.x), Math.round(u.y)).setDepth(u.y - 1);
      if (v.spark) { v.spark.setPosition(Math.round(u.x), Math.round(u.y - 22 * g + Math.sin(t * 3 + v.phase) * 2)); const c = Phaser.Display.Color.HSVToRGB((t * 0.6 + v.phase) % 1, 0.6, 1) as Phaser.Types.Display.ColorObject; v.spark.setTint(Phaser.Display.Color.GetColor(c.r, c.g, c.b)); v.spark.setAlpha(0.5 + 0.5 * Math.sin(t * 8 + v.phase)); }
      if (u.buff > 1) v.img.setTint(0xffe9a0); else v.img.clearTint();
    }
    for (const [uid, v] of this.uviews) if (!aliveU.has(uid)) { v.img.destroy(); v.shadow.destroy(); v.spark?.destroy(); this.uviews.delete(uid); }

    const aliveP = new Set<number>();
    for (const p of this.run.projs) {
      aliveP.add(p.uid);
      let img = this.pviews.get(p.uid);
      if (!img) { img = this.add.image(p.x, p.y, this.projTex(p)).setDepth(7000); if (p.kind !== 'arrow' && p.kind !== 'ball') img.setTint(p.color).setBlendMode(Phaser.BlendModes.ADD); this.pviews.set(p.uid, img); }
      img.setPosition(Math.round(p.x), Math.round(p.y)); if (p.kind === 'arrow') img.setRotation(Math.atan2(p.ty - p.y, p.tx - p.x));
    }
    for (const [uid, img] of this.pviews) if (!aliveP.has(uid)) { img.destroy(); this.pviews.delete(uid); }

    // Packs auf dem Feld
    const aliveF = new Set<number>();
    for (const fp of this.run.fieldPacks) {
      aliveF.add(fp.uid);
      if (!this.fpviews.has(fp.uid)) this.onPackDrop(fp);
      const v = this.fpviews.get(fp.uid)!; if (v.pack !== fp.pack) { v.img.setTexture('pack_' + fp.pack); v.pack = fp.pack; }
      v.img.x = fp.x; if (v.img.y >= fp.y - 12) v.img.y = fp.y - 10 + Math.sin(t * 3 + fp.uid) * 1.2;
      v.img.setDepth(fp.y + 5000);
    }
    for (const [uid, v] of this.fpviews) if (!aliveF.has(uid)) { v.img.destroy(); this.fpviews.delete(uid); }

    this.shieldGfx.clear();
    if (this.run.tower.shieldT > 0) { this.shieldGfx.lineStyle(2, 0x8ac0ff, 0.5 + 0.3 * Math.sin(t * 10)); this.shieldGfx.strokeCircle(TOWER.x, TOWER.y, 34); this.shieldGfx.fillStyle(0x8ac0ff, 0.12); this.shieldGfx.fillCircle(TOWER.x, TOWER.y, 34); }
    if (this.run.tower.aegis > 0) { this.shieldGfx.lineStyle(2, 0xbfe0ff, 0.35 + 0.25 * Math.sin(t * 4)); this.shieldGfx.strokeCircle(TOWER.x, TOWER.y, 38); }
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
    for (const u of this.run.units) if (u.hp < u.maxHp) bar(u.x, u.y - (u.giant ? 28 : 19), u.giant ? 20 : 14, Math.max(0, u.hp / u.maxHp), 0x4da3ff);
    // Pack-Klicks (Punkte) und Gebaeude-Timer
    for (const fp of this.run.fieldPacks) { const n = fp.max, w = Math.min(14, n * 3); for (let i = 0; i < n; i++) g.fillStyle(i < fp.hits ? 0xffd24a : 0x3a3050, 1).fillRect(Math.round(fp.x - w / 2 + (i * w) / n), Math.round(fp.y + 3), 2, 2); }
    if (this.phase === 'battle') for (const id of BUILDING_IDS) {
      if (buildingLevel(this.run, id) <= 0) continue; const b = BUILDINGS[id], every = buildingInterval(this.run, id), left = this.run.buildingT[id] ?? every;
      bar(b.x, b.y + 5, 22, 1 - left / every, 0xffd24a);
    }
  }

  private drawCursor(dt: number): void {
    const g = this.cursorGfx; g.clear();
    const p = this.input.activePointer;
    if (this.paused || !this.inField(p) || this.run.ended || this.phase !== 'battle') return;
    if (this.armed) {
      const d = SPELLS[this.armed]; g.lineStyle(2, 0xffd24a, 1).strokeCircle(p.x, p.y, d.radius); g.fillStyle(0xffd24a, 0.14).fillCircle(p.x, p.y, d.radius);
      return;
    }
    if (this.packAt(p.x, p.y)) { g.lineStyle(2, 0xffd24a, 1).strokeCircle(p.x, p.y, 10); return; }
    this.cursorPulse = Math.max(0, this.cursorPulse - dt * 6);
    const r = BALANCE.cursorRadius * this.run.mods.cursorRadius, ready = this.run.cursorCd <= 0;
    g.lineStyle(1, ready ? 0xffffff : 0x8f84b3, 0.8).strokeCircle(p.x, p.y, r + this.cursorPulse * 4);
    if (!ready) { const f = 1 - this.run.cursorCd / (BALANCE.cursorCd * this.run.mods.cursorSpeed); g.lineStyle(2, 0xffd24a, 0.9).beginPath().arc(p.x, p.y, r + 3, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0, Math.min(1, f))).strokePath(); }
  }

  // ---------- Schlachtende ----------
  private onEnd(won: boolean): void {
    this.phase = 'ended'; saveMeta(this.meta);
    sfx(won ? 'win' : 'lose');
    if (!won) this.cameras.main.shake(400, 0.008);
    this.time.delayedCall(won ? 700 : 900, () => this.showEnd(won));
  }

  private showEnd(won: boolean): void {
    this.overlay?.destroy();
    const r = this.run, c = this.add.container(0, 0).setDepth(9800);
    c.add(this.add.rectangle(0, 0, FIELD.w, FIELD.h, 0x05030a, 0.84).setOrigin(0));
    const cx = FIELD.w / 2;
    c.add(pixelText(this, cx, 54, won ? 'KAPITEL GESCHAFFT!' : 'TURM GEFALLEN', { size: 16, color: won ? PAL.gold : '#ff6a7a', origin: [0.5, 0.5] }));
    const lines = [
      `Welle ${r.wave}   Zeit ${Math.floor(r.time / 60)}:${String(Math.floor(r.time % 60)).padStart(2, '0')}`,
      `Kills ${formatNumber(r.stats.kills)}   Packs geöffnet ${r.stats.packs}   Neu ${r.stats.discoveries}`,
      `MASTERY +${formatNumber(r.masteryGain)}`,
      'Helden, Packs und übrige Coins sind weg.'
    ];
    lines.forEach((l, i) => c.add(pixelText(this, cx, 94 + i * 16, l, { size: 8, color: i === 2 ? '#b86bff' : i === 3 ? PAL.dim : PAL.text, origin: [0.5, 0.5] })));
    let y = 168;
    if (won) { const ch = chapterDef(r.chapter); c.add(pixelText(this, cx, y, ch.unlocksPack ? `Neu: ${ch.unlocksPack.toUpperCase()}-Pack im Shop!` : 'Kapitel besiegt!', { size: 8, color: '#6ee08a', origin: [0.5, 0.5] })); y += 16; }
    for (const q of r.questsDone.slice(0, 4)) { c.add(pixelText(this, cx, y, `Quest: ${q}`, { size: 8, color: '#ffd24a', origin: [0.5, 0.5] })); y += 12; }
    const b = this.add.rectangle(cx, 262, 230, 26, 0x4a3300).setStrokeStyle(2, 0xffd24a).setInteractive({ useHandCursor: true });
    b.on('pointerover', () => b.setFillStyle(0x6a4a00)); b.on('pointerout', () => b.setFillStyle(0x4a3300)); b.on('pointerdown', () => this.enterPrep());
    c.add(b); c.add(pixelText(this, cx, 262, 'ZUR VORBEREITUNG [LEERTASTE]', { size: 8, color: PAL.gold, origin: [0.5, 0.5] }));
    this.overlay = c;
  }

  buySkillDebug(id: string): boolean { return buySkill(this.meta, id); }
  /** Fuer die UI: Karte -> Texturschluessel */
  cardKey(id: CardId): string { return isHero(id) ? id : 'spell_' + id; }
}
