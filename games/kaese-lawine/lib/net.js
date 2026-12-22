// Dünne Brücke zwischen Godot und PeerJS. Der Gastgeber verteilt alle Nachrichten weiter.
window.KLNet = (() => {
  const PRE = 'kaeselawine-v1-', MAX = 6;
  let peer = null, conns = new Map(), host = false, inbox = [], gen = 0;
  const opt = () => window.KL_PEER || {};
  // Von jedem Freund zählt nur die neueste Lage. So läuft ein Tab im Hintergrund nie voll und verpasst weder Ankunft noch Abgang.
  const push = (e) => {
    if (e.ev === 'msg') {
      const t = e.d && e.d.t;
      if (t === 'p') { const i = inbox.findIndex((o) => o.ev === 'msg' && o.id === e.id && o.d && o.d.t === 'p'); if (i >= 0) inbox.splice(i, 1); }
      else if (inbox.length > 300 && !['l', 'w', 'map'].includes(t)) return;
    }
    if (inbox.length < 2000) inbox.push(e);
  };
  const free = () => { let i = 1; while (conns.has(i)) i++; return i; };   // kleinste freie Nummer = eigene Startbahn
  const close = () => { gen++; if (peer) peer.destroy(); peer = null; conns.clear(); host = false; inbox = []; };
  const fail = (e, on) => {
    const t = e && e.type;
    if (on && t !== 'unavailable-id') return;       // Gruppe steht schon: Der Vermittler wird nur noch für neue Freunde gebraucht
    push({ ev: 'error', d: t === 'peer-unavailable' ? 'Unter dem Code ist niemand da.' : t === 'unavailable-id' ? 'Code schon vergeben, bitte nochmal.' : 'Keine Verbindung (' + (t || 'Netz') + ').' });
  };
  const out = (c, m) => { if (c.open) c.send(m); };
  return {
    host(code) {
      close(); const g = gen; host = true; peer = new Peer(PRE + code, opt()); let ok = false;
      peer.on('open', () => { if (g === gen && !ok) { ok = true; push({ ev: 'ready', id: 0 }); } });
      peer.on('error', (e) => { if (g === gen) fail(e, ok); });
      const again = () => { if (g === gen && peer && peer.disconnected && !peer.destroyed) peer.reconnect(); };
      peer.on('disconnected', () => { if (g === gen && ok) setTimeout(again, 3000); });
      peer.on('connection', (c) => {
        c.on('open', () => {
          if (conns.size >= MAX - 1) { c.send(JSON.stringify({ sys: 'full' })); setTimeout(() => c.close(), 500); return; }
          const id = free(); conns.set(id, c);
          c.send(JSON.stringify({ sys: 'welcome', id }));
          push({ ev: 'join', id });
          c.on('data', (m) => {
            if (typeof m !== 'string' || m.length > 6000) return;
            let d; try { d = JSON.parse(m); } catch { return; }
            push({ ev: 'msg', id, d });
            const w = JSON.stringify({ from: id, d });
            conns.forEach((o, k) => { if (k !== id) out(o, w); });
          });
          const bye = () => { if (conns.get(id) !== c) return; conns.delete(id); push({ ev: 'leave', id }); const w = JSON.stringify({ sys: 'leave', id }); conns.forEach((o) => out(o, w)); };
          c.on('close', bye); c.on('error', bye);
          c.peerConnection && c.peerConnection.addEventListener('connectionstatechange', () => { if (['failed', 'closed'].includes(c.peerConnection.connectionState)) bye(); });
        });
      });
      return '';
    },
    join(code) {
      close(); const g = gen; peer = new Peer(opt()); let ok = false;
      peer.on('error', (e) => { if (g === gen) fail(e, ok); });
      let cur = null;
      const dial = (again) => {            // hakt der erste Versuch, folgt genau ein zweiter
        const c = cur = peer.connect(PRE + code, { reliable: true });
        setTimeout(() => {
          if (g !== gen || ok) return;
          if (again && !peer.disconnected) { dial(false); c.close(); } else push({ ev: 'error', d: 'Der Gastgeber antwortet nicht.' });
        }, 10000);
        const lost = () => { if (g === gen && ok && c === cur) { ok = false; push({ ev: 'leave', id: 0 }); } };
        c.on('data', (m) => {
          if (g !== gen || c !== cur) return;
          let d; try { d = JSON.parse(m); } catch { return; }
          if (d.sys === 'full') return push({ ev: 'error', d: 'Die Gruppe ist voll.' });
          if (d.sys === 'welcome') { ok = true; conns.set(0, c); return push({ ev: 'ready', id: d.id }); }
          if (d.sys === 'leave') return push({ ev: 'leave', id: d.id });
          push({ ev: 'msg', id: d.from || 0, d: d.d });
        });
        c.on('close', lost); c.on('error', lost);
        c.peerConnection && c.peerConnection.addEventListener('connectionstatechange', () => { if (['failed', 'closed'].includes(c.peerConnection.connectionState)) lost(); });
      };
      peer.on('open', () => { if (g === gen && !cur) dial(true); });
      return '';
    },
    send(m) { const w = host ? JSON.stringify({ from: 0, d: JSON.parse(m) }) : m; conns.forEach((c) => out(c, w)); return ''; },
    poll() { if (!inbox.length) return ''; const r = JSON.stringify(inbox); inbox = []; return r; },
    close() { close(); return ''; },
  };
})();
