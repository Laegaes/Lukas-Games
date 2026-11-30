import Phaser from 'phaser';
import { makeTexture } from './pixelart';

/** Platzhalter-Sprites, prozedural erzeugt. Später durch echte Pixel-Art ersetzbar (gleiche Keys). */
export function generateSprites(scene: Phaser.Scene): void {
  // 2x2 Partikel-Pixel
  makeTexture(scene, 'px', 2, 2, p => p.rect(0, 0, 2, 2, '#ffffff'), false);
  makeTexture(scene, 'shadow', 16, 6, p => p.ellipse(8, 3, 7, 2.2, '#000000'), false);

  makeTexture(scene, 'slime', 16, 16, p => {
    p.ellipse(8, 10, 6.5, 5, '#4f9c5e');
    p.ellipse(8, 9, 5.5, 4, '#6fd07f');
    p.rect(4, 6, 3, 1, '#b9f5c2'); p.rect(4, 7, 1, 1, '#b9f5c2');
    p.rect(5, 9, 2, 2, '#ffffff'); p.rect(9, 9, 2, 2, '#ffffff');
    p.px(6, 10, '#1a1230'); p.px(10, 10, '#1a1230');
  });

  makeTexture(scene, 'goblin', 16, 16, p => {
    p.rect(5, 11, 6, 3, '#7a4f2a'); p.rect(5, 14, 2, 1, '#3d2a16'); p.rect(9, 14, 2, 1, '#3d2a16');
    p.ellipse(8, 7, 4.5, 4, '#74b04f');
    p.rect(2, 5, 3, 2, '#74b04f'); p.rect(11, 5, 3, 2, '#74b04f'); p.px(1, 4, '#74b04f'); p.px(14, 4, '#74b04f');
    p.rect(5, 6, 2, 2, '#ffe14a'); p.rect(9, 6, 2, 2, '#ffe14a'); p.px(6, 7, '#7a1020'); p.px(10, 7, '#7a1020');
    p.rect(6, 9, 4, 1, '#2a4a1e'); p.px(6, 10, '#ffffff'); p.px(9, 10, '#ffffff');
    p.rect(12, 10, 1, 4, '#cfd6e6'); p.rect(12, 14, 1, 1, '#7a4f2a');
  });

  makeTexture(scene, 'wolf', 20, 16, p => {
    p.ellipse(8, 9, 7, 4, '#7d8696'); p.ellipse(8, 8, 6, 3, '#9aa3b4');
    p.ellipse(15, 7, 3.2, 3, '#8a93a4');
    p.rect(14, 3, 2, 2, '#6b7383'); p.rect(17, 4, 2, 2, '#6b7383');
    p.rect(17, 7, 3, 2, '#6b7383'); p.px(19, 8, '#1a1230');
    p.rect(15, 6, 2, 1, '#ff4a5a');
    p.rect(2, 7, 2, 2, '#7d8696'); p.px(1, 6, '#7d8696'); p.px(0, 5, '#7d8696');
    p.rect(4, 12, 2, 3, '#5d6575'); p.rect(11, 12, 2, 3, '#5d6575'); p.rect(7, 12, 1, 2, '#6b7383');
  });

  makeTexture(scene, 'orc', 22, 22, p => {
    p.rect(6, 17, 3, 4, '#3d2a16'); p.rect(12, 17, 3, 4, '#3d2a16');
    p.rect(4, 8, 13, 10, '#6b8a45'); p.rect(4, 8, 13, 3, '#8aab5a');
    p.rect(4, 13, 13, 2, '#5a3d20');
    p.ellipse(10, 6, 4.5, 4, '#7ba04f');
    p.rect(7, 5, 2, 2, '#ffe14a'); p.rect(12, 5, 2, 2, '#ffe14a'); p.px(8, 6, '#1a1230'); p.px(13, 6, '#1a1230');
    p.rect(8, 8, 1, 2, '#ffffff'); p.rect(12, 8, 1, 2, '#ffffff');
    p.rect(17, 3, 2, 13, '#6a4524'); p.rect(16, 2, 4, 4, '#8a6a40');
  });

  // Turm in der Mitte (Burg)
  makeTexture(scene, 'tower', 56, 60, p => {
    const stone = '#6b6580', hi = '#857e9c', lo = '#4a4560', roof = '#7a2a3a', roofHi = '#a03a4e';
    // Seitentürme
    for (const x of [3, 39]) {
      p.rect(x, 20, 14, 36, stone); p.rect(x, 20, 4, 36, hi); p.rect(x + 11, 20, 3, 36, lo);
      for (let i = 0; i < 4; i++) p.rect(x + i * 4 - (i === 3 ? 1 : 0), 16, 3, 4, stone);
      for (let i = 0; i < 6; i++) p.rect(x + 1 + i, 12 - i, 12 - i * 2, 1, i % 2 ? roofHi : roof);
      p.rect(x + 6, 7, 2, 5, '#3d2a16');
      p.rect(x + 5, 30, 4, 7, '#ffd24a'); p.rect(x + 5, 30, 4, 1, '#a07818');
    }
    // Hauptgebäude
    p.rect(14, 26, 28, 30, stone); p.rect(14, 26, 6, 30, hi); p.rect(38, 26, 4, 30, lo);
    for (let i = 0; i < 6; i++) p.rect(14 + i * 5, 22, 4, 4, stone);
    p.rect(14, 38, 28, 1, lo); p.rect(14, 46, 28, 1, lo);
    p.rect(22, 42, 12, 14, '#2a1e18'); p.rect(23, 38, 10, 4, '#2a1e18'); p.rect(24, 36, 8, 2, '#2a1e18');
    p.rect(27, 44, 2, 12, '#4a3626');
    p.rect(18, 30, 3, 5, '#ffd24a'); p.rect(35, 30, 3, 5, '#ffd24a');
    p.rect(0, 56, 56, 4, '#1c1824');
  });
  makeTexture(scene, 'flag', 10, 8, p => { p.rect(0, 0, 9, 6, '#d8334a'); p.rect(0, 0, 9, 1, '#ff6a7a'); p.rect(6, 2, 3, 2, '#ffd24a'); }, true);

  // Portal (wird gedreht)
  makeTexture(scene, 'portal', 28, 28, p => {
    p.ellipse(14, 14, 13, 13, '#2a1054'); p.ellipse(14, 14, 10, 10, '#5a22a8'); p.ellipse(14, 14, 7, 7, '#9a5af0');
    p.ellipse(14, 14, 4, 4, '#e2c4ff'); p.rect(13, 13, 2, 2, '#ffffff');
    for (let i = 0; i < 8; i++) { const a = (i / 8) * Math.PI * 2; p.px(14 + Math.cos(a) * 11, 14 + Math.sin(a) * 11, '#e2c4ff'); }
  }, false);
}
