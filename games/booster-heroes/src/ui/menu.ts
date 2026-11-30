import { CARD_IDS, HEROES, HERO_IDS, PACKS, RARITY_NAME, SPELLS, cardName, cardRarity, type CardId, type HeroId } from '../data/cards';
import { BALANCE } from '../data/balance';
import { CHAPTERS } from '../data/chapters';
import { RARITY_COLOR } from '../data/config';
import { ENEMIES, ENEMY_IDS } from '../data/enemies';
import { QUESTS } from '../data/quests';
import { BRANCH_NAME, SKILLS, type Branch } from '../data/skills';
import { buySkill, foundHeroes, heroLevel, heroLevelMult, missingRequirements, nextHeroCost, nextSkillCost, skillLevel, skillState, upgradeHero, type MetaState } from '../systems/meta';
import { questValue } from '../systems/quests';
import type { RunState } from '../systems/state';
import { formatNumber } from '../util/format';

export interface MenuApi {
  meta(): MetaState;
  run(): RunState;
  iconUrl(key: string): string;
  inPrep(): boolean;
  close(): void;
  startChapter(ch: number): void;
  save(): void;
  wipe(): void;
  settingsChanged(): void;
}

type Tab = 'troops' | 'skills' | 'collection' | 'quests' | 'chapters' | 'options';
const TAB_NAME: Record<Tab, string> = { troops: 'TRUPPEN', skills: 'SKILL-BAUM', collection: 'SAMMLUNG', quests: 'QUESTS', chapters: 'KAPITEL', options: 'OPTIONEN' };

/** DOM-Menü (Skill-Baum, Sammlung, Quests, Kapitel, Optionen) über dem Spiel. */
export class Menu {
  private el = document.getElementById('menu')!;
  private tab: Tab = 'troops';
  private branch: Branch = 'units';
  isOpen = false;
  closedAt = 0;

  constructor(private api: MenuApi) {
    window.addEventListener('keydown', e => { if (this.isOpen && (e.key === 'Escape' || e.key === 'm' || e.key === 'M')) { e.preventDefault(); this.close(); } });
  }

  open(tab?: Tab): void { if (tab) this.tab = tab; this.isOpen = true; this.el.classList.add('on'); this.render(); }
  close(): void { this.isOpen = false; this.closedAt = performance.now(); this.el.classList.remove('on'); this.api.close(); }

  render(): void {
    const m = this.api.meta();
    const tabs = (Object.keys(TAB_NAME) as Tab[]).map(t => `<button data-tab="${t}" class="${t === this.tab ? 'on' : ''}">${TAB_NAME[t]}</button>`).join('');
    this.el.innerHTML = `<div class="wrap"><h1>PACK LEGENDS <span class="sp"></span><span style="color:#ffd24a">COINS ${formatNumber(m.coins)}</span><span class="mast">MASTERY ${formatNumber(m.mastery)}</span><button id="mclose">ZURÜCK [ESC]</button></h1><div class="tabs">${tabs}</div><div id="mbody">${this.body()}</div></div>`;
    this.el.querySelectorAll<HTMLElement>('[data-tab]').forEach(b => b.onclick = () => { this.tab = b.dataset.tab as Tab; this.render(); });
    this.el.querySelector<HTMLElement>('#mclose')!.onclick = () => this.close();
    this.bind();
  }

  private body(): string {
    switch (this.tab) {
      case 'troops': return this.troops();
      case 'skills': return this.skills();
      case 'collection': return this.collection();
      case 'quests': return this.quests();
      case 'chapters': return this.chapters();
      default: return this.options();
    }
  }

