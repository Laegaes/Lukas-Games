import Phaser from 'phaser';
import { FIELD, PAL, PORTALS, TOWER } from '../data/config';
import type { EnemyId } from '../data/enemies';
import { createRun, type Enemy, type GameEvent, type RunState } from '../systems/state';
import { stepRun } from '../systems/run';
import { setWave } from '../systems/waves';
import { formatNumber } from '../util/format';
import { pixelText } from '../util/text';
import { DebugOverlay } from './DebugOverlay';

interface EnemyView { img: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; phase: number }

/** Spielfeld: zeichnet nur, die Regeln stehen in /systems. */
export class GameScene extends Phaser.Scene {
  run!: RunState;
  speed = 1;
  private views = new Map<number, EnemyView>();
  private tower!: Phaser.GameObjects.Image;
  private flag!: Phaser.GameObjects.Image;
  private overlay?: Phaser.GameObjects.Container;
  private debug!: DebugOverlay;

  constructor() { super('game'); }

  create(): void {
    this.cameras.main.setViewport(0, 0, FIELD.w, FIELD.h);
    this.add.image(0, 0, 'field_bg').setOrigin(0).setDepth(0);

    // Portale mit Glut-Partikeln
    PORTALS.forEach(p => {
      const portal = this.add.image(p.x, p.y, 'portal').setDepth(p.y - 20);
      this.tweens.add({ targets: portal, angle: 360, duration: 6000, repeat: -1 });
      this.tweens.add({ targets: portal, scale: { from: 0.92, to: 1.08 }, yoyo: true, duration: 900, repeat: -1, ease: 'Sine.inOut' });
      this.add.particles(p.x, p.y, 'px', {
        speed: { min: 6, max: 22 }, lifespan: 900, scale: { start: 1, end: 0 }, alpha: { start: 0.9, end: 0 },
        tint: [0x9a5af0, 0xe2c4ff, 0x5a22a8], frequency: 160, angle: { min: 200, max: 340 }, gravityY: -6
      }).setDepth(p.y - 19);
    });

    // Turm in der Mitte
    this.tower = this.add.image(TOWER.x, TOWER.y + 30, 'tower').setOrigin(0.5, 1).setDepth(TOWER.y + 30);
    this.flag = this.add.image(TOWER.x - 17, TOWER.y - 22, 'flag').setOrigin(0, 0.5).setDepth(TOWER.y + 31);
    this.tweens.add({ targets: this.flag, scaleX: { from: 1, to: 0.7 }, yoyo: true, duration: 380, repeat: -1 });

    this.debug = new DebugOverlay(this, {
      info: () => `${Math.round(this.game.loop.actualFps)}FPS Welle ${this.run.wave}\nMonster ${this.run.enemies.length} x${this.speed}\nHP ${formatNumber(this.run.tower.hp)}`,
      setSpeed: n => { this.speed = n; },
      addWave: d => setWave(this.run, this.run.wave + d),
      healTower: () => { this.run.tower.hp = this.run.tower.max; },
      killAll: () => { this.run.enemies.forEach(e => { e.dead = true; }); },
      restart: () => this.newRun()
    });
    this.input.keyboard!.on('keydown-SPACE', () => { if (this.run.ended) this.newRun(); });
    this.input.on('pointerdown', () => { if (this.run.ended) this.newRun(); });

    this.newRun();
    (window as unknown as { __game?: unknown }).__game = this;
  }

  newRun(): void {
    this.views.forEach(v => { v.img.destroy(); v.shadow.destroy(); });
    this.views.clear();
    this.overlay?.destroy(); this.overlay = undefined;
    this.run = createRun({ chapter: 1 });
    this.announce('WELLE 1');
  }

  update(_t: number, delta: number): void {
    const dt = Math.min(delta / 1000, 0.1) * this.speed;
    // große Schritte (Tempo x5) in kleinen Teilschritten rechnen, damit nichts durchtunnelt
    const steps = Math.max(1, Math.ceil(dt / 0.05));
    for (let i = 0; i < steps; i++) stepRun(this.run, dt / steps);

    const ev = this.run.events; this.run.events = [];
    for (const e of ev) this.handle(e);
    this.syncViews();

    this.registry.set('hp', this.run.tower.hp);
    this.registry.set('hpMax', this.run.tower.max);
    this.registry.set('wave', this.run.wave);
    this.debug.update();
  }

