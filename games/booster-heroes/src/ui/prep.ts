import { CARD_IDS, HEROES, HERO_IDS, PACKS, RARITY_NAME, cardName, cardRarity, type CardId, type HeroId } from '../data/cards';
import { BALANCE } from '../data/balance';
import { CHAPTERS, chapterDef } from '../data/chapters';
import { RARITY_COLOR } from '../data/config';
import { ENEMIES, ENEMY_IDS } from '../data/enemies';
import { QUESTS } from '../data/quests';
import { REROLL_GEM_COST, SHOP_UPGRADES } from '../data/shop';
import { BRANCH_NAME, SKILLS, type Branch, type SkillDef } from '../data/skills';
import { buySkill, computeMods, foundHeroes, heroLevel, heroLevelMult, missingRequirements, nextHeroCost, nextSkillCost, shopLevel, shopUpgradeCost, skillLevel, skillState, upgradeHero, upgradeShop, type MetaState } from '../systems/meta';
import { questValue } from '../systems/quests';
import { buyOffer, ensureSlots, freeRerolls, rerollOffers, resetPurchases, slotBreakdown, slotCount, type Offer } from '../systems/shop';
import type { RunState } from '../systems/state';
import { formatNumber } from '../util/format';
import { mulberry32 } from '../util/rng';

export interface PrepApi {
  meta(): MetaState;
  run(): RunState;
  iconUrl(key: string): string;
  /** Vorbereitung beendet, Schlacht beginnt */
  battle(): void;
  /** Ansicht schliessen (nur im Anzeige-Modus waehrend der Schlacht) */
  close(): void;
  changeChapter(ch: number): void;
  save(): void;
  wipe(): void;
  settingsChanged(): void;
  sfx(kind: 'buy' | 'deny' | 'click'): void;
}

type Tab = 'upgrade' | 'troops' | 'collection' | 'bestiary' | 'quests' | 'options';
const TAB_NAME: Record<Tab, string> = { upgrade: 'UPGRADE', troops: 'TRUPPEN+SHOP', collection: 'SAMMLUNG', bestiary: 'BESTIARY', quests: 'QUESTS', options: 'OPTIONEN' };

/** Skill-Icon: freigeschaltete Karte, heldenspezifischer Ast, Gebaeude oder Werte-Symbol. */
function skillIcon(s: SkillDef): string {
  if (s.unlocks) return s.unlocks in HEROES ? s.unlocks : 'spell_' + s.unlocks;
  const hero: Record<string, string> = { sq_: 'squire', bb_: 'barbarian', ar_: 'archer', mk_: 'monk', kn_: 'knight', py_: 'pyromancer' };
  for (const k of Object.keys(hero)) if (s.id.startsWith(k)) return hero[k];
  if (s.id.startsWith('b_')) return s.id;
  const stat: Record<string, string> = {
    heroHp: 'ic_heart', towerHp: 'ic_tower', heroDmg: 'ic_sword', cursorDmg: 'ic_cursor', heroSpeed: 'ic_clock', cursorSpeed: 'ic_clock', spellCd: 'ic_clock',
    heroRange: 'ic_range', cursorRadius: 'ic_range', towerResist: 'ic_shield', towerBlock: 'ic_shield', aegis: 'ic_shield', startCoins: 'ic_coin',
    masteryGain: 'ic_mastery', packHits: 'ic_pack', spellPower: 'ic_book', spellStart: 'ic_book', frenzy: 'ic_bolt'
  };
  return stat[s.stat ?? ''] ?? 'ic_book';
}

/* ---- Auto-Layout des Skill-Baums: Aeste um eine Mitte (Turm), Tiefe = Spalte ---- */
const CELL = 74;
const ANCHOR: Record<Branch, { x: number; y: number }> = { units: { x: 40, y: 50 }, heroes: { x: 660, y: 50 }, cursor: { x: 40, y: 520 }, coins: { x: 400, y: 480 }, spells: { x: 1000, y: 380 } };
const HUB = { x: 560, y: 330 };
function layout(): Record<string, { x: number; y: number }> {
  const pos: Record<string, { x: number; y: number }> = {}, depth: Record<string, number> = {}, rows: Record<string, number> = {};
  const byId = Object.fromEntries(SKILLS.map(s => [s.id, s]));
  const dep = (s: SkillDef): number => depth[s.id] ?? (depth[s.id] = 1 + Math.max(-1, ...(s.requires ?? []).filter(r => byId[r].branch === s.branch).map(r => dep(byId[r]))));
  const perDepth: Record<string, number> = {};
  for (const s of SKILLS) {
    const d = dep(s), key = s.branch + ':' + d, r = perDepth[key] = (perDepth[key] ?? -1) + 1; rows[s.id] = r;
    const a = ANCHOR[s.branch]; pos[s.id] = { x: a.x + d * CELL, y: a.y + r * CELL };
  }
  return pos;
}
const POS = layout();

