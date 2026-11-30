import Phaser from 'phaser';
import { makeTexture, type Painter } from './pixelart';
import { PACKS, PACK_IDS } from '../data/cards';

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

  generateHeroes(scene);
  generateMore(scene);
  generateIcons(scene);
}

interface HumanOpts {
  body: string; trim?: string; skin?: string; hair?: string;
  hat?: 'helm' | 'hood' | 'wiz' | 'crown' | 'band' | 'horns' | 'halo' | 'none'; hatc?: string; plume?: string;
  weapon?: 'sword' | 'bow' | 'staff' | 'axe' | 'shield' | 'rifle' | 'banner' | 'fist' | 'scythe' | 'bolt'; wc?: string;
}
function human(p: Painter, o: HumanOpts): void {
  const skin = o.skin ?? '#f2c9a0';
  p.rect(6, 13, 2, 3, '#2a2236'); p.rect(9, 13, 2, 3, '#2a2236');
  p.rect(5, 8, 6, 5, o.body); if (o.trim) p.rect(5, 11, 6, 1, o.trim);
  p.px(4, 9, skin); p.px(11, 9, skin);
  p.ellipse(8, 5.5, 3, 3, skin); p.px(7, 5, '#1a1230'); p.px(9, 5, '#1a1230');
  if (o.hair) p.rect(5, 3, 6, 1, o.hair);
  const hc = o.hatc ?? '#888';
  switch (o.hat) {
    case 'helm': p.rect(5, 2, 6, 3, hc); p.rect(5, 5, 1, 2, hc); p.rect(10, 5, 1, 2, hc); if (o.plume) { p.rect(7, 0, 2, 2, o.plume); } break;
    case 'hood': p.rect(5, 2, 6, 2, hc); p.rect(4, 4, 1, 4, hc); p.rect(11, 4, 1, 4, hc); p.rect(5, 1, 5, 1, hc); break;
    case 'wiz': p.rect(7, 0, 2, 1, hc); p.rect(6, 1, 4, 1, hc); p.rect(5, 2, 6, 1, hc); p.rect(3, 3, 10, 1, hc); break;
    case 'crown': p.rect(5, 2, 6, 1, '#ffd24a'); p.px(5, 1, '#ffd24a'); p.px(8, 1, '#ffd24a'); p.px(10, 1, '#ffd24a'); break;
    case 'band': p.rect(5, 3, 6, 1, hc); p.px(11, 4, hc); break;
    case 'horns': p.rect(5, 2, 6, 2, hc); p.px(4, 1, '#efe6cc'); p.px(3, 0, '#efe6cc'); p.px(11, 1, '#efe6cc'); p.px(12, 0, '#efe6cc'); break;
    case 'halo': p.rect(6, 0, 4, 1, '#ffe27a'); p.px(5, 1, '#ffe27a'); p.px(10, 1, '#ffe27a'); break;
  }
  const wc = o.wc ?? '#d8dde8';
  switch (o.weapon) {
    case 'sword': p.rect(12, 3, 1, 7, '#d8dde8'); p.rect(11, 10, 3, 1, '#a07818'); break;
    case 'bow': p.px(13, 3, '#8a5a2a'); p.rect(12, 4, 1, 4, '#8a5a2a'); p.px(13, 8, '#8a5a2a'); p.rect(13, 4, 1, 4, '#dddddd'); break;
    case 'staff': p.rect(13, 3, 1, 10, '#7a5230'); p.ellipse(13.5, 2.5, 1.6, 1.6, wc); break;
    case 'axe': p.rect(13, 3, 1, 9, '#6a4524'); p.rect(11, 3, 3, 3, '#c0c8d8'); break;
    case 'shield': p.ellipse(3, 10, 2.5, 3, wc); p.rect(12, 3, 1, 7, '#d8dde8'); p.rect(11, 10, 3, 1, '#a07818'); break;
    case 'rifle': p.rect(10, 8, 6, 1, '#333344'); p.rect(12, 7, 1, 1, '#66aaff'); break;
    case 'banner': p.rect(13, 1, 1, 12, '#6a4524'); p.rect(14, 1, 2, 5, '#d8334a'); break;
    case 'fist': p.px(12, 9, '#ffd24a'); p.px(13, 8, '#ffd24a'); p.px(13, 10, '#ffd24a'); break;
    case 'scythe': p.rect(13, 1, 1, 12, '#6a4524'); p.rect(10, 1, 4, 1, '#c0c8d8'); p.px(10, 2, '#c0c8d8'); p.px(14, 0, wc); break;
    case 'bolt': p.px(13, 3, '#ffe66a'); p.px(12, 4, '#ffe66a'); p.px(13, 5, '#ffe66a'); p.px(12, 6, '#ffe66a'); p.px(13, 7, '#ffe66a'); break;
  }
}

