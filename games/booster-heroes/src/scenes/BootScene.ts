import Phaser from 'phaser';
import { generateBackground } from '../gfx/background';
import { generateSprites } from '../gfx/sprites';

/** Erzeugt alle Platzhalter-Texturen und startet danach Spielfeld + UI. */
export class BootScene extends Phaser.Scene {
  constructor() { super('boot'); }

  create(): void {
    generateSprites(this);
    generateBackground(this);
    this.scene.start('game');
    this.scene.launch('ui');
  }
}