  /** Truppen-Upgrades: dauerhaft, mit Coins, nur in der Vorbereitung kaufbar. */
  private troops(): string {
    const m = this.api.meta(), prep = this.api.inPrep(), found = foundHeroes(m);
    const rows = HERO_IDS.map((id: HeroId) => {
      const d = HEROES[id], isFound = m.cards[id].found, lvl = heroLevel(m, id), maxed = lvl >= BALANCE.heroMaxLevel, cost = nextHeroCost(m, id);
      if (!isFound) return `<div class="row" style="opacity:.4"><img src="${this.api.iconUrl(id)}" width="32" height="32" style="image-rendering:pixelated"><div class="t">???<br><small style="color:#8f84b3">Noch nicht gezogen</small></div></div>`;
      return `<div class="row"><img src="${this.api.iconUrl(id)}" width="32" height="32" style="image-rendering:pixelated"><div class="t"><b style="font-weight:normal;color:${RARITY_COLOR[d.rarity]}">${d.name}</b> Stufe ${lvl}/${BALANCE.heroMaxLevel}<br><small style="color:#8f84b3">${d.role} · jetzt +${Math.round((heroLevelMult(m, id) - 1) * 100)}% HP und Schaden</small></div>
        <button data-hero="${id}" ${maxed || !prep || m.coins < cost ? 'disabled' : ''}>${maxed ? 'MAX' : formatNumber(cost) + ' C'}</button></div>`;
    }).join('');
    return `<h2>${found.length ? 'Jede Stufe gibt +' + Math.round(BALANCE.heroLevelBonus * 100) + '% HP und Schaden und bleibt dauerhaft. Bezahlt mit Coins' + (prep ? '.' : ' (nur in der Vorbereitung).') : 'Zieh erst Helden aus Packs, dann kannst du sie hier verbessern.'}</h2>${rows}`;
  }

  private skills(): string {
    const m = this.api.meta();
    const br = (Object.keys(BRANCH_NAME) as Branch[]).map(b => `<button data-branch="${b}" class="${b === this.branch ? 'on' : ''}">${BRANCH_NAME[b]}</button>`).join('');
    const label = { bought: '<span style="color:#8fe8a0">GEKAUFT</span>', available: '<span style="color:#ffd24a">VERFÜGBAR</span>', locked: '<span style="color:#8f84b3">GESPERRT</span>' } as const;
    const nodes = SKILLS.filter(s => s.branch === this.branch).map(s => {
      const lvl = skillLevel(m, s.id), st = skillState(m, s.id), maxed = st === 'bought', cost = nextSkillCost(m, s.id);
      const icon = s.unlocks ? `<img src="${this.api.iconUrl(this.iconKey(s.unlocks))}" width="24" height="24" style="image-rendering:pixelated;float:left;margin-right:8px">` : '';
      const need = st === 'locked' ? `<small style="color:#ff8a8a">braucht: ${missingRequirements(m, s.id).join(', ')}</small>` : s.hero ? `<small style="color:#b86bff">${s.hero}</small>` : '';
      return `<div class="node ${maxed ? 'max' : ''}" style="${st === 'locked' ? 'opacity:.55' : ''}">${icon}<div><b>${s.name}</b> ${label[st]}<br><small>${s.desc}</small></div>${need}
        <div class="bar"><i style="width:${(lvl / s.max) * 100}%"></i></div>
        <div style="display:flex;justify-content:space-between;align-items:center"><small>Stufe ${lvl}/${s.max}</small>
        <button data-buy="${s.id}" ${st !== 'available' || m.mastery < cost ? 'disabled' : ''}>${maxed ? 'MAX' : formatNumber(cost) + ' M'}</button></div></div>`;
    }).join('');
    return `<div class="tabs">${br}</div><div class="grid">${nodes}</div>
      <h2>Ein Skill wird kaufbar, sobald seine Voraussetzung gekauft ist. Neue Skills wirken ab der nächsten Runde. Faustregel: verbessere, woran die letzte Runde gescheitert ist.</h2>`;
  }

  private iconKey(id: CardId): string { return id in HEROES ? id : 'spell_' + id; }

  private collection(): string {
    const m = this.api.meta();
    const card = (id: CardId) => {
      const r = m.cards[id], rar = cardRarity(id);
      const desc = id in HEROES ? HEROES[id as keyof typeof HEROES].role : 'Zauber';
      return `<div class="card ${r.found ? '' : 'unk'}" style="--rc:${RARITY_COLOR[rar]}"><img src="${this.api.iconUrl(this.iconKey(id))}"><div>${r.found ? cardName(id) : '???'}</div>
        <small style="color:${RARITY_COLOR[rar]}">${RARITY_NAME[rar]}</small><br><small>${r.found ? desc + ' x' + r.pulls : ''}</small>${r.foil ? '<br><small class="foil">FOIL</small>' : ''}</div>`;
    };
    const found = CARD_IDS.filter(id => m.cards[id].found).length;
    const best = ENEMY_IDS.map(id => {
      const b = m.bestiary[id], d = ENEMIES[id];
      return `<div class="card ${b.seen ? '' : 'unk'}"><img src="${this.api.iconUrl(id)}"><div>${b.seen ? d.name : '???'}</div><small>${b.seen ? 'besiegt: ' + b.kills : ''}</small></div>`;
    }).join('');
    return `<h2>Karten ${found}/${CARD_IDS.length}</h2><div class="cards">${CARD_IDS.map(card).join('')}</div><h2>Bestiary</h2><div class="cards">${best}</div>`;
  }

