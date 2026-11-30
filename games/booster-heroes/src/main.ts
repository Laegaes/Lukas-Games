import '@fontsource/press-start-2p';
import Phaser from 'phaser';
import { PAL, VIEW } from './data/config';
import { BootScene } from './scenes/BootScene';
import { GameScene } from './scenes/GameScene';
import { PackScene } from './scenes/PackScene';
import { UIScene } from './scenes/UIScene';

async function start(): Promise<void> {
  try { await document.fonts.load('8px "Press Start 2P"'); } catch { /* Fallback-Font reicht */ }
  const game = new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: VIEW.w,
    height: VIEW.h,
    backgroundColor: PAL.void,
    pixelArt: true,        // NEAREST-Filter, keine Unschärfe
    roundPixels: true,
    antialias: false,
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    scene: [BootScene, GameScene, UIScene, PackScene]
  });
  (window as unknown as { game: Phaser.Game }).game = game;
}
void start();