function generateHeroes(scene: Phaser.Scene): void {
  const H: Record<string, HumanOpts> = {
    squire: { body: '#b07a45', trim: '#7a4f2a', hat: 'helm', hatc: '#9aa3b2', weapon: 'sword' },
    archer: { body: '#3e8a4a', trim: '#2d6a37', hat: 'hood', hatc: '#2d6a37', weapon: 'bow' },
    knight: { body: '#8f98aa', trim: '#5a6070', hat: 'helm', hatc: '#b0b8c8', plume: '#d8334a', weapon: 'shield', wc: '#3a5aa8' },
    barbarian: { body: '#a0693a', trim: '#6a4020', hat: 'horns', hatc: '#6a4524', hair: '#c0452a', weapon: 'axe' },
    ranger: { body: '#4a6a3a', trim: '#2a4a2c', hat: 'hood', hatc: '#2a4a2c', weapon: 'rifle' },
    frostmage: { body: '#5fc8e8', trim: '#3a7aa8', hat: 'wiz', hatc: '#3a7aa8', weapon: 'staff', wc: '#cdf4ff' },
    pyromancer: { body: '#c0392b', trim: '#7a1a12', hat: 'wiz', hatc: '#7a1a12', weapon: 'staff', wc: '#ff9a2a' },
    monk: { body: '#e07a2a', trim: '#a04a10', hat: 'band', hatc: '#ffffff', weapon: 'fist' },
    priest: { body: '#f4f4fb', trim: '#ffd24a', hat: 'halo', weapon: 'staff', wc: '#ffe27a' },
    necromancer: { body: '#3a2a52', trim: '#241838', hat: 'hood', hatc: '#241838', weapon: 'scythe', wc: '#8bff8b', skin: '#cfd6c0' },
    stormlord: { body: '#6a3fb5', trim: '#4a2a85', hat: 'crown', weapon: 'bolt' },
    banner: { body: '#d8a02a', trim: '#a07818', hat: 'helm', hatc: '#ffd24a', plume: '#d8334a', weapon: 'banner' }
  };
  for (const [id, o] of Object.entries(H)) makeTexture(scene, id, 16, 16, p => human(p, o));
  makeTexture(scene, 'skeleton', 16, 16, p => {
    p.rect(6, 13, 1, 3, '#e8e8e8'); p.rect(9, 13, 1, 3, '#e8e8e8'); p.rect(7, 8, 2, 5, '#e8e8e8'); p.rect(5, 9, 6, 1, '#e8e8e8'); p.rect(5, 11, 6, 1, '#e8e8e8');
    p.ellipse(8, 5, 3, 3, '#f4f4f4'); p.px(7, 5, '#1a1230'); p.px(9, 5, '#1a1230'); p.rect(7, 7, 2, 1, '#1a1230');
    p.rect(12, 4, 1, 7, '#b8c0d0');
  });
}