/** Vorbereitungs-Bildschirm vor der Schlacht (Shop links, Upgrade-Baum rechts) und Ansicht waehrend der Schlacht. */
export class Prep {
  private el = document.getElementById('menu')!;
  private tab: Tab = 'upgrade';
  isOpen = false;
  mode: 'prep' | 'view' = 'prep';
  closedAt = 0;
  private tipEl!: HTMLElement;
  private graphScroll = { x: 0, y: 0 };

  constructor(private api: PrepApi) {
    window.addEventListener('keydown', e => { if (this.isOpen && this.mode === 'view' && (e.key === 'Escape' || e.key === 'm' || e.key === 'M')) { e.preventDefault(); this.hide(); } });
  }

  showPrep(): void { this.mode = 'prep'; this.open(); }
  showView(): void { this.mode = 'view'; this.open(); }
  private open(): void { this.isOpen = true; this.el.classList.add('on'); this.render(); }
  hide(): void { this.isOpen = false; this.closedAt = performance.now(); this.el.classList.remove('on'); this.api.close(); }
  refresh(): void { if (this.isOpen) this.render(); }

  private icon(key: string, w = 32): string { return `<img src="${this.api.iconUrl(key)}" width="${w}" height="${w}" style="image-rendering:pixelated">`; }

  render(): void {
    const m = this.api.meta(), ch = chapterDef(m.chapter), prep = this.mode === 'prep';
    const tabs = (Object.keys(TAB_NAME) as Tab[]).map(t => `<button data-tab="${t}" class="${t === this.tab ? 'on' : ''}">${TAB_NAME[t]}</button>`).join('') + '<button disabled title="Phase 2">RELICS</button>';
    this.el.innerHTML = `<div class="app">
      <div class="chap"><div class="arrows"><button data-ch="1" ${m.chapter >= Math.min(m.cleared + 1, CHAPTERS.length) || !prep ? 'disabled' : ''}>▲</button><button data-ch="-1" ${m.chapter <= 1 || !prep ? 'disabled' : ''}>▼</button></div>
        <div><small>KAPITEL ${ch.id}</small><b>${ch.name.toUpperCase()}</b></div></div>
      <div class="tabs">${tabs}<span class="res"><span>${formatNumber(m.mastery)}${this.icon('ic_mastery', 16)}</span><span>${formatNumber(m.gems)}${this.icon('ic_gem', 16)}</span></span></div>
      <div class="shop">${this.shop(prep)}</div>
      <div class="main">${this.body()}${prep ? '<button class="battle gold" id="go">KAMPF!</button>' : '<button class="back" id="back">ZURÜCK [ESC]</button>'}</div>
      <div class="tip" id="tip"></div></div>`;
    this.tipEl = this.el.querySelector<HTMLElement>('#tip')!;
    this.bind();
  }

  /* ---------- Shop ---------- */
  private offerArt(o: Offer): string {
    if (o.kind === 'hero') return this.icon(o.hero!, 48);
    return this.icon((o.kind === 'box' ? 'box_' : 'pack_') + o.pack, 48);
  }
  private offerLabel(o: Offer): string {
    if (o.kind === 'hero') return HEROES[o.hero!].name;
    return `${PACKS[o.pack!].name}${o.qty > 1 ? ` ×${o.qty}` : ''}${o.gems ? `<br>+${o.gems} Gems` : ''}`;
  }
  private shop(prep: boolean): string {
    const m = this.api.meta(), inc = m.income + Math.round(computeMods(m).startCoins);
    const tiles = m.offers.map((o, i) => {
      const can = prep && !o.sold && m.coins >= o.price;
      return `<button class="tile ${o.kind === 'hero' ? 'hero' : ''} ${o.sold ? 'sold' : ''} ${o.discounted ? 'disc' : ''} ${!can && !o.sold ? 'no' : ''}" data-offer="${i}" ${prep ? '' : 'disabled'}>
        <div class="price">${o.price} ${this.icon('ic_coin', 12)}</div><div class="art">${this.offerArt(o)}</div><div class="lbl">${this.offerLabel(o)}</div></button>`;
    }).join('');
    const fr = freeRerolls(m), cost = fr > 0 ? `FREI (${fr})` : `${REROLL_GEM_COST} ${this.icon('ic_gem', 12)}`;
    const empty = m.offers.some(o => o.sold) || m.bag.length > 0;
    const sb = slotBreakdown(m);
    return `<div class="shophead"><span>SHOP</span><span>${m.coins}/${inc} ${this.icon('ic_coin', 14)}</span></div>
      <small style="margin-bottom:6px">${slotCount(m)} Slots (Basis ${sb.base}, Einkommen +${sb.income}, Skill +${sb.skill}). Mehr Slots: Skill-Baum, Ast Zauber+Shop.</small>
      <div class="tiles">${tiles}</div>
      <small style="margin-top:8px">${prep ? `Im Beutel: ${m.bag.length}. Gekaufte Packs liegen im Kampf auf dem Feld und werden durch Anklicken geöffnet. Nicht geöffnete Packs sind verloren.` : 'Der Shop ist nur vor der Schlacht offen.'}</small>
      <div class="foot"><button id="reset" ${prep && empty ? '' : 'disabled'}>RESET</button><button class="gold" id="reroll" ${prep && (fr > 0 || m.gems >= REROLL_GEM_COST) ? '' : 'disabled'}>REROLL ${cost}</button></div>`;
  }

