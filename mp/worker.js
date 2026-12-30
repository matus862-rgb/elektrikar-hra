// Elektrikár – server pre hru dvoch hráčov cez internet.
// Každá miestnosť (kód) je jeden Durable Object, ktorý len preposiela správy medzi hráčmi.
export class Room {
  constructor(ctx, env) { this.ctx = ctx; }
  // Keď hráčovi vypadne Wi-Fi, server sa to dozvie až o chvíľu. Hráč sa medzitým vráti novým spojením s tým istým
  // označením (?h=…): staré sa vyradí, inak by ho izba odmietla ako tretieho.
  info(s) { return s.deserializeAttachment() || {}; }
  live() { return this.ctx.getWebSockets().filter(s => !this.info(s).old); }
  peers(except) { return this.live().filter(s => s !== except); }
  tell(list, obj) { const m = JSON.stringify(obj); for (const s of list) { try { s.send(m); } catch (e) {} } }
  async fetch(req) {
    if (req.headers.get("Upgrade") !== "websocket") return new Response("Elektrikar room", { status: 200 });
    const id = (new URL(req.url).searchParams.get("h") || "").slice(0, 24);
    if (id) for (const s of this.live()) {
      if (this.info(s).id !== id) continue;
      s.serializeAttachment({ id, old: true });
      try { s.close(4000, "nahradene"); } catch (e) {}
    }
    if (this.live().length >= 2) return new Response("plno", { status: 409 });
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1]);
    pair[1].serializeAttachment({ id });
    this.tell(this.live(), { t: "peers", n: this.live().length });
    return new Response(null, { status: 101, webSocket: pair[0] });
  }
  webSocketMessage(ws, msg) {
    if (typeof msg === "string" && msg.length > 512 * 1024 || this.info(ws).old) return;
    for (const s of this.peers(ws)) { try { s.send(msg); } catch (e) {} }
  }
  webSocketClose(ws) { try { ws.close(); } catch (e) {} if (this.info(ws).old) return; this.tell(this.peers(ws), { t: "peers", n: this.peers(ws).length }); }
  webSocketError(ws) { this.webSocketClose(ws); }
}

// Zoznam otvorených hier, aby sa hráči našli aj bez kódu.
export class Lobby {
  constructor(ctx, env) { this.ctx = ctx; this.rooms = new Map(); }
  async fetch(req) {
    const now = Date.now();
    for (const [k, r] of this.rooms) if (now - r.ts > 45000) this.rooms.delete(k);
    if (req.method === "POST") {
      let b = {}; try { b = await req.json(); } catch (e) {}
      const code = String(b.code || "").toUpperCase().slice(0, 8);
      if (!/^[A-Z0-9]{4,8}$/.test(code)) return J({ ok: false }, 400);
      if (b.close) this.rooms.delete(code);
      else this.rooms.set(code, { code, name: String(b.name || "Hráč").slice(0, 24), ch: Number(b.ch) || 0, chn: String(b.chn || "").slice(0, 60), ts: now });
      return J({ ok: true });
    }
    return J({ rooms: [...this.rooms.values()].sort((a, b) => b.ts - a.ts).slice(0, 30) });
  }
}
const CORS = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Methods": "GET,POST,OPTIONS", "Access-Control-Allow-Headers": "content-type", "Cache-Control": "no-store" };
function J(o, st = 200) { return new Response(JSON.stringify(o), { status: st, headers: { ...CORS, "content-type": "application/json" } }); }
export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
    if (u.pathname === "/lobby") return env.LOBBY.get(env.LOBBY.idFromName("main")).fetch(req);
    const m = u.pathname.match(/^\/r\/([A-Z0-9]{4,8})$/);
    if (!m) return new Response("Elektrikar multiplayer", { status: 200 });
    return env.ROOM.get(env.ROOM.idFromName(m[1])).fetch(req);
  },
};