function generateMore(scene: Phaser.Scene): void {
  // Zauber-Symbole
  makeTexture(scene, 'spell_fireball', 16, 16, p => { p.ellipse(8, 9, 5, 5, '#c02000'); p.ellipse(8, 9, 4, 4, '#ff7a1a'); p.ellipse(8, 9, 2.2, 2.2, '#fff2a0'); p.px(5, 3, '#ff7a1a'); p.px(6, 4, '#ff7a1a'); p.px(10, 2, '#ff7a1a'); });
  makeTexture(scene, 'spell_thunder', 16, 16, p => { p.ellipse(8, 5, 6, 3.5, '#6a6a8a'); p.ellipse(8, 4, 5, 2.5, '#8a8aaa'); [[8, 8], [7, 9], [8, 10], [7, 11], [6, 12], [7, 13]].forEach(([x, y]) => { p.px(x, y, '#ffe66a'); p.px(x + 1, y, '#ffe66a'); }); });
  makeTexture(scene, 'spell_frost', 16, 16, p => { for (let i = -6; i <= 6; i++) { p.px(8 + i, 8, '#bff3ff'); p.px(8, 8 + i, '#bff3ff'); p.px(8 + i * 0.7, 8 + i * 0.7, '#8fe0ff'); p.px(8 + i * 0.7, 8 - i * 0.7, '#8fe0ff'); } p.ellipse(8, 8, 1.5, 1.5, '#ffffff'); });
  makeTexture(scene, 'spell_heal', 16, 16, p => { p.rect(6, 2, 4, 12, '#6ee08a'); p.rect(2, 6, 12, 4, '#6ee08a'); p.rect(7, 3, 2, 10, '#c8ffd6'); p.rect(3, 7, 10, 2, '#c8ffd6'); });
  makeTexture(scene, 'spell_shield', 16, 16, p => { p.rect(3, 2, 10, 7, '#5a8ae0'); p.ellipse(8, 9, 5, 5, '#5a8ae0'); p.rect(7, 3, 2, 10, '#bcd4ff'); p.rect(4, 6, 8, 2, '#bcd4ff'); });
  makeTexture(scene, 'spell_stun', 16, 16, p => { p.ellipse(8, 8, 6, 6, '#8a5ae0'); p.ellipse(8, 8, 4, 4, '#2a1054'); for (let i = 0; i < 5; i++) { const a = (i / 5) * 6.28; p.px(8 + Math.cos(a) * 5.5, 8 + Math.sin(a) * 5.5, '#ffe66a'); } p.rect(7, 7, 2, 2, '#ffe66a'); });

  // Monster
  makeTexture(scene, 'armored', 20, 18, p => { p.rect(5, 6, 11, 10, '#7a8294'); p.rect(5, 6, 11, 2, '#aab2c4'); p.rect(5, 12, 11, 2, '#5a6274'); p.ellipse(10, 6, 5, 4, '#9aa3b4'); p.rect(6, 5, 8, 2, '#3a4254'); p.rect(7, 5, 2, 1, '#ff4a5a'); p.rect(11, 5, 2, 1, '#ff4a5a'); p.rect(3, 13, 3, 4, '#5a6274'); p.rect(15, 13, 3, 4, '#5a6274'); });
  makeTexture(scene, 'ghost', 16, 18, p => { p.ellipse(8, 7, 5, 6, '#dfe8ff'); p.rect(3, 8, 10, 7, '#dfe8ff'); for (let i = 0; i < 5; i++) p.rect(3 + i * 2, 15 + (i % 2), 2, 2, '#dfe8ff'); p.rect(5, 6, 2, 3, '#2a2a5a'); p.rect(9, 6, 2, 3, '#2a2a5a'); p.rect(7, 10, 2, 2, '#2a2a5a'); });
  makeTexture(scene, 'splitter', 18, 16, p => { p.ellipse(9, 10, 7.5, 5.5, '#8a4ad0'); p.ellipse(9, 9, 6.5, 4.5, '#b07af0'); p.rect(9, 5, 1, 6, '#3a1a6a'); p.rect(7, 8, 2, 2, '#fff'); p.rect(11, 8, 2, 2, '#fff'); p.px(8, 9, '#1a1230'); p.px(12, 9, '#1a1230'); });
  makeTexture(scene, 'splitling', 10, 10, p => { p.ellipse(5, 6, 4, 3, '#a070e0'); p.px(4, 5, '#fff'); p.px(7, 5, '#fff'); });
  const boss = (key: string, body: string, hi: string, eye: string, extra?: (p: Painter) => void) => makeTexture(scene, key, 32, 32, p => {
    p.ellipse(16, 20, 12, 9, body); p.ellipse(16, 18, 10, 7, hi); p.rect(9, 12, 14, 5, body);
    p.rect(10, 15, 4, 4, eye); p.rect(18, 15, 4, 4, eye); p.rect(11, 16, 2, 2, '#1a1230'); p.rect(19, 16, 2, 2, '#1a1230');
    p.rect(11, 23, 10, 2, '#1a1230'); extra?.(p);
  });
  boss('boss_slime', '#3f9a56', '#6fd07f', '#ffffff', p => { p.rect(9, 8, 14, 3, '#ffd24a'); [9, 13, 17, 21].forEach(x => p.rect(x, 5, 2, 3, '#ffd24a')); });
  boss('boss_orc', '#5a7a3a', '#7ba04f', '#ffe14a', p => { p.rect(8, 8, 3, 6, '#efe6cc'); p.rect(21, 8, 3, 6, '#efe6cc'); p.rect(12, 24, 2, 3, '#fff'); p.rect(18, 24, 2, 3, '#fff'); });
  boss('boss_skel', '#c8c8d8', '#f0f0f8', '#ff4a5a', p => { p.rect(9, 8, 14, 3, '#ffd24a'); p.rect(9, 5, 2, 3, '#ffd24a'); p.rect(15, 4, 2, 4, '#ffd24a'); p.rect(21, 5, 2, 3, '#ffd24a'); });
  boss('boss_golem', '#4a78a8', '#8ac0f0', '#e8ffff', p => { p.rect(4, 14, 5, 10, '#6aa0d0'); p.rect(23, 14, 5, 10, '#6aa0d0'); p.rect(11, 6, 3, 6, '#cdf4ff'); p.rect(18, 6, 3, 6, '#cdf4ff'); });
  boss('boss_void', '#2a1450', '#5a2aa0', '#ff5aff', p => { p.rect(6, 6, 2, 8, '#9a5af0'); p.rect(24, 6, 2, 8, '#9a5af0'); p.rect(14, 4, 4, 5, '#9a5af0'); p.ellipse(16, 22, 6, 2, '#ff5aff'); });

  // Projektile
  makeTexture(scene, 'arrow', 9, 3, p => { p.rect(0, 1, 7, 1, '#e8dcc0'); p.rect(7, 0, 1, 3, '#cccccc'); p.px(8, 1, '#cccccc'); p.px(0, 0, '#c04040'); p.px(0, 2, '#c04040'); }, false);
  makeTexture(scene, 'orb', 7, 7, p => { p.ellipse(3.5, 3.5, 3, 3, '#ffffff'); }, false);
  makeTexture(scene, 'ball', 7, 7, p => { p.ellipse(3.5, 3.5, 3, 3, '#222233'); p.px(2, 2, '#777788'); }, false);

  // Packs (Verpackung je Pack)
  for (const id of PACK_IDS) {
    const c = '#' + PACKS[id].color.toString(16).padStart(6, '0');
    makeTexture(scene, 'pack_' + id, 28, 38, p => {
      p.rect(2, 2, 24, 34, c); p.rect(2, 2, 24, 3, '#ffffff'); p.rect(2, 33, 24, 3, '#00000055'); p.rect(2, 2, 3, 34, '#ffffff44');
      for (let i = 0; i < 6; i++) { p.px(3 + i * 4, 5, '#00000055'); p.px(5 + i * 4, 32, '#00000055'); }
      p.rect(9, 12, 10, 10, '#1a1230'); p.rect(10, 13, 8, 8, '#ffffff'); p.px(13, 16, c); p.px(14, 16, c); p.px(13, 17, c); p.px(14, 17, c);
      p.rect(8, 26, 12, 2, '#1a123088');
    });
    makeTexture(scene, 'packtop_' + id, 28, 8, p => { p.rect(2, 0, 24, 6, c); p.rect(2, 0, 24, 2, '#ffffff'); for (let i = 0; i < 6; i++) p.px(3 + i * 4, 5, '#00000055'); });
  }
  // Foil-Regenbogen (kachelbar)
  makeTexture(scene, 'rainbow', 64, 64, p => {
    const cols = ['#ff4a6a', '#ffb84a', '#fff04a', '#4aff8a', '#4ab8ff', '#8a4aff', '#ff4aff'];
    for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) p.px(x, y, cols[Math.floor(((x + y) / 6)) % cols.length]);
  }, false);
  makeTexture(scene, 'spark', 5, 5, p => { p.rect(2, 0, 1, 5, '#ffffff'); p.rect(0, 2, 5, 1, '#ffffff'); }, false);
}