  /* ---------- Tabs ---------- */
  private body(): string {
    switch (this.tab) {
      case 'upgrade': return this.upgrade();
      case 'troops': return this.troops();
      case 'collection': return this.collection();
      case 'bestiary': return this.bestiary();
      case 'quests': return this.quests();
      default: return this.options();
    }
  }

  private upgrade(): string {
    const m = this.api.meta();
    let maxX = 0, maxY = 0; const nodes: string[] = [], lines: string[] = [];
    const color = (a: string, b?: string) => (skillLevel(m, a) > 0 && (!b || skillLevel(m, b) > 0) ? '#3a8a4a' : '#3a2f5a');
    const centre = (id: string) => ({ x: POS[id].x + 26, y: POS[id].y + 26 });
    for (const s of SKILLS) {
      const p = POS[s.id]; maxX = Math.max(maxX, p.x + 80); maxY = Math.max(maxY, p.y + 80);
      const c = centre(s.id);
      for (const r of s.requires ?? []) { const q = centre(r); lines.push(`<line x1="${q.x}" y1="${q.y}" x2="${c.x}" y2="${c.y}" stroke="${color(r, s.id)}" stroke-width="3"/>`); }
    }
    for (const s of SKILLS) {
      const st = skillState(m, s.id), lvl = skillLevel(m, s.id), p = POS[s.id];
      nodes.push(`<button class="node ${st}" data-skill="${s.id}" style="left:${p.x}px;top:${p.y}px">${this.icon(skillIcon(s))}${s.max > 1 || lvl ? `<span class="lv">${lvl}/${s.max}</span>` : ''}</button>`);
    }
    return `<div class="graph" id="graph"><div style="position:relative;width:${maxX + 40}px;height:${maxY + 40}px">
      <svg width="${maxX + 40}" height="${maxY + 40}">${lines.join('')}</svg>
      <div class="hub" style="left:${HUB.x}px;top:${HUB.y}px">${this.icon('ic_tower', 36)}</div>
      ${(Object.keys(ANCHOR) as Branch[]).map(b => `<small style="position:absolute;left:${ANCHOR[b].x}px;top:${ANCHOR[b].y - 22}px;color:#8f84b3">${BRANCH_NAME[b]}</small>`).join('')}
      ${nodes.join('')}</div></div>`;
  }

  /** Truppen-Upgrades und Shop-Upgrades kosten Gems (dauerhaft). */
  private troops(): string {
    const m = this.api.meta(), prep = this.mode === 'prep', found = foundHeroes(m);
    const heroRows = HERO_IDS.map((id: HeroId) => {
      const d = HEROES[id];
      if (!m.cards[id].found) return `<div class="row" style="opacity:.4">${this.icon(id)}<div class="t">???<br><small>Noch nicht gezogen</small></div></div>`;
      const lvl = heroLevel(m, id), maxed = lvl >= BALANCE.heroMaxLevel, cost = nextHeroCost(m, id);
      return `<div class="row">${this.icon(id)}<div class="t"><span style="color:${RARITY_COLOR[d.rarity]}">${d.name}</span> Stufe ${lvl}/${BALANCE.heroMaxLevel}<br><small>${d.role} · jetzt +${Math.round((heroLevelMult(m, id) - 1) * 100)}% HP und Schaden</small></div>
        <button data-hero="${id}" ${maxed || !prep || m.gems < cost ? 'disabled' : ''}>${maxed ? 'MAX' : cost + ' ◆'}</button></div>`;
    }).join('');
    const shopRows = SHOP_UPGRADES.map(u => {
      const lvl = shopLevel(m, u.id), maxed = lvl >= u.max, cost = shopUpgradeCost(m, u.id);
      return `<div class="row">${this.icon('ic_coin')}<div class="t">${u.name} Stufe ${lvl}/${u.max}<br><small>${u.desc}</small></div><button data-shopup="${u.id}" ${maxed || !prep || m.gems < cost ? 'disabled' : ''}>${maxed ? 'MAX' : cost + ' ◆'}</button></div>`;
    }).join('');
    return `<div class="scroll"><h2>Shop-Upgrades (Gems ◆, dauerhaft)</h2>${shopRows}<h2>Truppen-Upgrades: +${Math.round(BALANCE.heroLevelBonus * 100)}% HP und Schaden je Stufe ${found.length ? '' : '(erst Helden ziehen)'}</h2>${heroRows}</div>`;
  }

