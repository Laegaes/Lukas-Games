// Dünne Brücke zwischen Godot und PeerJS. Der Gastgeber verteilt alle Nachrichten weiter.
window.KLNet = (() => {
  const PRE = 'kaeselawine-v1-', MAX = 6;
  let peer = null, conns = new Map(), host = false, next = 1, inbox = [], gen = 0;
  const opt = () => window.KL_PEER || {};
  const push = (e) => { if (inbox.length < 2000) inbox.push(e); };
  const close = () => { gen++; if (peer) peer.destroy(); peer = null; conns.clear(); host = false; next = 1; inbox = []; };
  const fail = (e) => {
    const t = e && e.type;
    push({ ev: 'error', d: t === 'peer-unavailable' ? 'Unter dem Code ist niemand da.' : t === 'unavailable-id' ? 'Code schon vergeben, bitte nochmal.' : 'Keine Verbindung (' + (t || 'Netz') + ').' });
  };
  const out = (c, m) => { if (c.open) c.send(m); };
  return {
    host(code) {
      close(); const g = gen; host = true; peer = new Peer(PRE + code, opt());
      peer.on('open', () => push({ ev: 'ready', id: 0 }));
      peer.on('error', (e) => { if (g === gen) fail(e); });
      peer.on('connection', (c) => {
        c.on('open', () => {
          if (conns.size >= MAX - 1) { c.send(JSON.stringify({ sys: 'full' })); setTimeout(() => c.close(), 500); return; }
          const id = next++; conns.set(id, c);
          c.send(JSON.stringify({ sys: 'welcome', id }));
          push({ ev: 'join', id });
          c.on('data', (m) => {
            if (typeof m !== 'string' || m.length > 6000) return;
            let d; try { d = JSON.parse(m); } catch { return; }
            push({ ev: 'msg', id, d });
            const w = JSON.stringify({ from: id, d });
            conns.forEach((o, k) => { if (k !== id) out(o, w); });
          });
          const bye = () => { if (!conns.delete(id)) return; push({ ev: 'leave', id }); const w = JSON.stringify({ sys: 'leave', id }); conns.forEach((o) => out(o, w)); };
          c.on('close', bye); c.on('error', bye);
          c.peerConnection && c.peerConnection.addEventListener('connectionstatechange', () => { if (['failed', 'closed'].includes(c.peerConnection.connectionState)) bye(); });
        });
      });
      return '';
    },
    join(code) {
      close(); const g = gen; peer = new Peer(opt()); let ok = false;
      peer.on('error', (e) => { if (g === gen) fail(e); });
      peer.on('open', () => {
        const c = peer.connect(PRE + code, { reliable: true });
        setTimeout(() => { if (g === gen && !ok) push({ ev: 'error', d: 'Der Gastgeber antwortet nicht.' }); }, 15000);
        const lost = () => { if (g === gen && ok) { ok = false; push({ ev: 'leave', id: 0 }); } };
        c.on('data', (m) => {
          let d; try { d = JSON.parse(m); } catch { return; }
          if (d.sys === 'full') return push({ ev: 'error', d: 'Die Gruppe ist voll.' });
          if (d.sys === 'welcome') { ok = true; conns.set(0, c); return push({ ev: 'ready', id: d.id }); }
          if (d.sys === 'leave') return push({ ev: 'leave', id: d.id });
          push({ ev: 'msg', id: d.from || 0, d: d.d });
        });
        c.on('close', lost); c.on('error', lost);
        c.peerConnection && c.peerConnection.addEventListener('connectionstatechange', () => { if (['failed', 'closed'].includes(c.peerConnection.connectionState)) lost(); });
      });
      return '';
    },
    send(m) { const w = host ? JSON.stringify({ from: 0, d: JSON.parse(m) }) : m; conns.forEach((c) => out(c, w)); return ''; },
    poll() { if (!inbox.length) return ''; const r = JSON.stringify(inbox); inbox = []; return r; },
    close() { close(); return ''; },
  };
})();