  private quests(): string {
    const run = this.api.run();
    const rows = QUESTS.map(q => {
      const v = Math.min(q.target, questValue(run, q.metric)), done = !!run.questsDone[q.id];
      return `<div class="row ${done ? 'done' : ''}"><div class="t">${q.name}<br><small style="color:#8f84b3">${formatNumber(v)}/${formatNumber(q.target)}</small></div><div>+${Math.round(q.bonus * run.mods.questBonus * 100)}% Beute</div></div>`;
    }).join('');
    return `<h2>Quests gelten fuer den aktuellen Run und erhöhen dein Coin-Einkommen.</h2>${rows}`;
  }

  private chapters(): string {
    const m = this.api.meta();
    const rows = CHAPTERS.map(c => {
      const open = c.id <= m.cleared + 1, best = m.bestWave[c.id] ?? 0;
      const unlock = c.unlocksPack ? ` · schaltet ${PACKS[c.unlocksPack].name}-Pack frei` : '';
      return `<div class="row"><div class="t"><b>KAPITEL ${c.id}: ${c.name.toUpperCase()}</b><br><small style="color:#8f84b3">Boss: ${ENEMIES[c.boss].name} · beste Welle ${best}${unlock}</small></div>
        <div>${c.id <= m.cleared ? 'GESCHAFFT' : ''}</div><button data-chapter="${c.id}" ${open ? '' : 'disabled'}>${open ? 'STARTEN' : 'GESPERRT'}</button></div>`;
    }).join('');
    return `<h2>Besiege den Boss in Welle 10, um das nächste Kapitel und neue Packs freizuschalten. Ein Start beginnt einen neuen Run.</h2>${rows}`;
  }

  private options(): string {
    const m = this.api.meta();
    return `<div class="row"><div class="t">Sound</div><button data-opt="sound">${m.settings.sound ? 'AN' : 'AUS'}</button></div>
      <div class="row"><div class="t">Gewöhnliche Karten ohne Animation öffnen</div><button data-opt="auto">${m.settings.autoCommons ? 'AN' : 'AUS'}</button></div>
      <div class="row"><div class="t">Speichern (automatisch alle 30 Sek.)</div><button data-opt="save">JETZT</button></div>
      <div class="row"><div class="t">Spielstand löschen</div><button data-opt="wipe">LÖSCHEN</button></div>
      <h2>Tasten: 1-6 Zauber, Klick = Cursor-Angriff, M = Menü, D = Debug, Leertaste = neuer Run</h2>`;
  }

  private bind(): void {
    this.el.querySelectorAll<HTMLElement>('[data-branch]').forEach(b => b.onclick = () => { this.branch = b.dataset.branch as Branch; this.render(); });
    this.el.querySelectorAll<HTMLElement>('[data-hero]').forEach(b => b.onclick = () => { if (this.api.inPrep() && upgradeHero(this.api.meta(), b.dataset.hero as HeroId)) { this.api.save(); this.render(); } });
    this.el.querySelectorAll<HTMLElement>('[data-buy]').forEach(b => b.onclick = () => { if (buySkill(this.api.meta(), b.dataset.buy!)) { this.api.save(); this.render(); } });
    this.el.querySelectorAll<HTMLElement>('[data-chapter]').forEach(b => b.onclick = () => { this.api.startChapter(+b.dataset.chapter!); this.close(); });
    this.el.querySelectorAll<HTMLElement>('[data-opt]').forEach(b => b.onclick = () => {
      const m = this.api.meta(), o = b.dataset.opt;
      if (o === 'sound') m.settings.sound = !m.settings.sound;
      else if (o === 'auto') m.settings.autoCommons = !m.settings.autoCommons;
      else if (o === 'save') this.api.save();
      else if (o === 'wipe' && confirm('Wirklich den gesamten Spielstand löschen?')) { this.api.wipe(); }
      this.api.settingsChanged(); this.render();
    });
  }
}
export { SPELLS };