  private collection(): string {
    const m = this.api.meta();
    const card = (id: CardId) => {
      const r = m.cards[id], rar = cardRarity(id), key = id in HEROES ? id : 'spell_' + id;
      return `<div class="card ${r.found ? '' : 'unk'}" style="--rc:${RARITY_COLOR[rar]}">${this.icon(key, 48)}<div>${r.found ? cardName(id) : '???'}</div><small style="color:${RARITY_COLOR[rar]}">${RARITY_NAME[rar]}</small>${r.found ? `<br><small>${id in HEROES ? HEROES[id as HeroId].role : 'Zauber'} ×${r.pulls}</small>` : ''}${r.foil ? '<br><small class="foil">FOIL</small>' : ''}</div>`;
    };
    return `<div class="scroll"><h2>Karten ${CARD_IDS.filter(id => m.cards[id].found).length}/${CARD_IDS.length} · Foil-Karten sind markiert</h2><div class="grid">${CARD_IDS.map(card).join('')}</div></div>`;
  }

  private bestiary(): string {
    const m = this.api.meta();
    const cells = ENEMY_IDS.map(id => { const b = m.bestiary[id], d = ENEMIES[id]; return `<div class="card ${b.seen ? '' : 'unk'}">${this.icon(id, 48)}<div>${b.seen ? d.name : '???'}</div><small>${b.seen ? 'besiegt: ' + b.kills : ''}</small></div>`; }).join('');
    return `<div class="scroll"><h2>Monster</h2><div class="grid">${cells}</div></div>`;
  }

  private quests(): string {
    const m = this.api.meta(), run = this.mode === 'view' ? this.api.run() : null;
    const rows = QUESTS.map(q => {
      const v = Math.min(q.target, questValue(m, run, q.metric)), done = !!m.questsDone[q.id];
      return `<div class="row ${done ? 'done' : ''}"><div class="t">${q.name}<br><small>${formatNumber(v)}/${formatNumber(q.target)}</small></div><div>+${q.income} Einkommen${q.gems ? `, +${q.gems} ◆` : ''}</div></div>`;
    }).join('');
    return `<div class="scroll"><h2>Quests laufen über alle Schlachten. Erfüllte Quests erhöhen dauerhaft dein Einkommen (Coins im Shop).</h2>${rows}</div>`;
  }

  private options(): string {
    const m = this.api.meta();
    return `<div class="scroll"><div class="row"><div class="t">Sound</div><button data-opt="sound">${m.settings.sound ? 'AN' : 'AUS'}</button></div>
      <div class="row"><div class="t">Speichern (automatisch alle 30 Sek.)</div><button data-opt="save">JETZT</button></div>
      <div class="row"><div class="t">Spielstand löschen</div><button data-opt="wipe">LÖSCHEN</button></div>
      <h2>Tasten: 1-6 Zauber, Klick = Cursor-Angriff und Packs öffnen, M = Ansicht, D = Debug, Leertaste = nach der Schlacht zurück</h2></div>`;
  }

  /* ---------- Events ---------- */
  private tipFor(id: string): string {
    const m = this.api.meta(), s = SKILLS.find(x => x.id === id)!, st = skillState(m, id), lvl = skillLevel(m, id);
    const need = st === 'locked' ? `<small style="color:#ff8a8a">braucht: ${missingRequirements(m, id).join(', ')}</small>` : '';
    const cost = st === 'bought' ? 'GEKAUFT' : `Kosten: ${formatNumber(nextSkillCost(m, id))} Mastery`;
    return `<b>${s.name}</b> ${s.hero ? `<small>${s.hero}</small>` : ''}<small>${s.desc}</small><small>Stufe ${lvl}/${s.max} · ${cost}</small>${need}`;
  }