/** Icons fuer Skill-Baum, Gebaeude und Shop-Kisten (16x16 bzw. 24x24, prozedural). */
function generateIcons(scene: Phaser.Scene): void {
  const ic = (key: string, draw: (p: Painter) => void) => makeTexture(scene, key, 16, 16, draw);
  ic('ic_heart', p => { p.ellipse(5, 6, 3.2, 3, '#e0364a'); p.ellipse(10, 6, 3.2, 3, '#e0364a'); for (let i = 0; i < 6; i++) p.rect(3 + i, 8 + i, 10 - i * 2, 1, '#e0364a'); p.px(4, 4, '#ff9aa6'); });
  ic('ic_sword', p => { for (let i = 0; i < 10; i++) { p.px(3 + i, 12 - i, '#d8dde8'); p.px(4 + i, 12 - i, '#9aa3b4'); } p.rect(2, 11, 5, 1, '#a07818'); p.rect(3, 12, 1, 3, '#7a4f2a'); });
  ic('ic_clock', p => { p.ellipse(8, 8, 6, 6, '#4da3ff'); p.ellipse(8, 8, 4.5, 4.5, '#0b0812'); p.rect(8, 4, 1, 5, '#ffffff'); p.rect(8, 8, 4, 1, '#ffffff'); });
  ic('ic_range', p => { p.ellipse(8, 8, 6, 6, '#6ee08a'); p.ellipse(8, 8, 4, 4, '#0b0812'); p.ellipse(8, 8, 2, 2, '#6ee08a'); p.px(8, 8, '#ffffff'); });
  ic('ic_shield', p => { p.rect(3, 2, 10, 7, '#5a8ae0'); p.ellipse(8, 9, 5, 5, '#5a8ae0'); p.rect(7, 3, 2, 10, '#bcd4ff'); p.rect(4, 6, 8, 2, '#bcd4ff'); });
  ic('ic_coin', p => { p.ellipse(8, 8, 6.5, 6.5, '#c58a00'); p.ellipse(8, 8, 5, 5, '#ffd24a'); p.rect(7, 5, 2, 6, '#c58a00'); p.rect(6, 6, 4, 1, '#c58a00'); });
  ic('ic_gem', p => { p.rect(5, 3, 6, 2, '#ffb84a'); p.rect(3, 5, 10, 3, '#ff9a2a'); for (let i = 0; i < 4; i++) p.rect(3 + i, 8 + i, 10 - i * 2, 1, '#e07a10'); p.rect(5, 4, 2, 1, '#fff2c0'); });
  ic('ic_mastery', p => { p.rect(7, 2, 2, 2, '#8ac0ff'); p.rect(5, 4, 6, 2, '#4da3ff'); p.rect(3, 6, 10, 2, '#4da3ff'); p.rect(5, 8, 6, 2, '#2a78d0'); p.rect(7, 10, 2, 2, '#2a78d0'); p.px(6, 5, '#ffffff'); });
  ic('ic_pack', p => { p.rect(3, 1, 10, 14, '#8a8f9c'); p.rect(3, 1, 10, 2, '#ffffff'); p.rect(6, 6, 4, 4, '#1a1230'); p.px(7, 7, '#ffd24a'); p.px(8, 8, '#ffd24a'); });
  ic('ic_book', p => { p.rect(3, 2, 10, 12, '#6a3fb5'); p.rect(3, 2, 2, 12, '#4a2a85'); p.rect(6, 5, 5, 1, '#ffd24a'); p.rect(6, 8, 5, 1, '#ffd24a'); });
  ic('ic_bolt', p => { [[9, 1], [8, 3], [7, 5], [6, 7], [8, 7], [7, 9], [6, 11], [5, 13]].forEach(([x, y]) => { p.px(x, y, '#ffe66a'); p.px(x + 1, y, '#ffe66a'); }); });
  ic('ic_cursor', p => { for (let i = 0; i < 9; i++) p.rect(3, 2 + i, 1 + Math.min(i, 5), 1, '#ffffff'); p.rect(6, 9, 2, 4, '#ffffff'); });
  ic('ic_tower', p => { p.rect(4, 5, 8, 9, '#8a849c'); for (let i = 0; i < 3; i++) p.rect(4 + i * 3, 3, 2, 2, '#8a849c'); p.rect(7, 9, 2, 5, '#2a1e18'); p.rect(6, 7, 1, 2, '#ffd24a'); p.rect(9, 7, 1, 2, '#ffd24a'); });
  ic('ic_lock', p => { p.rect(4, 7, 8, 7, '#8f84b3'); p.rect(5, 3, 1, 5, '#8f84b3'); p.rect(10, 3, 1, 5, '#8f84b3'); p.rect(5, 3, 6, 1, '#8f84b3'); p.rect(7, 9, 2, 3, '#0b0812'); });
  // Gebaeude (24x24)
  const bld = (key: string, wall: string, roof: string, extra?: (p: Painter) => void) => makeTexture(scene, key, 26, 26, p => {
    p.rect(3, 11, 20, 13, wall); p.rect(3, 11, 20, 2, '#ffffff33'); for (let i = 0; i < 7; i++) p.rect(1 + i * 2, 10 - i, 24 - i * 4, 1, roof);
    p.rect(11, 16, 5, 8, '#2a1e18'); p.rect(5, 14, 3, 3, '#ffd24a'); p.rect(18, 14, 3, 3, '#ffd24a'); extra?.(p);
  });
  bld('b_tavern', '#8a5a2a', '#a03a2a', p => { p.rect(13, 3, 2, 4, '#4a2a14'); p.rect(14, 1, 5, 3, '#d8334a'); });
  bld('b_barracks', '#5a6070', '#3a5aa8', p => { p.rect(12, 2, 2, 5, '#cfd6e6'); p.rect(14, 2, 4, 3, '#3a5aa8'); });
  bld('b_temple', '#d8d0e8', '#7a5ad8', p => { p.rect(12, 1, 2, 5, '#ffe27a'); p.rect(10, 3, 6, 2, '#ffe27a'); });
  bld('b_smith', '#4a4a56', '#2a2a34', p => { p.rect(2, 20, 8, 3, '#222'); p.rect(3, 18, 6, 2, '#8a8f9c'); p.px(20, 8, '#ff8a2a'); p.px(21, 7, '#ff5a10'); });
  // Boxen (Bundle aus 3 Packs)
  for (const id of PACK_IDS) {
    const c = '#' + PACKS[id].color.toString(16).padStart(6, '0');
    makeTexture(scene, 'box_' + id, 30, 28, p => {
      p.rect(3, 8, 22, 18, c); p.rect(3, 8, 22, 3, '#ffffff66'); for (let i = 0; i < 6; i++) p.rect(3 + i, 7 - i, 22, 1, '#ffffff22');
      p.rect(25, 8, 4, 16, '#00000055'); p.rect(4, 24, 22, 2, '#00000055'); p.rect(10, 13, 10, 8, '#1a1230'); p.rect(11, 14, 8, 6, '#ffffff'); p.px(14, 16, c); p.px(15, 17, c);
    });
  }
}
