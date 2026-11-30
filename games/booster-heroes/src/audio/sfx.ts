/** Kleine Retro-Synth-SFX per WebAudio (kein Asset noetig, im Stil von jsfxr). */
let ac: AudioContext | null = null;
let enabled = true;
const last: Record<string, number> = {};

export function setSoundEnabled(v: boolean): void { enabled = v; }
export function unlockAudio(): void {
  try { ac = ac ?? new (window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext)(); if (ac.state === 'suspended') void ac.resume(); } catch { /* kein Audio */ }
}

export type Sfx = 'shoot' | 'hit' | 'pop' | 'coin' | 'tower' | 'horn' | 'spell' | 'spawn' | 'win' | 'lose' | 'quest' | 'buy' | 'wobble' | 'tear' | 'flip' | 'rare' | 'epic' | 'legend' | 'click' | 'deny' | 'boss';
const MIN_GAP: Partial<Record<Sfx, number>> = { hit: 45, shoot: 60, pop: 40, coin: 70, tower: 90, spawn: 80 };

export function sfx(kind: Sfx): void {
  if (!enabled) return;
  const now = performance.now(); if (last[kind] && now - last[kind] < (MIN_GAP[kind] ?? 0)) return; last[kind] = now;
  if (!ac) return;
  try {
    const t = ac.currentTime;
    const tone = (f1: number, f2: number, d: number, type: OscillatorType = 'square', v = 0.06, at = 0) => {
      const o = ac!.createOscillator(), g = ac!.createGain(); o.type = type;
      o.frequency.setValueAtTime(f1, t + at); o.frequency.exponentialRampToValueAtTime(Math.max(30, f2), t + at + d);
      g.gain.setValueAtTime(v, t + at); g.gain.exponentialRampToValueAtTime(0.0001, t + at + d);
      o.connect(g); g.connect(ac!.destination); o.start(t + at); o.stop(t + at + d + 0.02);
    };
    const noise = (d: number, f: number, v = 0.08, at = 0) => {
      const n = Math.floor(ac!.sampleRate * d), b = ac!.createBuffer(1, n, ac!.sampleRate), a = b.getChannelData(0);
      for (let i = 0; i < n; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / n);
      const s = ac!.createBufferSource(); s.buffer = b; const fl = ac!.createBiquadFilter(); fl.type = 'bandpass'; fl.frequency.value = f;
      const g = ac!.createGain(); g.gain.value = v; s.connect(fl); fl.connect(g); g.connect(ac!.destination); s.start(t + at);
    };
    switch (kind) {
      case 'shoot': tone(700, 320, 0.06, 'square', 0.03); break;
      case 'hit': tone(220, 90, 0.07, 'triangle', 0.06); break;
      case 'pop': tone(500, 900, 0.09, 'square', 0.05); tone(900, 200, 0.07, 'square', 0.03, 0.05); break;
      case 'coin': tone(1100, 1700, 0.07, 'square', 0.03); break;
      case 'tower': tone(150, 70, 0.18, 'sawtooth', 0.09); noise(0.1, 500, 0.05); break;
      case 'horn': tone(220, 220, 0.4, 'sawtooth', 0.05); tone(330, 330, 0.4, 'sawtooth', 0.04, 0.05); break;
      case 'boss': tone(110, 55, 0.7, 'sawtooth', 0.12); noise(0.5, 200, 0.1); break;
      case 'spell': tone(300, 1200, 0.25, 'sawtooth', 0.05); noise(0.2, 2500, 0.05); break;
      case 'spawn': tone(400, 800, 0.08, 'triangle', 0.04); break;
      case 'win': [523, 659, 784, 1047, 1319].forEach((f, i) => tone(f, f, 0.25, 'triangle', 0.09, i * 0.09)); break;
      case 'lose': tone(300, 70, 0.9, 'sawtooth', 0.1); break;
      case 'quest': tone(660, 660, 0.12, 'square', 0.05); tone(990, 990, 0.18, 'square', 0.05, 0.1); break;
      case 'buy': tone(500, 800, 0.08, 'square', 0.06); tone(800, 1200, 0.1, 'square', 0.06, 0.07); break;
      case 'wobble': tone(180, 260, 0.08, 'square', 0.04); break;
      case 'tear': noise(0.35, 1800, 0.14); tone(200, 900, 0.3, 'sawtooth', 0.04); tone(600, 120, 0.12, 'square', 0.08, 0.3); break; // der "Pop"
      case 'flip': tone(300, 700, 0.12, 'sine', 0.08); noise(0.06, 3000, 0.04); break;
      case 'rare': [660, 880, 1100].forEach((f, i) => tone(f, f, 0.25, 'triangle', 0.09, i * 0.07)); break;
      case 'epic': [440, 660, 880, 1320].forEach((f, i) => tone(f, f, 0.35, 'triangle', 0.1, i * 0.08)); break;
      case 'legend': [392, 523, 659, 784, 1047, 1318].forEach((f, i) => tone(f, f, 0.7, 'triangle', 0.11, i * 0.09)); noise(0.5, 5000, 0.05, 0.2); break;
      case 'click': tone(800, 600, 0.04, 'square', 0.04); break;
      case 'deny': tone(150, 110, 0.12, 'square', 0.06); break;
    }
  } catch { /* ignorieren */ }
}