  private bind(): void {
    const q = <T extends HTMLElement>(sel: string) => this.el.querySelectorAll<T>(sel);
    q('[data-tab]').forEach(b => b.onclick = () => { this.tab = b.dataset.tab as Tab; this.render(); });
    q('[data-ch]').forEach(b => b.onclick = () => { const m = this.api.meta(); const n = m.chapter + +b.dataset.ch!; this.api.sfx('click'); this.api.changeChapter(n); });
    q('[data-offer]').forEach(b => b.onclick = () => { const m = this.api.meta(); if (buyOffer(m, +b.dataset.offer!)) { this.api.sfx('buy'); this.api.save(); } else this.api.sfx('deny'); this.render(); });
    const reset = this.el.querySelector<HTMLElement>('#reset'); if (reset) reset.onclick = () => { resetPurchases(this.api.meta()); this.api.sfx('click'); this.api.save(); this.render(); };
    const rr = this.el.querySelector<HTMLElement>('#reroll'); if (rr) rr.onclick = () => { if (rerollOffers(this.api.meta(), mulberry32((Math.random() * 2 ** 32) >>> 0))) { this.api.sfx('click'); this.api.save(); } this.render(); };
    const go = this.el.querySelector<HTMLElement>('#go'); if (go) go.onclick = () => { this.hide(); this.api.battle(); };
    const back = this.el.querySelector<HTMLElement>('#back'); if (back) back.onclick = () => this.hide();
    q('[data-hero]').forEach(b => b.onclick = () => { if (upgradeHero(this.api.meta(), b.dataset.hero as HeroId)) { this.api.sfx('buy'); this.api.save(); } this.render(); });
    q('[data-shopup]').forEach(b => b.onclick = () => { if (upgradeShop(this.api.meta(), b.dataset.shopup!)) { this.api.sfx('buy'); this.api.save(); } this.render(); });
    q('[data-opt]').forEach(b => b.onclick = () => {
      const m = this.api.meta(), o = b.dataset.opt;
      if (o === 'sound') m.settings.sound = !m.settings.sound; else if (o === 'save') this.api.save(); else if (o === 'wipe' && confirm('Wirklich den gesamten Spielstand löschen?')) this.api.wipe();
      this.api.settingsChanged(); this.render();
    });
    // Skill-Baum: kaufen, Tooltip, Ziehen zum Verschieben
    q('[data-skill]').forEach(b => {
      b.onclick = () => { const id = b.dataset.skill!, g = this.el.querySelector<HTMLElement>('#graph'); if (g) this.graphScroll = { x: g.scrollLeft, y: g.scrollTop }; const def = SKILLS.find(x => x.id === id)!; if (buySkill(this.api.meta(), id)) { if (def.stat === 'startCoins' && this.mode === 'prep') this.api.meta().coins += def.per ?? 0; if (def.stat === 'shopSlots' && this.mode === 'prep') ensureSlots(this.api.meta(), mulberry32((Math.random() * 2 ** 32) >>> 0)); this.api.sfx('buy'); this.api.save(); } else this.api.sfx('deny'); this.render(); };
      b.onmouseenter = e => { this.tipEl.innerHTML = this.tipFor(b.dataset.skill!); this.tipEl.style.display = 'block'; this.moveTip(e as MouseEvent); };
      b.onmousemove = e => this.moveTip(e as MouseEvent);
      b.onmouseleave = () => { this.tipEl.style.display = 'none'; };
    });
    const g = this.el.querySelector<HTMLElement>('#graph');
    if (g) {
      g.scrollLeft = this.graphScroll.x; g.scrollTop = this.graphScroll.y;
      let sx = 0, sy = 0, ox = 0, oy = 0, down = false;
      g.onpointerdown = e => { if ((e.target as HTMLElement).closest('.node')) return; down = true; sx = e.clientX; sy = e.clientY; ox = g.scrollLeft; oy = g.scrollTop; g.classList.add('drag'); g.setPointerCapture(e.pointerId); };
      g.onpointermove = e => { if (!down) return; g.scrollLeft = ox - (e.clientX - sx); g.scrollTop = oy - (e.clientY - sy); };
      g.onpointerup = () => { down = false; g.classList.remove('drag'); this.graphScroll = { x: g.scrollLeft, y: g.scrollTop }; };
    }
  }

  private moveTip(e: MouseEvent): void { this.tipEl.style.left = Math.min(window.innerWidth - 280, e.clientX + 16) + 'px'; this.tipEl.style.top = Math.min(window.innerHeight - 140, e.clientY + 16) + 'px'; }
}
export { chapterDef };
