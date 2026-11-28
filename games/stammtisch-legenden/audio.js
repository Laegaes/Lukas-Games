// Stammtisch-Legenden – Klang ohne Audiodateien: Effekte und Musik werden per WebAudio erzeugt.
const Sound = (() => {
  let ctx = null, sfxBus, musicBus, echo;
  const settings = { sfx: true, music: true, sfxVol: 0.8, musicVol: 0.7 };
  // Regler 0..1 quadriert: gleichmässig hörbare Änderung über den ganzen Weg
  const applyVolumes = () => { if (!ctx) return; sfxBus.gain.value = 0.7 * settings.sfxVol ** 2; musicBus.gain.value = 0.45 * settings.musicVol ** 2; };
  let track = null, timer = null, nextBar = 0, bar = 0;

  // Der Browser erlaubt Ton erst nach einer Nutzeraktion.
  function unlock() {
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      ctx = new AC();
      const master = ctx.createGain();
      master.gain.value = 0.9;
      const limiter = ctx.createDynamicsCompressor();
      master.connect(limiter).connect(ctx.destination);
      sfxBus = ctx.createGain(); sfxBus.connect(master);
      musicBus = ctx.createGain(); musicBus.connect(master);
      applyVolumes();
      // einfacher Hall: Echo mit Rückkopplung
      echo = ctx.createDelay(1); echo.delayTime.value = 0.31;
      const fb = ctx.createGain(); fb.gain.value = 0.38;
      const damp = ctx.createBiquadFilter(); damp.type = 'lowpass'; damp.frequency.value = 1800;
      echo.connect(damp).connect(fb).connect(echo);
      damp.connect(musicBus);
    }
    if (ctx.state === 'suspended') ctx.resume();
    if (track && !timer) startLoop();
  }

  function tone(bus, { f, f2, t = 0.15, type = 'sine', v = 0.3, at = 0, a = 0.005, wet = 0 }) {
    const t0 = ctx.currentTime + at;
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(f, t0);
    if (f2) o.frequency.exponentialRampToValueAtTime(f2, t0 + t);
    g.gain.setValueAtTime(0.0001, t0);
    g.gain.linearRampToValueAtTime(v, t0 + a);
    g.gain.exponentialRampToValueAtTime(0.0001, t0 + t);
    o.connect(g).connect(bus);
    if (wet) { const w = ctx.createGain(); w.gain.value = wet; g.connect(w).connect(echo); }
    o.start(t0); o.stop(t0 + t + 0.05);
  }
  let noiseBuf = null;
  function noise(bus, { t = 0.2, v = 0.3, f = 1000, f2, q = 1, type = 'bandpass', at = 0 }) {
    if (!noiseBuf) {
      noiseBuf = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
      const d = noiseBuf.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    }
    const t0 = ctx.currentTime + at;
    const src = ctx.createBufferSource(), flt = ctx.createBiquadFilter(), g = ctx.createGain();
    src.buffer = noiseBuf; src.loop = true;
    flt.type = type; flt.Q.value = q;
    flt.frequency.setValueAtTime(f, t0);
    if (f2) flt.frequency.exponentialRampToValueAtTime(f2, t0 + t);
    g.gain.setValueAtTime(v, t0);
    g.gain.exponentialRampToValueAtTime(0.0001, t0 + t);
    src.connect(flt).connect(g).connect(bus);
    src.start(t0, Math.random()); src.stop(t0 + t + 0.05);
  }

  const SFX = {
    click: () => tone(sfxBus, { f: 520, f2: 380, t: 0.06, type: 'triangle', v: 0.18 }),
    card: () => noise(sfxBus, { t: 0.16, v: 0.22, f: 900, f2: 4200, q: 0.8 }),
    draw: () => noise(sfxBus, { t: 0.07, v: 0.1, f: 3000, f2: 1500, q: 1.5 }),
    hit: (dmg = 6) => {
      const k = Math.min(1, dmg / 20);
      noise(sfxBus, { t: 0.14 + k * 0.1, v: 0.4 + k * 0.3, f: 1600, f2: 250, q: 0.7, type: 'lowpass' });
      tone(sfxBus, { f: 150 - k * 50, f2: 45, t: 0.2 + k * 0.12, v: 0.5 + k * 0.3 });
    },
    block: () => {
      tone(sfxBus, { f: 1250, t: 0.18, type: 'square', v: 0.09 }); tone(sfxBus, { f: 1870, t: 0.22, type: 'square', v: 0.06 });
      noise(sfxBus, { t: 0.06, v: 0.25, f: 5000, q: 2, type: 'highpass' });
    },
    shield: () => { tone(sfxBus, { f: 320, f2: 520, t: 0.14, type: 'triangle', v: 0.2 }); noise(sfxBus, { t: 0.1, v: 0.08, f: 2500, q: 2 }); },
    heal: () => [523, 659, 784, 1047].forEach((f, i) => tone(sfxBus, { f, t: 0.3, v: 0.16, at: i * 0.07, wet: 0.4 })),
    buff: () => tone(sfxBus, { f: 220, f2: 660, t: 0.28, type: 'sawtooth', v: 0.12 }),
    debuff: () => tone(sfxBus, { f: 420, f2: 140, t: 0.32, type: 'sawtooth', v: 0.12 }),
    bug: () => { for (let i = 0; i < 6; i++) tone(sfxBus, { f: 1800 + Math.random() * 1600, t: 0.03, type: 'square', v: 0.07, at: i * 0.035 }); },
    coin: () => { tone(sfxBus, { f: 1320, t: 0.09, v: 0.2 }); tone(sfxBus, { f: 1760, t: 0.25, v: 0.2, at: 0.07, wet: 0.3 }); },
    turn: () => { tone(sfxBus, { f: 196, t: 0.9, v: 0.22, wet: 0.5 }); tone(sfxBus, { f: 294, t: 0.7, v: 0.12, wet: 0.5 }); },
    enemy: () => tone(sfxBus, { f: 110, f2: 82, t: 0.5, type: 'sawtooth', v: 0.12 }),
    die: () => { noise(sfxBus, { t: 0.5, v: 0.3, f: 2000, f2: 120, q: 0.6, type: 'lowpass' }); tone(sfxBus, { f: 300, f2: 60, t: 0.5, type: 'sawtooth', v: 0.15 }); },
    win: () => [392, 523, 659, 784, 1047].forEach((f, i) => tone(sfxBus, { f, t: i === 4 ? 0.9 : 0.22, type: 'triangle', v: 0.25, at: i * 0.13, wet: 0.5 })),
    lose: () => [392, 370, 311, 233, 196].forEach((f, i) => tone(sfxBus, { f, t: i === 4 ? 1.4 : 0.4, type: 'sawtooth', v: 0.13, at: i * 0.3, wet: 0.5 })),
    nope: () => { tone(sfxBus, { f: 180, t: 0.09, type: 'square', v: 0.12 }); tone(sfxBus, { f: 140, t: 0.14, type: 'square', v: 0.12, at: 0.09 }); },
    hover: () => tone(sfxBus, { f: 1500 + Math.random() * 300, t: 0.035, type: 'triangle', v: 0.05 }),
    drop: () => noise(sfxBus, { t: 0.12, v: 0.18, f: 600, f2: 2400, q: 0.9 }),
    tick: () => tone(sfxBus, { f: 2200 + Math.random() * 400, t: 0.03, v: 0.06 }),
    relic: () => [659, 880, 1175, 1568].forEach((f, i) => tone(sfxBus, { f, t: 0.5, type: 'triangle', v: 0.16, at: i * 0.09, wet: 0.6 })),
    upgrade: () => { noise(sfxBus, { t: 0.08, v: 0.3, f: 4000, q: 3 }); tone(sfxBus, { f: 880, f2: 1760, t: 0.35, type: 'triangle', v: 0.18, at: 0.05, wet: 0.4 }); },
  };
  function play(name, arg) {
    if (!ctx || !settings.sfx || settings.sfxVol <= 0 || ctx.state !== 'running') return;
    try { SFX[name](arg); } catch { /* Ton ist nie spielentscheidend */ }
  }

  // ---------- Musik: erzeugte Endlosschleife je Schauplatz ----------
  const TRACKS = {
    title: { bpm: 84, root: 50, scale: [0, 2, 3, 5, 7, 9, 10], prog: [0, 3, 6, 4], drum: 'none' },
    act0: { bpm: 100, root: 50, scale: [0, 2, 3, 5, 7, 9, 10], prog: [0, 3, 4, 0, 0, 6, 3, 4], drum: 'tavern' },
    act1: { bpm: 74, root: 52, scale: [0, 1, 3, 5, 7, 8, 10], prog: [0, 1, 0, 5, 0, 3, 1, 0], drum: 'none' },
    act2: { bpm: 108, root: 48, scale: [0, 2, 3, 5, 7, 8, 11], prog: [0, 5, 3, 4, 0, 5, 6, 4], drum: 'march' },
    boss: { bpm: 126, root: 45, scale: [0, 2, 3, 5, 7, 8, 11], prog: [0, 0, 5, 4, 0, 0, 3, 4], drum: 'march' },
  };
  const hz = (midi) => 440 * Math.pow(2, (midi - 69) / 12);
  const note = (tr, deg) => tr.root + tr.scale[((deg % 7) + 7) % 7] + 12 * Math.floor(deg / 7);

  function scheduleBar(tr, t) {
    const beat = 60 / tr.bpm;
    const at = (b) => t + b * beat - ctx.currentTime;
    const deg = tr.prog[bar % tr.prog.length];
    const chord = [deg, deg + 2, deg + 4];
    for (const d of chord) { // Fläche
      tone(musicBus, { f: hz(note(tr, d) + 12), t: beat * 4.2, type: 'sawtooth', v: 0.035, at: at(0), a: beat * 0.8 });
      tone(musicBus, { f: hz(note(tr, d) + 12) * 1.004, t: beat * 4.2, type: 'triangle', v: 0.05, at: at(0), a: beat });
    }
    for (const b of [0, 2]) tone(musicBus, { f: hz(note(tr, deg) - 12), t: beat * 1.8, type: 'triangle', v: 0.22, at: at(b), a: 0.02 }); // Bass
    for (let i = 0; i < 8; i++) { // gezupfte Begleitung
      if (Math.random() < 0.25) continue;
      const d = chord[(i * 2 + bar) % 3] + (i % 4 === 3 ? 7 : 0);
      tone(musicBus, { f: hz(note(tr, d) + 12), t: beat * 0.45, type: 'triangle', v: 0.1, at: at(i / 2), wet: 0.5 });
    }
    if (bar % 2 === 0) { // kleine Melodie
      let d = chord[Math.floor(Math.random() * 3)] + 7;
      for (let i = 0; i < 4; i++) {
        tone(musicBus, { f: hz(note(tr, d) + 12), t: beat * (i === 3 ? 1.6 : 0.8), v: 0.09, at: at(i + (i > 1 ? 0.5 : 0)), a: 0.03, wet: 0.7 });
        d += [-2, -1, 1, 2][Math.floor(Math.random() * 4)];
      }
    }
    if (tr.drum === 'tavern') for (const b of [1, 3]) noise(musicBus, { t: 0.08, v: 0.12, f: 6000, q: 2, type: 'highpass', at: at(b) });
    if (tr.drum === 'march') {
      for (const b of [0, 1.5, 2, 3]) tone(musicBus, { f: 90, f2: 45, t: 0.3, v: 0.4, at: at(b) });
      for (const b of [1, 3]) noise(musicBus, { t: 0.12, v: 0.1, f: 1800, q: 1, at: at(b) });
    }
    bar++;
  }
  function startLoop() {
    if (!ctx || !track || !settings.music || settings.musicVol <= 0) return;
    nextBar = ctx.currentTime + 0.1;
    timer = setInterval(() => {
      if (ctx.state !== 'running') return;
      const tr = TRACKS[track];
      // nach einer Pause (Tab im Hintergrund) nicht alles nachholen
      if (nextBar < ctx.currentTime) nextBar = ctx.currentTime + 0.05;
      while (nextBar < ctx.currentTime + 0.4) {
        scheduleBar(tr, nextBar);
        nextBar += (60 / tr.bpm) * 4;
      }
    }, 120);
  }
  function stopLoop() { clearInterval(timer); timer = null; }
  function music(name) {
    if (name === track) return;
    track = name; bar = 0;
    stopLoop();
    startLoop();
  }
  function set(next) {
    const restart = ('music' in next && next.music !== settings.music) || ('musicVol' in next && (next.musicVol > 0) !== (settings.musicVol > 0));
    Object.assign(settings, next);
    applyVolumes();
    if (!restart) return;
    stopLoop();
    startLoop();
  }

  return { unlock, play, music, set, settings };
})();