  private handle(e: GameEvent): void {
    switch (e.t) {
      case 'spawn': this.addView(e.enemy); break;
      case 'wave': this.announce(e.boss ? 'BOSS!' : `WELLE ${e.wave}`); break;
      case 'towerHit': this.onTowerHit(e.dmg); break;
      case 'towerDown': this.showEnd(); break;
    }
  }

  private addView(e: Enemy): void {
    const shadow = this.add.image(e.x, e.y, 'shadow').setOrigin(0.5, 0.5).setAlpha(0.55);
    const img = this.add.image(e.x, e.y, e.def.id as EnemyId).setOrigin(0.5, 1);
    if (e.boss) img.setScale(2);
    // kurzer Spawn-Pop am Portal
    img.setScale(0); this.tweens.add({ targets: img, scale: e.boss ? 2 : 1, duration: 220, ease: 'Back.out' });
    this.views.set(e.uid, { img, shadow, phase: Math.random() * 6 });
  }

  private syncViews(): void {
    const alive = new Set<number>();
    const t = this.time.now / 1000;
    for (const e of this.run.enemies) {
      alive.add(e.uid);
      const v = this.views.get(e.uid); if (!v) continue;
      const bob = Math.abs(Math.sin(t * (4 + e.def.speed / 12) + v.phase)) * (e.def.id === 'slime' ? 2.5 : 1.5);
      v.img.setPosition(Math.round(e.x), Math.round(e.y - bob)).setFlipX(e.facing < 0).setDepth(e.y);
      v.shadow.setPosition(Math.round(e.x), Math.round(e.y)).setDepth(e.y - 1);
    }
    for (const [uid, v] of this.views) if (!alive.has(uid)) {
      this.puff(v.img.x, v.img.y);
      v.img.destroy(); v.shadow.destroy(); this.views.delete(uid);
    }
  }

  private puff(x: number, y: number): void {
    this.add.particles(x, y - 4, 'px', {
      speed: { min: 20, max: 60 }, lifespan: 380, scale: { start: 1.2, end: 0 }, tint: [0xffffff, 0x9a5af0, 0xffd24a],
      emitting: false
    }).setDepth(5000).explode(8);
    this.time.delayedCall(500, () => { /* Emitter räumt sich über Szenenende auf */ });
  }

  private onTowerHit(dmg: number): void {
    this.tower.setTint(0xff6a6a);
    this.time.delayedCall(80, () => this.tower.clearTint());
    this.tweens.add({ targets: this.tower, x: TOWER.x + 1, yoyo: true, duration: 30, repeat: 1, onComplete: () => { this.tower.x = TOWER.x; } });
    const px = TOWER.x + (Math.random() - 0.5) * 30, py = TOWER.y - 20;
    const t = pixelText(this, px, py, '-' + formatNumber(dmg), { size: 8, color: '#ff6a7a', origin: [0.5, 1] }).setDepth(9000);
    this.tweens.add({ targets: t, y: py - 18, alpha: 0, duration: 650, onComplete: () => t.destroy() });
    this.cameras.main.shake(60, 0.0015);
  }

  private announce(msg: string): void {
    const t = pixelText(this, FIELD.w / 2, 64, msg, { size: 16, color: PAL.gold, origin: [0.5, 0.5] }).setDepth(9500).setAlpha(0);
    this.tweens.add({ targets: t, alpha: 1, y: 56, duration: 250, hold: 700, yoyo: true, onComplete: () => t.destroy() });
  }

  private showEnd(): void {
    const c = this.add.container(0, 0).setDepth(9800);
    c.add(this.add.rectangle(0, 0, FIELD.w, FIELD.h, 0x05030a, 0.78).setOrigin(0));
    c.add(pixelText(this, FIELD.w / 2, 120, 'TURM GEFALLEN', { size: 16, color: '#ff6a7a', origin: [0.5, 0.5] }));
    c.add(pixelText(this, FIELD.w / 2, 156, `Welle ${this.run.wave}`, { size: 8, origin: [0.5, 0.5] }));
    c.add(pixelText(this, FIELD.w / 2, 190, '(Mastery folgt in Meilenstein 4)', { size: 8, color: PAL.dim, origin: [0.5, 0.5] }));
    const hint = pixelText(this, FIELD.w / 2, 230, 'LEERTASTE / KLICK: neuer Run', { size: 8, color: PAL.gold, origin: [0.5, 0.5] });
    c.add(hint); this.tweens.add({ targets: hint, alpha: 0.3, yoyo: true, repeat: -1, duration: 600 });
    this.overlay = c;
  }
}
