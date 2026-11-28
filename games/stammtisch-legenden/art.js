// Stammtisch-Legenden – gezeichnete Grafik als SVG: Icons, Helden, Monster, Kulissen.
const Art = (() => {
  const O = '#150c07'; // Konturfarbe
  const ST = `stroke="${O}" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round"`;

  // ---------- Icons (24×24, einfarbig über currentColor) ----------
  const SWORD = '<path d="M19 2h3v3L10.5 16.5l-3-3z"/><path d="M5.5 12.5l6 6-1.6 1.6-2-2L4.4 21.6l-2-2 3.5-3.5-2-2z"/>';
  const SHIELD = '<path d="M12 2l8 3v6c0 5-3.4 9.3-8 11-4.6-1.7-8-6-8-11V5z"/>';
  const FLAME = '<path d="M12 2c1 4 6 6 6 12a6 6 0 01-12 0c0-3 2-4 2.5-7 1.5 1 2 2.5 2 4 1.5-2 2-5 1.5-9z"/>';
  const ICONS = {
    sword: SWORD,
    swords: SWORD + `<g transform="matrix(-1 0 0 1 24 0)">${SWORD}</g>`,
    shield: SHIELD,
    crack: SHIELD + '<path d="M13.5 4l-3.5 6 4.5 3-3 7" fill="none" stroke="#000" stroke-opacity=".65" stroke-width="2"/>',
    flame: FLAME,
    camp: '<path d="M12 1c.8 3.2 4.8 4.8 4.8 9.6a4.8 4.8 0 01-9.6 0c0-2.4 1.6-3.2 2-5.6 1.2.8 1.6 2 1.6 3.2C12 6.600 12.400 4.200 12 1z"/><path d="M3 18l18 4v-2.200L3 15.800zM21 15.800L3 19.800V22l18-4z"/>',
    mug: '<path d="M4 7h11v12a2 2 0 01-2 2H6a2 2 0 01-2-2zm11 2h2.500a2.500 2.500 0 012.500 2.500v3a2.500 2.500 0 01-2.500 2.500H15v-2h2.500a.5.5 0 00.5-.5v-3a.5.5 0 00-.5-.5H15z"/><path d="M3.500 7a2.500 2.500 0 014-2.500 3 3 0 015 0 2.500 2.500 0 013 2.500z" opacity=".75"/>',
    moon: '<path d="M20 14.500A8.500 8.500 0 019.500 4 8.500 8.500 0 1020 14.500z"/><path d="M15 3l.8 1.900 1.900.8-1.900.8L15 8.400l-.8-1.900-1.900-.8 1.900-.8z"/>',
    beetle: '<circle cx="12" cy="5" r="2.600"/><path d="M12 7.500c3 0 5 3 5 7s-2 7-5 7-5-3-5-7 2-7 5-7z"/><path d="M12 8v13M6.500 10L3 8M6 14.500H2.500M6.500 18.500L3.500 21M17.500 10L21 8M18 14.500h3.500M17.500 18.500l3 2.500" fill="none" stroke="currentColor" stroke-width="1.500" stroke-linecap="round"/><path d="M12 8v13" stroke="#000" stroke-opacity=".5" stroke-width="1"/>',
    heart: '<path d="M12 21s-8-5.500-8-11a4.500 4.500 0 018-2.800A4.500 4.500 0 0120 10c0 5.500-8 11-8 11z"/>',
    coin: '<circle cx="12" cy="12" r="9.500"/><circle cx="12" cy="12" r="6.500" fill="none" stroke="#000" stroke-opacity=".35" stroke-width="1.500"/><path d="M12 8v8M10 10h3a1.500 1.500 0 010 3h-2" fill="none" stroke="#000" stroke-opacity=".45" stroke-width="1.500"/>',
    skull: '<path fill-rule="evenodd" d="M12 2a8 8 0 00-8 8c0 3 1.500 5 3 6v4h10v-4c1.500-1 3-3 3-6a8 8 0 00-8-8zM8.500 9a2 2 0 110 4 2 2 0 010-4zm7 0a2 2 0 110 4 2 2 0 010-4zM12 13.500l1.300 2.500h-2.600z"/><path d="M10 18v2M12 18v2M14 18v2" stroke="#000" stroke-opacity=".5"/>',
    crown: '<path d="M3 17h18l1-10-5 4-5-8-5 8-5-4zM3 19h18v2.500H3z"/>',
    bag: '<path fill-rule="evenodd" d="M7 8V6.500a5 5 0 0110 0V8h3l1 13H3L4 8zm2 0h6V6.500a3 3 0 00-6 0z"/>',
    chest: '<path d="M3 10.500a5.500 5.500 0 015.500-5.500h7a5.500 5.500 0 015.500 5.500V12H3zM3 13.500h7.500V16h3v-2.500H21V20H3z"/>',
    scroll: '<path d="M7 3h11a2.500 2.500 0 012.500 2.500V7H18v11.500a2.500 2.500 0 01-2.500 2.500h-10A2.500 2.500 0 013 18.500V17h11v1.500a1 1 0 002 0V5.500a.5.5 0 00-.5-.5H7.500v10.500H5V5a2 2 0 012-2z"/>',
    bolt: '<path d="M13.500 2L4 14h6l-1.500 8L19 10h-6z"/>',
    potion: '<path d="M9 2h6v2h-1v4.500l4.600 8A3 3 0 0116 21H8a3 3 0 01-2.600-4.500L10 8.500V4H9z"/><path d="M8.500 14h7l1.500 2.700a1.500 1.500 0 01-1.300 2.300H8.300A1.500 1.500 0 017 16.700z" fill="#fff" fill-opacity=".35"/>',
    star: '<path d="M12 2l2.900 6.300 6.900.8-5.100 4.700 1.400 6.800L12 17.200l-6.100 3.400 1.400-6.800L2.200 9.100l6.900-.8z"/>',
    hourglass: '<path d="M6 2h12v2c0 3.500-2.300 5.600-4.300 8 2 2.400 4.300 4.500 4.300 8v2H6v-2c0-3.500 2.300-5.600 4.300-8C8.300 9.600 6 7.500 6 4z"/>',
    book: '<path fill-rule="evenodd" d="M4 4a2 2 0 012-2h13v16H6.500a1.500 1.500 0 000 3H19v1.500H6a2 2 0 01-2-2zm4 2v2h7V6z"/>',
    boot: '<path d="M8 2h6v10l5 3a3 3 0 011.500 2.600V21H5v-7l3-2z"/>',
    eye: '<path fill-rule="evenodd" d="M12 5c5 0 9 4.500 10 7-1 2.500-5 7-10 7S3 14.500 2 12c1-2.500 5-7 10-7zm0 3a4 4 0 100 8 4 4 0 000-8z"/><ellipse cx="12" cy="12" rx="1.200" ry="3"/>',
    knife: '<path d="M3 19l3-3 2.500 2.500-3 3H3zM8 15.500L19.500 3c1.500 2 2 5 0 8l-8 8z"/>',
    hat: '<path d="M2 17c3 2.500 17 2.500 20 0-1-1.200-3-1.700-4-1.700L16 6c-1-2-7-2-8 0L6 15.300c-1 0-3 .5-4 1.700z"/>',
    leaf: '<path d="M5 21C5 12 10 5 20 4c0 10-5 16-13 16l5-8z"/>',
    kettle: '<path d="M3 6h18v2.500H3zM4.500 10h15v1c1 1 1 3 0 4a7.500 7.500 0 01-15 0c-1-1-1-3 0-4z"/>',
    rune: '<path fill-rule="evenodd" d="M6 2h12a2 2 0 012 2v16a2 2 0 01-2 2H6a2 2 0 01-2-2V4a2 2 0 012-2zm6.500 3.500L8 12.500h3l-1 6 6-8.500h-3.200l1.700-4.500z"/>',
    amulet: '<path d="M12 9l5 5-5 7.500L7 14zM6.500 2l5.500 6.500L17.500 2h-2L12 6 8.500 2z"/>',
    bandage: '<path d="M9 3h6v6h6v6h-6v6H9v-6H3V9h6z"/>',
  };
  const icon = (key, color) =>
    `<svg class="ic" viewBox="0 0 24 24" fill="currentColor"${color ? ` style="color:${color}"` : ''} aria-hidden="true">${ICONS[key] || ICONS.star}</svg>`;

  // ---------- Zweibeiner: Helden und menschenähnliche Gegner ----------
  function humanoid(p) {
    const h = p.h || 1, bulk = p.bulk || 1, cx = 60, ground = 150, r = p.headR || 13;
    const legH = 40 * h, torsoH = 46 * h, tw = 30 * bulk;
    const legTop = ground - legH, top = legTop - torsoH, hy = top - r + 4;
    const skin = p.skin || '#f0c8a2', cloth = p.cloth || '#7a5a3a', trim = p.trim || '#4a3220';
    const metal = '#c9d1da';
    const aw = p.strong ? 11.5 : 8.5;
    const handY = top + torsoH * 0.84;
    const rx = cx + tw / 2 + aw / 2 - 1.5, lx = cx - tw / 2 - aw / 2 + 1.5; // Hände rechts/links
    let s = `<ellipse cx="${cx}" cy="151.500" rx="${tw * 0.95 + 4}" ry="4.500" fill="rgba(0,0,0,.5)"/>`;

    if (p.cape) s += `<path d="M${cx - tw / 2} ${top + 5} Q${cx - tw / 2 - 16} ${ground - 40} ${cx - tw / 2 - 9} ${ground - 5} L${cx + tw / 2 + 9} ${ground - 5} Q${cx + tw / 2 + 16} ${ground - 40} ${cx + tw / 2} ${top + 5} Z" fill="${p.cape}" ${ST}/>`;

    // Waffen, die hinter dem Körper liegen
    if (p.weapon === 'halberd') {
      s += `<rect x="${rx - 1.500}" y="${hy - 30}" width="3" height="${ground - hy + 26}" fill="#6e4a2a" ${ST}/>`;
      s += `<path d="M${rx + 1} ${hy - 22} q15 1 14 16 q-8 -5 -14 -2 z" fill="${metal}" ${ST}/><path d="M${rx - 3} ${hy - 26} l3 -14 l3 14 z" fill="${metal}" ${ST}/>`;
      s += `<path d="M${rx - 1} ${hy - 20} q-9 2 -9 9 q5 -3 9 -2 z" fill="${metal}" ${ST}/>`;
    }
    if (p.weapon === 'staff') {
      s += `<rect x="${rx - 1.500}" y="${hy - 24}" width="3" height="${ground - hy + 20}" fill="#5a3d24" ${ST}/>`;
      s += `<circle cx="${rx}" cy="${hy - 28}" r="10" fill="${p.glow}" opacity=".35"/><circle cx="${rx}" cy="${hy - 28}" r="5.500" fill="${p.glow}" ${ST}/><circle cx="${rx - 1.500}" cy="${hy - 30}" r="1.600" fill="#fff"/>`;
    }

    // Beine und Stiefel
    const lw = tw * 0.34;
    for (const dx of [-tw * 0.4, tw * 0.06]) {
      const x = cx + dx;
      s += `<rect x="${x}" y="${legTop - 3}" width="${lw}" height="${legH - 4}" fill="${p.legs || '#2d2a38'}" ${ST}/>`;
      s += `<path d="M${x - 1} ${ground - 11} h${lw + 2} v6 q5 0 6 5 h-${lw + 8} z" fill="${p.boots || '#3b2616'}" ${ST}/>`;
    }

    // Rumpf
    if (p.robe) {
      s += `<path d="M${cx - tw / 2} ${top + 7} Q${cx - tw / 2} ${top} ${cx - tw / 2 + 7} ${top} H${cx + tw / 2 - 7} Q${cx + tw / 2} ${top} ${cx + tw / 2} ${top + 7} L${cx + tw / 2 + 6} ${ground - 12} Q${cx} ${ground - 6} ${cx - tw / 2 - 6} ${ground - 12} Z" fill="${cloth}" ${ST}/>`;
      s += `<path d="M${cx} ${top + 3} V${ground - 9}" stroke="${trim}" stroke-width="3"/>`;
    } else {
      s += `<rect x="${cx - tw / 2}" y="${top}" width="${tw}" height="${torsoH + 3}" rx="8" fill="${cloth}" ${ST}/>`;
    }
    if (p.belly) s += `<ellipse cx="${cx}" cy="${top + torsoH * 0.66}" rx="${tw * (p.bellyRx || 0.62)}" ry="${torsoH * (p.bellyRy || 0.38)}" fill="${cloth}" ${ST}/>`;
    s += `<path d="M${cx + tw * 0.2} ${top + 3} h${tw * 0.26} q3 2 3 6 v${torsoH - 12} h-${tw * 0.26 + 3} z" fill="rgba(0,0,0,.17)"/>`;
    if (p.emblem === 'plaid') {
      for (let i = 1; i < 4; i++) s += `<rect x="${cx - tw / 2 + 1}" y="${top + (torsoH * i) / 4.400}" width="${tw - 2}" height="2.200" fill="rgba(0,0,0,.32)"/>`;
      for (let i = 1; i < 4; i++) s += `<rect x="${cx - tw / 2 + (tw * i) / 4 - 1}" y="${top + 2}" width="2.200" height="${torsoH * 0.7}" fill="rgba(0,0,0,.32)"/>`;
    }
    const beltY = top + torsoH * (p.belly ? 0.86 : 0.74);
    s += `<rect x="${cx - tw / 2 - (p.belly ? 2 : 0)}" y="${beltY}" width="${tw + (p.belly ? 4 : 0)}" height="5" fill="${trim}" ${ST}/><rect x="${cx - 3.500}" y="${beltY - 1}" width="7" height="7" rx="1.500" fill="#e2b64a" ${ST}/>`;
    if (p.emblem === 'zip') { // Funktionsjacke: Kragen, Reissverschluss, Brusttasche
      s += `<path d="M${cx - 9} ${top + 1} l9 9 l9 -9 l2 6 l-11 9 l-11 -9 z" fill="${trim}" ${ST}/>`;
      s += `<path d="M${cx} ${top + 10} V${beltY}" stroke="#d5dce2" stroke-width="1.800"/><rect x="${cx - 1.800}" y="${top + 12}" width="3.600" height="5" rx="1" fill="#d5dce2" stroke="${O}" stroke-width=".8"/>`;
      s += `<path d="M${cx - tw * 0.36} ${top + torsoH * 0.36} h${tw * 0.22}" stroke="#d5dce2" stroke-width="1.600"/><path d="M${cx - tw / 2 + 1} ${top + torsoH * 0.56} h${tw - 2}" stroke="rgba(255,255,255,.16)" stroke-width="2"/>`;
    }
    if (p.emblem === 'cross') {
      const y = top + torsoH * 0.38;
      s += `<path d="M${cx - 3} ${y - 9} h6 v6 h6 v6 h-6 v6 h-6 v-6 h-6 v-6 h6 z" fill="#fff" ${ST}/>`;
    }
    if (p.emblem === 'rune') {
      const y = top + torsoH * 0.36;
      s += `<circle cx="${cx}" cy="${y}" r="9" fill="${p.glow}" opacity=".25"/><path d="M${cx + 1} ${y - 8} l-6 9 h4 l-2 7 l7 -10 h-4 z" fill="${p.glow}"/>`;
    }
    if (p.armor) {
      s += `<path d="M${cx - tw / 2 + 3} ${top + 3} h${tw - 6} l-3 ${torsoH * 0.3} q-${tw / 2 - 6} 6 -${tw - 12} 0 z" fill="${metal}" opacity=".9" ${ST}/>`;
    }

    // Arme und Hände
    for (const x of [lx, rx]) {
      s += `<rect x="${x - aw / 2}" y="${top + 3}" width="${aw}" height="${torsoH * 0.8}" rx="${aw / 2.300}" fill="${p.sleeve || cloth}" ${ST}/>`;
      if (p.armor) s += `<ellipse cx="${x}" cy="${top + 6}" rx="${aw / 2 + 3}" ry="6.500" fill="${metal}" ${ST}/>`;
      s += `<circle cx="${x}" cy="${handY}" r="4.600" fill="${skin}" ${ST}/>`;
    }

    // Gegenstände in den Händen
    const w = p.weapon;
    if (w === 'sword' || w === 'dagger') {
      const len = w === 'sword' ? 44 : 22;
      s += `<path d="M${rx - 3} ${handY - 5} v-${len} l3 -7 l3 7 v${len} z" fill="${metal}" ${ST}/><rect x="${rx - 7}" y="${handY - 6}" width="14" height="3.500" rx="1.500" fill="#e2b64a" ${ST}/><rect x="${rx - 1.800}" y="${handY - 3}" width="3.600" height="9" fill="#5a3d24" ${ST}/>`;
    }
    if (w === 'club') s += `<path d="M${rx - 3} ${handY + 6} l-4 -46 q7 -9 14 0 l-4 46 z" fill="#6e4a2a" ${ST}/><circle cx="${rx - 3}" cy="${handY - 30}" r="1.800" fill="${metal}"/><circle cx="${rx + 3.500}" cy="${handY - 22}" r="1.800" fill="${metal}"/>`;
    if (w === 'gun') {
      s += `<g transform="rotate(-28 ${rx} ${handY})"><path d="M${rx - 16} ${handY - 2} l12 -3 v9 l-12 3 z" fill="#6e4a2a" ${ST}/><rect x="${rx - 4}" y="${handY - 4.500}" width="30" height="6" fill="#8a929c" ${ST}/><path d="M${rx + 26} ${handY - 4.500} l8 -4 v14 l-8 -4 z" fill="#b08a3a" ${ST}/></g>`;
    }
    if (w === 'mug') {
      s += `<rect x="${rx - 7}" y="${handY - 15}" width="14" height="17" rx="2" fill="#a9763e" ${ST}/><path d="M${rx + 7} ${handY - 11} h4 v9 h-4" fill="none" ${ST}/><path d="M${rx - 8} ${handY - 15} q2 -6 6 -3 q3 -4 6 0 q4 -2 4 3 z" fill="#fff7e0" ${ST}/>`;
    }
    if (w === 'scroll') s += `<rect x="${rx - 5}" y="${handY - 20}" width="10" height="24" rx="2" fill="#efe0b8" ${ST}/><path d="M${rx - 2.500} ${handY - 14} h5 M${rx - 2.500} ${handY - 9} h5 M${rx - 2.500} ${handY - 4} h5" stroke="${O}" stroke-width="1"/>`;
    if (p.tablet) {
      s += `<g class="bob"><circle cx="${lx - 9}" cy="${handY - 22}" r="15" fill="${p.glow}" opacity=".22"/><rect x="${lx - 18}" y="${handY - 35}" width="18" height="25" rx="3" fill="#232a3d" ${ST}/><path d="M${lx - 8} ${handY - 31} l-5 8 h4 l-2 7 l6 -9 h-4 z" fill="${p.glow}"/></g>`;
    }
    if (p.shield) s += `<path d="M${lx - 9} ${handY - 24} h18 v12 q0 12 -9 17 q-9 -5 -9 -17 z" fill="${p.shield}" ${ST}/><path d="M${lx} ${handY - 22} v26" stroke="${O}" stroke-opacity=".5" stroke-width="1.500"/>`;

    // Kopf
    if (p.hood) s += `<path d="M${cx - r - 5} ${hy + 9} Q${cx - r - 7} ${hy - r - 4} ${cx + 3} ${hy - r - 9} Q${cx + r + 7} ${hy - r - 2} ${cx + r + 5} ${hy + 9} Z" fill="${p.hood}" ${ST}/>`;
    s += `<rect x="${cx - 4.500}" y="${hy + r - 4}" width="9" height="7" fill="${skin}" ${ST}/>`;
    if (p.ears === 'goblin') s += `<path d="M${cx - r + 2} ${hy - 2} l-13 -7 l8 13 z M${cx + r - 2} ${hy - 2} l13 -7 l-8 13 z" fill="${skin}" ${ST}/>`;
    if (p.hairStyle === 'long') s += `<path d="M${cx - r - 2} ${hy - 2} Q${cx - r - 5} ${hy + 14} ${cx - r + 2} ${hy + 18} L${cx + r - 2} ${hy + 18} Q${cx + r + 5} ${hy + 14} ${cx + r + 2} ${hy - 2} Z" fill="${p.hair}" ${ST}/>`;
    s += `<circle cx="${cx}" cy="${hy}" r="${r}" fill="${skin}" ${ST}/>`;
    s += `<path d="M${cx + r * 0.25} ${hy - r + 2} a${r} ${r} 0 0 1 ${r * 0.7} ${r * 1.300} a${r} ${r} 0 0 1 -${r * 0.9} ${r * 0.6} a${r * 1.400} ${r * 1.400} 0 0 0 ${r * 0.2} -${r * 1.900}" fill="rgba(0,0,0,.13)"/>`;
    if (p.beard) s += `<path d="M${cx - r} ${hy + 1} Q${cx - r - 1} ${hy + 20} ${cx} ${hy + 25} Q${cx + r + 1} ${hy + 20} ${cx + r} ${hy + 1} Q${cx + 6} ${hy + 8} ${cx} ${hy + 6} Q${cx - 6} ${hy + 8} ${cx - r} ${hy + 1} Z" fill="${p.hair}" ${ST}/>`;
    if (p.hair && !p.helmet && !p.hood) {
      s += `<path d="M${cx - r - 1} ${hy} A${r + 1} ${r + 1} 0 0 1 ${cx + r + 1} ${hy} Q${cx + 7} ${hy - 9} ${cx + 1} ${hy - 6} Q${cx - 7} ${hy - 10} ${cx - r - 1} ${hy} Z" fill="${p.hair}" ${ST}/>`;
      if (p.hairStyle === 'spiky') s += `<path d="M${cx - 11} ${hy - 8} l1 -9 l5 5 l3 -10 l4 9 l5 -7 l2 10 Z" fill="${p.hair}" ${ST}/>`;
    }
    if (p.horns) s += `<path d="M${cx - r + 3} ${hy - 9} q-9 -5 -7 -17 q4 9 12 11 z M${cx + r - 3} ${hy - 9} q9 -5 7 -17 q-4 9 -12 11 z" fill="${p.horns}" ${ST}/>`;
    if (p.helmet) {
      s += `<path d="M${cx - r - 2} ${hy + 9} V${hy - 1} A${r + 2} ${r + 2} 0 0 1 ${cx + r + 2} ${hy - 1} V${hy + 9} H${cx + 4} V${hy + 1} H${cx - 4} V${hy + 9} Z" fill="${p.helmet}" ${ST}/>`;
      if (p.plume) s += `<path d="M${cx} ${hy - r - 1} q-3 -14 9 -15 q-3 6 0 15 z" fill="${p.plume}" ${ST}/>`;
    }
    if (p.hat) {
      s += `<path d="M${cx - 9} ${hy - 6} L${cx - 6} ${hy - 22} Q${cx} ${hy - 26} ${cx + 6} ${hy - 22} L${cx + 9} ${hy - 6} Z" fill="${p.hat}" ${ST}/>`;
      s += `<ellipse cx="${cx}" cy="${hy - 6}" rx="${r + 10}" ry="4.500" fill="${p.hat}" ${ST}/><path d="M${cx + 6} ${hy - 12} q10 -12 14 -4 q-7 0 -10 6 z" fill="#d8573c" ${ST}/>`;
    }
    if (p.crown) s += `<path d="M${cx - r} ${hy - r + 4} l-2 -15 l7 7 l${r - 5} -11 l${r - 5} 11 l7 -7 l-2 15 Z" fill="${p.crown}" ${ST}/>`;

    // Gesicht
    const ey = hy + 1;
    if (p.eyes) {
      s += `<circle cx="${cx - 5}" cy="${ey}" r="4.500" fill="${p.eyes}" opacity=".35"/><circle cx="${cx + 5}" cy="${ey}" r="4.500" fill="${p.eyes}" opacity=".35"/>`;
      s += `<circle cx="${cx - 5}" cy="${ey}" r="2.200" fill="${p.eyes}"/><circle cx="${cx + 5}" cy="${ey}" r="2.200" fill="${p.eyes}"/>`;
      if (!p.helmet) s += `<path d="M${cx - 9} ${ey - 6} l7 3 M${cx + 9} ${ey - 6} l-7 3" stroke="${O}" stroke-width="2"/>`;
    } else {
      s += `<circle cx="${cx - 5}" cy="${ey}" r="1.700" fill="#1a1210"/><circle cx="${cx + 5}" cy="${ey}" r="1.700" fill="#1a1210"/>`;
      s += `<path d="M${cx - 8} ${ey - 5} h5.500 M${cx + 2.500} ${ey - 5} h5.500" stroke="${p.hair || O}" stroke-width="1.800"/>`;
    }
    if (p.cheeks) s += `<circle cx="${cx - 8}" cy="${hy + 6}" r="3.200" fill="#e77" opacity=".7"/><circle cx="${cx + 8}" cy="${hy + 6}" r="3.200" fill="#e77" opacity=".7"/><circle cx="${cx}" cy="${hy + 4}" r="2.400" fill="#e2866f"/>`;
    if (p.glasses === 'rect') { // dünnes, eckiges Metallgestell
      s += `<g fill="rgba(200,228,255,.3)" stroke="#aeb7c0" stroke-width="1.100"><rect x="${cx - 10}" y="${ey - 3.400}" width="8.400" height="6.400" rx="1.200"/><rect x="${cx + 1.600}" y="${ey - 3.400}" width="8.400" height="6.400" rx="1.200"/></g><path d="M${cx - 1.600} ${ey - 0.6} h3.200 M${cx - 10} ${ey - 1} h-2.600 M${cx + 10} ${ey - 1} h2.600" stroke="#aeb7c0" stroke-width="1.100"/>`;
    } else if (p.glasses) {
      s += `<g fill="rgba(190,225,255,.35)" stroke="${O}" stroke-width="1.500"><circle cx="${cx - 5}" cy="${ey}" r="4.600"/><circle cx="${cx + 5}" cy="${ey}" r="4.600"/></g><path d="M${cx - 0.6} ${ey} h1.200 M${cx - 9.600} ${ey} h-3 M${cx + 9.600} ${ey} h3" stroke="${O}" stroke-width="1.500"/>`;
    }
    if (p.fangs) s += `<path d="M${cx - 6} ${hy + 7} h12" stroke="${O}" stroke-width="1.600"/><path d="M${cx - 5} ${hy + 7} l1.500 -5 l1.500 5 z M${cx + 2} ${hy + 7} l1.500 -5 l1.500 5 z" fill="#fff" stroke="${O}" stroke-width=".8"/>`;
    else if (!p.beard && !p.helmet) s += p.eyes
      ? `<path d="M${cx - 4} ${hy + 8} q4 -2.500 8 0" fill="none" stroke="${O}" stroke-width="1.600"/>`
      : `<path d="M${cx - 3.500} ${hy + 7} q3.500 3 7 0" fill="none" stroke="#7a3b2e" stroke-width="1.500"/>`;
    if (p.goatee) s += `<path d="M${cx - 4.500} ${hy + 9.500} q4.500 2 9 0 q-1 6.500 -4.500 7 q-3.500 -.5 -4.500 -7 z" fill="${p.goatee}" stroke="${O}" stroke-width="1"/>`;
    return s;
  }

  // ---------- Kreaturen ----------
  function beast(p) { // Vierbeiner, blickt nach links
    const { c1, c2, eye } = p;
    let s = '<ellipse cx="62" cy="151.500" rx="44" ry="5" fill="rgba(0,0,0,.5)"/>';
    s += `<path d="M96 106 q22 -8 18 -34 q-9 14 -22 20 z" fill="${c1}" ${ST}/>`;
    for (const x of [44, 84]) s += `<rect x="${x}" y="116" width="10" height="33" rx="4" fill="${c2}" ${ST}/>`;
    s += `<ellipse cx="66" cy="110" rx="36" ry="21" fill="${c1}" ${ST}/>`;
    if (p.stripes) s += `<path d="M58 91 q4 9 0 18 M70 90 q4 10 0 21 M82 93 q4 9 0 17" fill="none" stroke="${c2}" stroke-width="4" stroke-linecap="round"/>`;
    for (const x of [34, 74]) s += `<rect x="${x}" y="118" width="11" height="32" rx="4.500" fill="${c1}" ${ST}/>`;
    s += p.cat
      ? `<path d="M14 82 l2 -19 l13 11 z M44 80 l3 -19 l-15 9 z" fill="${c1}" ${ST}/>`
      : `<path d="M16 84 l-2 -22 l14 13 z M42 82 l5 -22 l-16 11 z" fill="${c1}" ${ST}/>`;
    s += `<circle cx="29" cy="92" r="19" fill="${c1}" ${ST}/>`;
    s += p.cat ? `<ellipse cx="22" cy="100" rx="10" ry="7" fill="${c2}" ${ST}/>` : `<path d="M22 92 L2 101 Q4 111 20 109 Z" fill="${c2}" ${ST}/>`;
    s += `<circle cx="${p.cat ? 16 : 4}" cy="${p.cat ? 97 : 101}" r="2.400" fill="${O}"/>`;
    s += `<path d="M${p.cat ? 15 : 8} 105 l2 6 l2 -6 z M${p.cat ? 24 : 15} 106 l2 6 l2 -6 z" fill="#fff" stroke="${O}" stroke-width=".8"/>`;
    if (p.cat) s += `<path d="M14 101 h-13 M14 103 l-12 4 M31 101 h12 M31 103 l11 4" stroke="#ddd" stroke-width="1"/>`;
    for (const x of [22, 36]) s += `<circle cx="${x}" cy="88" r="5.500" fill="${eye}" opacity=".35"/><ellipse cx="${x}" cy="88" rx="3.400" ry="2.800" fill="${eye}"/><ellipse cx="${x}" cy="88" rx="1" ry="2.600" fill="${O}"/>`;
    s += `<path d="M16 80 l9 4 M42 80 l-9 4" stroke="${O}" stroke-width="2.200" stroke-linecap="round"/>`;
    return s;
  }
  function bird(p) {
    let s = '<ellipse cx="60" cy="151.500" rx="24" ry="4" fill="rgba(0,0,0,.5)"/>';
    s += `<path d="M54 132 v17 m-5 0 h9 M68 132 v17 m-5 0 h9" stroke="#c9a03c" stroke-width="2.600" fill="none" stroke-linecap="round"/>`;
    s += `<path d="M82 118 l28 -3 l-4 9 l8 3 l-30 5 z" fill="${p.c2}" ${ST}/>`;
    s += `<ellipse cx="62" cy="117" rx="25" ry="19" fill="${p.c1}" ${ST}/>`;
    s += `<path d="M56 108 q26 -6 34 18 q-22 6 -36 -6 z" fill="${p.c2}" ${ST}/>`;
    s += `<circle cx="40" cy="97" r="13" fill="${p.c1}" ${ST}/><path d="M30 94 l-22 6 l22 6 z" fill="#d9a441" ${ST}/>`;
    s += `<circle cx="38" cy="94" r="5" fill="${p.eye}" opacity=".4"/><circle cx="38" cy="94" r="2.600" fill="${p.eye}"/><path d="M32 88 l10 2" stroke="${O}" stroke-width="2"/>`;
    return s;
  }
  function ghost(p) {
    let s = `<g class="bob"><path d="M28 146 Q18 78 60 62 Q102 78 92 146 l-11 -11 l-10 11 l-11 -11 l-11 11 l-10 -11 z" fill="${p.c1}" opacity=".85" ${ST}/>`;
    s += `<path d="M40 142 Q30 86 60 70" fill="none" stroke="#fff" stroke-opacity=".35" stroke-width="4" stroke-linecap="round"/>`;
    s += `<ellipse cx="48" cy="96" rx="6" ry="8" fill="${O}"/><ellipse cx="72" cy="96" rx="6" ry="8" fill="${O}"/><circle cx="48" cy="97" r="2.200" fill="${p.eye}"/><circle cx="72" cy="97" r="2.200" fill="${p.eye}"/>`;
    s += `<ellipse cx="60" cy="118" rx="8" ry="11" fill="${O}"/>`;
    if (p.lute) s += `<g transform="rotate(-30 88 122)"><ellipse cx="88" cy="128" rx="10" ry="12" fill="#a9763e" ${ST}/><rect x="86" y="96" width="4" height="24" fill="#6e4a2a" ${ST}/><circle cx="88" cy="127" r="3" fill="${O}"/></g>`;
    return s + '</g>';
  }
  function wisps(p) {
    const one = (x, y, k, d) => `<g class="bob" style="animation-delay:${d}s"><circle cx="${x}" cy="${y}" r="${18 * k}" fill="${p.c1}" opacity=".25"/>
      <path d="M${x} ${y - 22 * k} q${12 * k} ${12 * k} ${10 * k} ${22 * k} a${10 * k} ${10 * k} 0 0 1 -${20 * k} 0 q-${2 * k} -${10 * k} ${10 * k} -${22 * k} z" fill="${p.c1}" ${ST}/>
      <circle cx="${x - 3.500 * k}" cy="${y + 1}" r="${1.800 * k}" fill="${O}"/><circle cx="${x + 3.500 * k}" cy="${y + 1}" r="${1.800 * k}" fill="${O}"/></g>`;
    const s = '<ellipse cx="60" cy="151.500" rx="22" ry="3.500" fill="rgba(0,0,0,.35)"/>';
    return s + (p.many ? one(36, 96, 0.8, 0) + one(84, 88, 0.9, -0.7) + one(58, 120, 1.100, -1.400) + one(92, 128, 0.7, -0.4) + one(30, 132, 0.7, -1) : one(60, 106, 1.500, 0));
  }
  function shroom(p) {
    let s = '<ellipse cx="60" cy="151.500" rx="30" ry="4.500" fill="rgba(0,0,0,.5)"/>';
    s += `<rect x="96" y="60" width="3.500" height="90" fill="#5a3d24" ${ST}/><circle cx="97.500" cy="56" r="11" fill="${p.eye}" opacity=".3"/><circle cx="97.500" cy="56" r="6" fill="${p.eye}" ${ST}/>`;
    s += `<path d="M42 96 h36 q6 30 2 52 h-40 q-4 -22 2 -52 z" fill="#eadfc4" ${ST}/>`;
    s += `<path d="M40 118 q-14 2 -16 14 M80 116 q12 0 16 -8" fill="none" stroke="#eadfc4" stroke-width="7" stroke-linecap="round"/>`;
    s += `<path d="M14 98 Q60 22 106 98 Q60 112 14 98 Z" fill="${p.c1}" ${ST}/>`;
    s += `<circle cx="42" cy="78" r="7" fill="#fff" opacity=".85"/><circle cx="70" cy="64" r="9" fill="#fff" opacity=".85"/><circle cx="86" cy="88" r="5" fill="#fff" opacity=".85"/>`;
    s += `<circle cx="51" cy="116" r="4.500" fill="${p.eye}" opacity=".4"/><circle cx="69" cy="116" r="4.500" fill="${p.eye}" opacity=".4"/><circle cx="51" cy="116" r="2.300" fill="${O}"/><circle cx="69" cy="116" r="2.300" fill="${O}"/>`;
    s += `<path d="M45 109 l9 3 M75 109 l-9 3" stroke="${O}" stroke-width="2"/><path d="M53 128 q7 -4 14 0" fill="none" stroke="${O}" stroke-width="2"/>`;
    return s;
  }
  function golem(p) {
    let s = '<ellipse cx="60" cy="151.500" rx="34" ry="5" fill="rgba(0,0,0,.5)"/>';
    for (const x of [40, 68]) s += `<rect x="${x}" y="126" width="13" height="24" rx="3" fill="${p.c2}" ${ST}/>`;
    s += `<path d="M22 96 l-12 26 M98 96 l12 26" stroke="${p.c2}" stroke-width="9" stroke-linecap="round"/><circle cx="9" cy="124" r="8" fill="${p.c1}" ${ST}/><circle cx="111" cy="124" r="8" fill="${p.c1}" ${ST}/>`;
    s += `<path d="M52 56 q8 -14 16 0 z" fill="${p.c2}" ${ST}/><path d="M22 124 Q16 60 60 54 Q104 60 98 124 Q60 138 22 124 Z" fill="${p.c1}" ${ST}/>`;
    s += `<path d="M30 118 Q26 70 54 60" fill="none" stroke="#fff" stroke-opacity=".3" stroke-width="5" stroke-linecap="round"/>`;
    s += `<circle cx="60" cy="96" r="23" fill="#efe3c2" ${ST}/>`;
    for (let i = 0; i < 12; i++) {
      const a = (i * Math.PI) / 6;
      s += `<path d="M${60 + Math.sin(a) * 19} ${96 - Math.cos(a) * 19} L${60 + Math.sin(a) * 22} ${96 - Math.cos(a) * 22}" stroke="${O}" stroke-width="1.600"/>`;
    }
    s += `<circle cx="51" cy="91" r="4.500" fill="${p.eye}" opacity=".5"/><circle cx="69" cy="91" r="4.500" fill="${p.eye}" opacity=".5"/><circle cx="51" cy="91" r="2.400" fill="${p.eye}" ${ST}/><circle cx="69" cy="91" r="2.400" fill="${p.eye}" ${ST}/>`;
    s += `<path d="M60 96 L60 80 M60 96 L72 104" stroke="${O}" stroke-width="2.600" stroke-linecap="round"/><path d="M52 108 l4 -3 l4 3 l4 -3 l4 3" fill="none" stroke="${O}" stroke-width="1.800"/>`;
    return s;
  }

  const HEROES = {
    lukas: { h: 1.02, bulk: 1.22, strong: true, cloth: '#c12a22', trim: '#5a2018', legs: '#3a3f4c', hair: '#5b3a22', glasses: true, emblem: 'cross', armor: true, weapon: 'halberd', cape: '#7a1712' },
    jan: { h: 1.06, bulk: 1.22, strong: true, skin: '#f8e6d8', cloth: '#35757a', trim: '#1f4245', legs: '#55594c', boots: '#4a3a2a', belly: true, bellyRx: 0.55, bellyRy: 0.3, hair: '#f0d264', hairStyle: 'short', glasses: 'rect', goatee: '#d6b54a', emblem: 'zip', weapon: 'mug' },
    felix: { h: 0.7, bulk: 0.9, cloth: '#2f7d4c', trim: '#5a3d24', legs: '#3b2e22', hair: '#e2551c', hairStyle: 'spiky', glasses: true, weapon: 'dagger', cape: '#1f5a36' },
    jason: { h: 1.08, bulk: 0.8, cloth: '#3a3470', trim: '#58e0c0', robe: true, hair: '#14141b', glow: '#58e0c0', emblem: 'rune', weapon: 'staff', tablet: true },
    brian: { h: 1.04, bulk: 1.16, strong: true, cloth: '#a8342b', trim: '#3b2616', legs: '#4a5a78', hair: '#7a4a25', beard: true, hat: '#6b4a2a', emblem: 'plaid', weapon: 'gun' },
  };
  const box = (top, inner) => `<svg class="fig" viewBox="-12 ${top} 144 ${158 - top}" aria-hidden="true">${inner}</svg>`;
  const humanTop = (p) => Math.max(-8, Math.round(150 - 86 * (p.h || 1) - 2 * (p.headR || 13) - 34));
  const TOPS = new Map([[beast, 52], [bird, 74], [ghost, 50], [wisps, 62], [shroom, 22], [golem, 40]]);
  // crop: nur im Kampf; in der Heldenwahl stehen alle auf gleich hoher Fläche
  // Gemalte Bilder (assets.js) haben Vorrang; die gezeichneten Figuren bleiben als Ersatz.
  // Eingebettete Bilder (data:…) einmal in kurze Blob-Adressen umwandeln: sonst wandern bei jedem
  // Neuzeichnen hunderte Kilobyte Text durch den HTML-Parser.
  const blobs = {};
  function file(key) {
    const src = typeof ArtFiles !== 'undefined' && ArtFiles[key];
    if (!src) return null;
    if (!src.startsWith('data:') || typeof Blob === 'undefined' || !URL.createObjectURL) return src;
    if (!blobs[key]) {
      try {
        const [head, b64] = src.split(',');
        const bin = atob(b64), bytes = new Uint8Array(bin.length);
        for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
        blobs[key] = URL.createObjectURL(new Blob([bytes], { type: head.slice(5).split(';')[0] }));
      } catch { blobs[key] = src; }
    }
    return blobs[key];
  }
  const FLOATY = new Set(['karaoke', 'scooter', 'mailflut']); // schwebende Wesen
  const img = (src, cls = '') => `<img class="fig painted ${cls}" src="${src}" alt="" draggable="false">`;
  const HERO_HEIGHT = { lukas: 305, jan: 312, felix: 250, jason: 315, brian: 305 };
  const heroHeight = (id) => HERO_HEIGHT[id];
  const hero = (id, crop) => file('hero_' + id) ? img(file('hero_' + id)) : box(crop ? humanTop(HEROES[id]) : -8, humanoid(HEROES[id]));

  // Gegner: [Zeichner, Parameter, Breite in px]
  const MONSTERS = {
    tourist: [humanoid, { h: 0.98, bulk: 1.1, cloth: '#6a5a44', trim: '#3a2a1a', hair: '#3a2a1e', beard: true, cheeks: true, weapon: 'sword', skin: '#e2b08a' }, 150],
    dart: [humanoid, { h: 0.62, bulk: 0.9, headR: 15, skin: '#7fae4f', cloth: '#5a3d2a', ears: 'goblin', eyes: '#ffe14a', weapon: 'dagger', fangs: true }, 130],
    taube: [bird, { c1: '#2b2d3d', c2: '#1a1b26', eye: '#ff5a3c' }, 118],
    karaoke: [ghost, { c1: '#9fd0e8', eye: '#7ff', lute: true }, 150],
    tuersteher: [humanoid, { h: 1.1, bulk: 1.75, headR: 15, strong: true, skin: '#8a9a6a', cloth: '#4a3a2a', trim: '#2a1c12', eyes: '#ffb03c', fangs: true, weapon: 'club' }, 190],
    ratte: [beast, { c1: '#75665a', c2: '#4a3f38', eye: '#ff4a3a' }, 112],
    koch: [humanoid, { h: 1.04, bulk: 1.5, strong: true, belly: true, cloth: '#e6dfcc', trim: '#8a2a1c', hair: '#2a1a12', beard: true, eyes: '#ff5a3c', weapon: 'club', skin: '#d8a07a' }, 185],
    wirt: [humanoid, { h: 1.2, bulk: 1.9, headR: 16, strong: true, belly: true, skin: '#c98f6a', cloth: '#e8dcc0', trim: '#5a2a1a', hair: '#2a1a12', beard: true, eyes: '#ff5a3c', weapon: 'mug', horns: '#d8d0b8' }, 230],
    kontrolleur: [humanoid, { h: 1.0, bulk: 1.05, cloth: '#3d4a36', trim: '#1e2619', hood: '#2a3526', eyes: '#ffd84a', weapon: 'sword', cape: '#232d1f', skin: '#c9a482' }, 150],
    scooter: [wisps, { c1: '#7fe8d0' }, 104],
    musiker: [shroom, { c1: '#a23a5e', eye: '#9df06a' }, 150],
    waschbaer: [beast, { c1: '#3a3f58', c2: '#22263a', eye: '#7fd0ff' }, 160],
    baer: [beast, { c1: '#6b4426', c2: '#432a16', eye: '#ffc04a' }, 215],
    hexe: [humanoid, { h: 0.98, bulk: 0.95, cloth: '#3c2450', trim: '#8fe06a', robe: true, hat: '#241433', hair: '#c8c8d0', hairStyle: 'long', skin: '#9ab87a', eyes: '#b8ff5a', weapon: 'staff', glow: '#8fe06a', fangs: true }, 185],
    polizist: [humanoid, { h: 1.12, bulk: 1.3, strong: true, cloth: '#23232d', trim: '#7a1c1c', armor: true, helmet: '#2c2c38', plume: '#a82020', eyes: '#ff4a3a', weapon: 'sword', shield: '#3a3a48', cape: '#5a1414' }, 190],
    kater: [beast, { c1: '#d9853a', c2: '#8a4a1c', eye: '#b8f04a', stripes: true, cat: true }, 280],
    wecker: [golem, { c1: '#b8863a', c2: '#7a5a24', eye: '#ff6a3a' }, 160],
    beamter: [humanoid, { h: 1.0, bulk: 1.0, cloth: '#3a2a4a', trim: '#d8b04a', robe: true, hair: '#b8b8c0', glasses: true, weapon: 'scroll', skin: '#d8c0a8', eyes: '#c9a0ff' }, 150],
    pendler: [humanoid, { h: 0.86, bulk: 0.88, cloth: '#6a4a3a', trim: '#3a2618', hood: '#5a3d2e', eyes: '#ffb84a', weapon: 'dagger', skin: '#d8b090' }, 128],
    mailflut: [wisps, { c1: '#f0e6c8', many: true }, 150],
    gargoyle: [humanoid, { h: 0.95, bulk: 1.35, headR: 14, strong: true, skin: '#7d8794', cloth: '#5b6470', trim: '#3a4048', legs: '#5b6470', boots: '#3a4048', horns: '#aab2bd', cape: '#4a525d', eyes: '#6ad8ff', fangs: true }, 165],
    inquisitor: [humanoid, { h: 1.16, bulk: 1.2, cloth: '#8a1c1c', trim: '#e2b64a', robe: true, hood: '#5a1010', armor: true, eyes: '#ffe14a', weapon: 'staff', glow: '#ff5a3c', cape: '#3a0a0a', skin: '#d8c0a8' }, 200],
    chef: [humanoid, { h: 1.14, bulk: 1.25, strong: true, cloth: '#5a1a3a', trim: '#e2b64a', armor: true, hair: '#1a1a22', beard: true, crown: '#e2b64a', eyes: '#ff5a5a', weapon: 'sword', cape: '#2a0c1c', skin: '#d8b8a0' }, 195],
    montag: [humanoid, { h: 1.28, bulk: 1.5, headR: 15, strong: true, cloth: '#1c1424', trim: '#f2a03c', robe: true, hood: '#120c18', skin: '#3a2a44', eyes: '#ffb03c', crown: '#f2a03c', weapon: 'staff', glow: '#ffb03c', cape: '#0c0810', horns: '#2a1c30' }, 250],
  };
  function monster(id) {
    const [fn, p, size] = MONSTERS[id];
    const h = Math.max(185, Math.min(370, Math.round(size * 1.5)));
    if (file('mon_' + id)) return { size, h, svg: img(file('mon_' + id), FLOATY.has(id) ? 'floaty' : '') };
    return { size, h, svg: box(fn === humanoid ? humanTop(p) : TOPS.get(fn), fn(p)) };
  }

  // ---------- Kulissen ----------
  function scene(act) {
    let s = '<svg viewBox="0 0 1600 900" preserveAspectRatio="xMidYMax slice" aria-hidden="true"><defs>';
    s += '<radialGradient id="glowWarm"><stop offset="0" stop-color="#ffb347" stop-opacity=".75"/><stop offset="1" stop-color="#ffb347" stop-opacity="0"/></radialGradient>';
    s += '<radialGradient id="glowMoon"><stop offset="0" stop-color="#cfe0ff" stop-opacity=".55"/><stop offset="1" stop-color="#cfe0ff" stop-opacity="0"/></radialGradient>';
    s += '<linearGradient id="sky0" x2="0" y2="1"><stop offset="0" stop-color="#1c110b"/><stop offset="1" stop-color="#0a0604"/></linearGradient>';
    s += '<linearGradient id="sky1" x2="0" y2="1"><stop offset="0" stop-color="#070b1d"/><stop offset=".55" stop-color="#27457c"/><stop offset="1" stop-color="#4a76a8"/></linearGradient>';
    s += '<linearGradient id="sky2" x2="0" y2="1"><stop offset="0" stop-color="#1a1030"/><stop offset=".45" stop-color="#6a2c4a"/><stop offset=".72" stop-color="#d9663c"/><stop offset=".8" stop-color="#f6b45e"/></linearGradient>';
    s += '<linearGradient id="floor" x2="0" y2="1"><stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".75"/></linearGradient></defs>';
    if (act === 0) { // Tavernenkeller
      s += '<rect width="1600" height="900" fill="url(#sky0)"/>';
      for (let y = 60; y < 640; y += 58) for (let x = (y / 58) % 2 ? -60 : 0; x < 1600; x += 120) s += `<rect x="${x}" y="${y}" width="114" height="52" rx="4" fill="#3a2518" opacity="${0.22 + ((x * 7 + y * 3) % 5) * 0.03}"/>`;
      for (const x of [150, 650, 1150]) s += `<path d="M${x} 680 V330 Q${x + 150} 150 ${x + 300} 330 V680 Z" fill="#070403"/><path d="M${x} 680 V330 Q${x + 150} 150 ${x + 300} 330 V680" fill="none" stroke="#5a3d28" stroke-width="18"/>`;
      for (const [x, k] of [[60, 1], [1390, 1], [820, 0.7]]) {
        s += `<g transform="translate(${x} ${690 - 150 * k}) scale(${k})"><rect width="150" height="150" rx="34" fill="#4a2c17" stroke="#1a0e07" stroke-width="5"/><rect y="24" width="150" height="13" fill="#262019"/><rect y="113" width="150" height="13" fill="#262019"/><path d="M38 0v150M75 0v150M112 0v150" stroke="#2c190c" stroke-width="3"/></g>`;
      }
      for (const x of [520, 1080]) s += `<circle cx="${x}" cy="330" r="330" fill="url(#glowWarm)" opacity=".5"/><rect x="${x - 5}" y="345" width="10" height="56" fill="#2a1a10"/><path class="flick" d="M${x} 290 q24 30 10 54 a14 14 0 0 1 -24 0 q-10 -22 14 -54 z" fill="#ffb347"/><path d="M${x} 318 q9 13 4 22 a6 6 0 0 1 -9 0 q-3 -9 5 -22 z" fill="#fff2b0"/>`;
      s += '<path d="M0 680 H1600 V900 H0 Z" fill="#2c1b11"/>';
      for (let i = 0; i < 9; i++) s += `<path d="M${-200 + i * 250} 900 L${500 + i * 75} 680" stroke="#150c07" stroke-width="3"/>`;
    } else if (act === 1) { // Nachtwald
      s += '<rect width="1600" height="900" fill="url(#sky1)"/>';
      for (let i = 0; i < 70; i++) s += `<circle cx="${(i * 397) % 1600}" cy="${(i * 211) % 420}" r="${1 + (i % 3) * 0.6}" fill="#fff" opacity="${0.3 + (i % 4) * 0.15}"/>`;
      s += '<circle cx="780" cy="350" r="380" fill="url(#glowMoon)"/><circle cx="780" cy="350" r="84" fill="#f2efd8"/><circle cx="756" cy="330" r="14" fill="#d8d4b8"/><circle cx="806" cy="376" r="9" fill="#d8d4b8"/>';
      const trees = (n, base, hgt, col, off) => {
        for (let i = 0; i < n; i++) {
          const x = off + (i * 1700) / n, hh = hgt * (0.75 + ((i * 37) % 10) / 20), w = hh * 0.34;
          s += `<path d="M${x} ${base - hh} l${w} ${hh * 0.42} h-${w * 0.45} l${w * 0.7} ${hh * 0.34} h-${w * 0.5} l${w * 0.6} ${hh * 0.24} h-${w * 2.700} l${w * 0.6} -${hh * 0.24} h-${w * 0.5} l${w * 0.7} -${hh * 0.34} h-${w * 0.45} z" fill="${col}"/>`;
        }
      };
      trees(22, 700, 300, '#1a2f5c', -30);
      s += '<ellipse cx="800" cy="690" rx="900" ry="70" fill="#9fc0e8" opacity=".07"/>';
      trees(11, 720, 400, '#0f1d3c', 20);
      trees(1, 770, 640, '#070e1e', 30);
      trees(1, 770, 700, '#070e1e', 1560);
      s += '<path d="M0 690 Q400 660 800 688 T1600 680 V900 H0 Z" fill="#12261f"/>';
    } else { // Zitadelle des Morgens
      s += '<rect width="1600" height="900" fill="url(#sky2)"/><circle cx="800" cy="690" r="520" fill="url(#glowWarm)"/><circle cx="800" cy="700" r="150" fill="#ffe3a0"/>';
      s += '<path d="M0 690 L180 470 L330 610 L520 420 L700 690 Z M900 690 L1090 440 L1260 600 L1430 480 L1600 640 V690 Z" fill="#4a2440" opacity=".8"/>';
      const tower = (x, w, hh) => {
        s += `<rect x="${x}" y="${690 - hh}" width="${w}" height="${hh}" fill="#170d1c"/><path d="M${x - 10} ${690 - hh} L${x + w / 2} ${690 - hh - w * 1.100} L${x + w + 10} ${690 - hh} Z" fill="#170d1c"/>`;
        s += `<rect x="${x + w / 2 - 7}" y="${690 - hh * 0.75}" width="14" height="30" rx="7" fill="#ffc86a"/>`;
      };
      tower(160, 90, 380); tower(330, 70, 250); tower(1180, 70, 270); tower(1340, 100, 420);
      s += '<path d="M250 690 V520 h40 v-26 h40 v26 h40 v-26 h40 v26 h40 V690 Z M1040 690 V540 h40 v-26 h40 v26 h40 v-26 h40 v26 h40 V690 Z" fill="#170d1c"/>';
      s += '<path d="M0 690 H1600 V900 H0 Z" fill="#2a1a2a"/>';
      for (let i = 0; i < 9; i++) s += `<path d="M${-200 + i * 250} 900 L${500 + i * 75} 690" stroke="#140b16" stroke-width="3"/>`;
      s += '<path d="M0 760 H1600 M0 830 H1600" stroke="#140b16" stroke-width="3"/>';
    }
    return s + '<rect y="640" width="1600" height="260" fill="url(#floor)"/></svg>';
  }

  // ---------- Symbole der Reisekarte: mehrfarbig, mit Tuschekontur ----------
  const MAP_ICONS = {
    fight: '<path d="M11 17 L6 4 L19 11 Z M37 17 L42 4 L29 11 Z" fill="#efe2c4"/><circle cx="24" cy="27" r="16" fill="#c0442f"/><circle cx="18" cy="26" r="3.200" fill="#fff"/><circle cx="30" cy="26" r="3.200" fill="#fff"/><path d="M12 19 l9 4 M36 19 l-9 4" fill="none"/><path d="M15 33 h18 l-3 6 l-3 -5 l-3 5 l-3 -5 l-3 5 z" fill="#fff"/>',
    elite: '<path d="M24 1 q7 6 3 12 q-3 -1 -3 -5 q-4 3 -3 7 q-6 -6 3 -14 z" fill="#ff8a2a"/><path d="M11 20 Q2 12 6 2 Q10 10 19 12 Z M37 20 Q46 12 42 2 Q38 10 29 12 Z" fill="#efe2c4"/><circle cx="24" cy="29" r="16" fill="#7a3fa0"/><circle cx="18" cy="28" r="3.400" fill="#ffd84a"/><circle cx="30" cy="28" r="3.400" fill="#ffd84a"/><path d="M12 21 l9 4 M36 21 l-9 4" fill="none"/><path d="M15 35 h18 l-3 6 l-3 -5 l-3 5 l-3 -5 l-3 5 z" fill="#fff"/>',
    boss: '<path d="M10 15 L7 2 l9 7 l8 -9 l8 9 l9 -7 l-3 13 z" fill="#f2b21d"/><path d="M24 13 a15 13 0 0 1 15 13 c0 5 -2 8 -5 10 v6 h-20 v-6 c-3 -2 -5 -5 -5 -10 a15 13 0 0 1 15 -13 z" fill="#f3ead2"/><ellipse cx="17.500" cy="26" rx="4" ry="5" fill="#17100b"/><ellipse cx="30.500" cy="26" rx="4" ry="5" fill="#17100b"/><path d="M24 30 l2.500 5 h-5 z" fill="#17100b"/><path d="M19 37 v5 M24 37 v5 M29 37 v5" fill="none"/>',
    rest: '<path d="M24 3 c3 8 13 11 13 21 a13 13 0 0 1 -26 0 c0 -6 4 -8 5 -14 c3 2 5 5 5 8 c3 -4 4 -9 3 -15 z" fill="#ff7a2a"/><path d="M24 20 c2 4 7 5 7 10 a7 7 0 0 1 -14 0 c0 -3 3 -5 7 -10 z" fill="#ffd84a"/><path d="M6 44 l34 -9 l2 6 l-34 9 z M42 44 l-34 -9 l-2 6 l34 9 z" fill="#8a5a2e"/>',
    shop: '<path d="M17 14 q7 4 14 0 l3 -9 q-5 3 -10 0 q-5 3 -10 0 z" fill="#c9a05a"/><path d="M17 14 q-12 9 -10 22 q1 9 17 9 q16 0 17 -9 q2 -13 -10 -22 q-7 4 -14 0 z" fill="#d9b06a"/><circle cx="24" cy="30" r="8" fill="#f2c21d"/><path d="M24 25 v10 M21 28 h5 a2 2 0 0 1 0 4 h-4" fill="none"/>',
    treasure: '<path d="M5 23 a9 11 0 0 1 9 -11 h20 a9 11 0 0 1 9 11 v2 H5 z" fill="#8a5a2e"/><rect x="5" y="25" width="38" height="17" fill="#a56a35"/><rect x="19" y="12" width="10" height="30" fill="#f2c21d"/><circle cx="24" cy="27" r="4" fill="#efe2c4"/>',
    event: '<path d="M14 16 a10 10 0 1 1 15 9 q-3 2 -3 6 h-7 q0 -7 5 -10 a3.500 3.500 0 1 0 -4 -5 z" fill="#f2c21d"/><circle cx="22.500" cy="39" r="4.500" fill="#f2c21d"/>',
  };
  const mapIcon = (type) => `<svg class="mapic" viewBox="-2 -2 52 52" stroke="#17100b" stroke-width="2.800" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true">${MAP_ICONS[type]}</svg>`;
  const potionIcon = (color) => `<svg class="mapic" viewBox="0 0 24 24" stroke="#17100b" stroke-width="1.600" stroke-linejoin="round" aria-hidden="true"><path d="M9.500 2.500 h5 v2 h-1 v4 l4.300 7.600 A3 3 0 0 1 15.200 20.500 h-6.400 A3 3 0 0 1 6.200 16.100 L10.500 8.500 v-4 h-1 z" fill="#efe9dc"/><path d="M8.300 13.500 h7.400 l1.600 2.800 a2.200 2.200 0 0 1 -1.900 3.300 h-6.800 a2.200 2.200 0 0 1 -1.900 -3.300 z" fill="${color}"/><rect x="9" y="1.500" width="6" height="2.200" rx="0.6" fill="#a56a35"/></svg>`;

  return { icon, mapIcon, potionIcon, hero, heroHeight, monster, scene, file };
})();
