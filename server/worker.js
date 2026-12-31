// The clubs' server: a Cloudflare Worker with one Durable Object per club.
// There are no accounts or passwords. Joining gives a device a secret token; only its hash is kept here.
import { DurableObject } from "cloudflare:workers";

const HOUR = 3600_000;
/// A live game nobody has touched for this long was abandoned.
const STALE = 3 * HOUR;
const DEVICE_CODE_LIFE = 15 * 60_000;
const MAX_MEMBERS = 200;
/// Points for a win, for second place when three or more played, and for turning up.
const POINTS = { win: 3, second: 2, played: 1 };

class Refusal extends Error {
  constructor(status, message) { super(message); this.status = status; }
}
const refuse = (status, message) => { throw new Refusal(status, message); };

const json = (data, status = 200) => Response.json(data, { status, headers: { "cache-control": "no-store" } });

const secret = (bytes = 16) => {
  const raw = crypto.getRandomValues(new Uint8Array(bytes));
  return btoa(String.fromCharCode(...raw)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
};
const hash = async (text) => {
  const sum = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(sum)].map((b) => b.toString(16).padStart(2, "0")).join("");
};

// MARK: - Checking what comes in

const UUID = /^[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}$/;     // as Swift writes them
const CLUB = /^[0-9a-f]{64}$/;
const CODE = /^[A-Za-z0-9_-]{22}$/;

function text(value, max, what, { optional = false } = {}) {
  if (value == null && optional) return "";
  if (typeof value !== "string") refuse(400, `${what} is missing`);
  const clean = value.replace(/[\p{Cc}\u2028\u2029]+/gu, " ").trim();
  if (!clean && !optional) refuse(400, `${what} is missing`);
  return [...clean].slice(0, max).join("");
}
const profile = (b) => ({ name: text(b?.name, 14, "Name"), avatar: text(b?.avatar, 8, "Avatar") });
const uuid = (value, what) => (typeof value === "string" && UUID.test(value) ? value : refuse(400, `${what} isn't valid`));
const whole = (value, what) => (Number.isSafeInteger(value) && value >= 0 ? value : refuse(400, `${what} isn't valid`));

async function body(request, limit = 16_384) {
  if (Number(request.headers.get("content-length") ?? 0) > limit) refuse(413, "That's too big");
  const raw = await request.text();
  if (raw.length > limit) refuse(413, "That's too big");
  try {
    const data = JSON.parse(raw);
    if (data && typeof data === "object" && !Array.isArray(data)) return data;
  } catch { /* below */ }
  refuse(400, "That isn't JSON");
}

// MARK: - One club

export class Club extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec(`
      CREATE TABLE IF NOT EXISTS club (only INTEGER PRIMARY KEY CHECK (only = 1), name TEXT, code TEXT, created INTEGER);
      -- gone: left or removed. Their games stay.
      CREATE TABLE IF NOT EXISTS members (id TEXT PRIMARY KEY, name TEXT, avatar TEXT, admin INTEGER DEFAULT 0, joined INTEGER, gone INTEGER DEFAULT 0);
      CREATE TABLE IF NOT EXISTS tokens (hash TEXT PRIMARY KEY, member TEXT);
      CREATE TABLE IF NOT EXISTS devices (code TEXT PRIMARY KEY, member TEXT, expires INTEGER);
      -- state: live, done or gone. rev orders one device's updates, so a late one can't undo a newer one.
      CREATE TABLE IF NOT EXISTS games (id TEXT PRIMARY KEY, state TEXT, rev INTEGER, scorer TEXT, date INTEGER, updated INTEGER,
        kind TEXT, variant TEXT, race INTEGER, match TEXT);
      CREATE INDEX IF NOT EXISTS games_by_date ON games (state, date);
      CREATE TABLE IF NOT EXISTS seats (game TEXT, seat INTEGER, member TEXT, name TEXT, avatar TEXT, place INTEGER, score INTEGER, darts INTEGER,
        PRIMARY KEY (game, seat));
      CREATE TABLE IF NOT EXISTS events (id TEXT PRIMARY KEY, title TEXT, place TEXT, note TEXT, at INTEGER, host TEXT, cancelled INTEGER DEFAULT 0);
      CREATE TABLE IF NOT EXISTS rsvps (event TEXT, member TEXT, answer TEXT, PRIMARY KEY (event, member));
    `);
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
  }

  all(query, ...args) { return this.sql.exec(query, ...args).toArray(); }
  one(query, ...args) { return this.all(query, ...args)[0]; }

  async fetch(request) {
    try {
      const { pathname, searchParams } = new URL(request.url);
      const [area, id, extra] = pathname.split("/").slice(1);
      if (area === "create") return json(await this.create(await body(request)), 201);
      const club = this.one("SELECT * FROM club") ?? refuse(404, "There's no such club");
      if (area === "invite-info") return json(this.inviteInfo(club, id, searchParams.get("event")));
      if (area === "join") return json(await this.join(club, await body(request)), 201);
      const me = await this.whoIs(request);
      return await this.route(`${request.method} ${area ?? ""}${id ? "/:id" : ""}${extra ? "/" + extra : ""}`, { club, me, id, request, searchParams });
    } catch (e) {
      if (e instanceof Refusal) return json({ error: e.message }, e.status);
      console.error(e);
      return json({ error: "The server tripped over its own feet" }, 500);
    }
  }

  async route(what, { club, me, id, request, searchParams }) {
    const admin = () => me.admin || refuse(403, "Only an admin can do that");
    switch (what) {
      case "GET ": return json(this.overview(club, me));
      case "PATCH ": {
        admin();
        this.sql.exec("UPDATE club SET name = ?", text((await body(request)).name, 30, "Club name"));
        return this.changed("club");
      }
      case "DELETE ": admin(); await this.close(); return json({});
      case "POST invite": {
        admin();
        this.sql.exec("UPDATE club SET code = ?", secret());
        return this.changed("club");
      }
      case "POST devices": {
        const code = secret(), expires = Date.now() + DEVICE_CODE_LIFE;
        this.sql.exec("DELETE FROM devices WHERE member = ? OR expires < ?", me.id, Date.now());
        this.sql.exec("INSERT INTO devices VALUES (?, ?, ?)", code, me.id, expires);
        return json({ code });
      }
      case "POST members": {        // somebody without a phone, or who hasn't joined yet
        this.room();
        const p = profile(await body(request)), member = crypto.randomUUID().toUpperCase();
        this.sql.exec("INSERT INTO members (id, name, avatar, joined) VALUES (?, ?, ?, ?)", member, p.name, p.avatar, Date.now());
        this.tell({ changed: "club" });
        return json({ id: member }, 201);
      }
      case "PATCH members/:id": {
        const b = await body(request), them = this.member(id);
        if (b.admin !== undefined) {
          admin();
          if (!b.admin && them.admin && this.one("SELECT count(*) n FROM members WHERE admin AND NOT gone").n < 2) refuse(409, "The club needs an admin");
          if (b.admin && !this.hasDevice(id)) refuse(409, "They haven't joined with a phone yet");
          this.sql.exec("UPDATE members SET admin = ? WHERE id = ?", b.admin ? 1 : 0, id);
        }
        if (b.name !== undefined) {
          if (id !== me.id && this.hasDevice(id)) admin();
          const p = profile(b);
          this.sql.exec("UPDATE members SET name = ?, avatar = ? WHERE id = ?", p.name, p.avatar, id);
        }
        return this.changed("club");
      }
      case "DELETE members/:id": {
        if (id !== me.id) admin();
        this.member(id);
        return await this.remove(id);
      }
      case "PUT games/:id": return this.putGame(me, uuid(id, "Game"), await body(request, 400_000));
      case "GET games": return json(this.history(searchParams));
      case "GET games/:id": {
        const g = this.one("SELECT match FROM games WHERE id = ? AND state != 'gone'", id) ?? refuse(404, "That game is gone");
        return json({ match: JSON.parse(g.match) });
      }
      case "DELETE games/:id": {
        const g = this.one("SELECT * FROM games WHERE id = ?", id);
        if (!g) return json({});
        if (g.scorer !== me.id) admin();
        const rev = Math.max(g.rev, Number(searchParams.get("rev")) || Date.now());
        this.sql.exec("UPDATE games SET state = 'gone', rev = ?, match = '' WHERE id = ?", rev, id);
        this.sql.exec("DELETE FROM seats WHERE game = ?", id);
        this.tell({ over: id });
        return this.changed("games");
      }
      case "GET table": return json(this.table(Number(searchParams.get("since")) || 0));
      case "GET records": return json(this.records());
      case "POST events": {
        const e = this.eventFrom(await body(request)), event = secret();
        if (this.one("SELECT count(*) n FROM events WHERE at > ? AND NOT cancelled", Date.now()).n >= 100) refuse(409, "That's plenty of plans for now");
        this.sql.exec("INSERT INTO events (id, title, place, note, at, host) VALUES (?, ?, ?, ?, ?, ?)", event, e.title, e.place, e.note, e.at, me.id);
        this.sql.exec("INSERT INTO rsvps VALUES (?, ?, 'yes')", event, me.id);
        this.tell({ changed: "events" });
        return json({ id: event }, 201);
      }
      case "PATCH events/:id": {
        if (this.event(id).host !== me.id) admin();
        const e = this.eventFrom(await body(request));
        this.sql.exec("UPDATE events SET title = ?, place = ?, note = ?, at = ? WHERE id = ?", e.title, e.place, e.note, e.at, id);
        return this.changed("events");
      }
      case "DELETE events/:id": {
        if (this.event(id).host !== me.id) admin();
        this.sql.exec("UPDATE events SET cancelled = 1 WHERE id = ?", id);
        return this.changed("events");
      }
      case "PUT events/:id/rsvp": {
        this.event(id);
        const { answer } = await body(request);
        if (!["yes", "maybe", "no"].includes(answer)) refuse(400, "Yes, no or maybe?");
        this.sql.exec("INSERT INTO rsvps VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET answer = excluded.answer", id, me.id, answer);
        return this.changed("events");
      }
      case "GET watch": {
        if (request.headers.get("upgrade") !== "websocket") refuse(426, "WebSockets only");
        const { 0: theirs, 1: ours } = new WebSocketPair();
        this.ctx.acceptWebSocket(ours, [me.id]);
        return new Response(null, { status: 101, webSocket: theirs });
      }
      default: refuse(404, "There's nothing here");
    }
  }

  // MARK: Live updates

  tell(message) {
    const text = JSON.stringify(message);
    for (const socket of this.ctx.getWebSockets()) {
      try { socket.send(text); } catch { /* it's closing */ }
    }
  }
  changed(what) { this.tell({ changed: what }); return json({}); }
  webSocketMessage() { /* watchers have nothing to say */ }
  webSocketClose(socket, code) { try { socket.close(code === 1005 || code === 1006 ? 1000 : code); } catch { /* closed already */ } }

  // MARK: Members

  member(id) { return this.one("SELECT * FROM members WHERE id = ? AND NOT gone", id) ?? refuse(404, "They aren't in the club"); }
  hasDevice(id) { return !!this.one("SELECT 1 FROM tokens WHERE member = ? LIMIT 1", id); }
  room() { if (this.one("SELECT count(*) n FROM members WHERE NOT gone").n >= MAX_MEMBERS) refuse(409, "The club is full"); }

  async whoIs(request) {
    const token = /^Bearer ([\w-]{43})$/.exec(request.headers.get("authorization") ?? "")?.[1] ?? refuse(401, "You aren't in this club");
    return this.one("SELECT m.* FROM tokens t JOIN members m ON m.id = t.member WHERE t.hash = ? AND NOT m.gone", await hash(token))
      ?? refuse(401, "You aren't in this club any more");
  }

  async create(b) {
    if (this.one("SELECT 1 FROM club")) refuse(409, "That club exists");
    const name = text(b.name, 30, "Club name"), p = profile(b.me), member = crypto.randomUUID().toUpperCase(), token = secret(32), sum = await hash(token);
    this.sql.exec("INSERT INTO club VALUES (1, ?, ?, ?)", name, secret(), Date.now());
    this.sql.exec("INSERT INTO members (id, name, avatar, admin, joined) VALUES (?, ?, ?, 1, ?)", member, p.name, p.avatar, Date.now());
    this.sql.exec("INSERT INTO tokens VALUES (?, ?)", sum, member);
    return { club: b.id, name, member, token };
  }

  /// What a code opens: the club, or one member's own place in it.
  opens(club, code) {
    if (code === club.code) return {};
    const d = this.one("SELECT member FROM devices WHERE code = ? AND expires > ?", String(code), Date.now());
    if (d) return { member: this.member(d.member) };
    refuse(404, "That invite has expired. Ask for a new one.");
  }

  inviteInfo(club, code, event) {
    const { member } = this.opens(club, code);
    const e = event && this.one("SELECT title, place, at FROM events WHERE id = ? AND NOT cancelled", event);
    return {
      name: club.name,
      members: this.one("SELECT count(*) n FROM members WHERE NOT gone").n,
      device: member ? { id: member.id, name: member.name, avatar: member.avatar } : undefined,
      // Added by someone else, waiting for the real one to turn up.
      unclaimed: member ? [] : this.all("SELECT id, name, avatar FROM members WHERE NOT gone AND id NOT IN (SELECT member FROM tokens) ORDER BY name"),
      event: e || undefined,
    };
  }

  async join(club, b) {
    const token = secret(32), sum = await hash(token);      // first, so nothing can slip in between the checks below
    const { member: mine } = this.opens(club, b.code);
    let id = mine?.id;
    if (mine) {
      this.sql.exec("DELETE FROM devices WHERE code = ?", b.code);
    } else if (b.claim) {
      id = this.member(uuid(b.claim, "Member")).id;
      if (this.hasDevice(id)) refuse(409, "Somebody has already joined as them");
    } else {
      this.room();
      const p = profile(b);
      id = crypto.randomUUID().toUpperCase();
      this.sql.exec("INSERT INTO members (id, name, avatar, joined) VALUES (?, ?, ?, ?)", id, p.name, p.avatar, Date.now());
    }
    this.sql.exec("INSERT INTO tokens VALUES (?, ?)", sum, id);
    this.tell({ changed: "club" });
    return { club: b.id, name: club.name, member: id, token };
  }

  async remove(id) {
    const wasAdmin = this.member(id).admin;
    this.sql.exec("UPDATE members SET gone = 1, admin = 0 WHERE id = ?", id);
    this.sql.exec("DELETE FROM tokens WHERE member = ?", id);
    this.sql.exec("DELETE FROM devices WHERE member = ?", id);
    this.sql.exec("DELETE FROM rsvps WHERE member = ? AND event IN (SELECT id FROM events WHERE at > ?)", id, Date.now());
    for (const socket of this.ctx.getWebSockets(id)) socket.close(4001, "removed");
    const heir = this.one("SELECT id FROM members WHERE NOT gone AND id IN (SELECT member FROM tokens) ORDER BY admin DESC, joined LIMIT 1");
    if (!heir) { await this.close(); return json({}); }       // nobody left who could open it
    if (wasAdmin) this.sql.exec("UPDATE members SET admin = 1 WHERE id = ?", heir.id);
    return this.changed("club");
  }

  /// Deletes the club and everything in it.
  async close() {
    for (const socket of this.ctx.getWebSockets()) socket.close(4001, "closed");
    // Empties the tables rather than dropping them: this object may live on to answer the next request.
    for (const t of ["club", "members", "tokens", "devices", "games", "seats", "events", "rsvps"]) this.sql.exec(`DELETE FROM ${t}`);
  }

  overview(club, me) {
    const events = this.all("SELECT id, title, place, note, at, host FROM events WHERE NOT cancelled AND at > ? ORDER BY at LIMIT 100", Date.now() - 12 * HOUR);
    const answers = this.all("SELECT r.* FROM rsvps r JOIN members m ON m.id = r.member WHERE NOT m.gone");
    return {
      name: club.name,
      code: club.code,
      me: me.id,
      members: this.all("SELECT id, name, avatar, admin, id IN (SELECT member FROM tokens) AS joined FROM members WHERE NOT gone ORDER BY name COLLATE NOCASE")
        .map((m) => ({ ...m, admin: !!m.admin, joined: !!m.joined })),
      events: events.map((e) => ({ ...e, answers: Object.fromEntries(answers.filter((a) => a.event === e.id).map((a) => [a.member, a.answer])) })),
      live: this.all("SELECT id, match FROM games WHERE state = 'live' AND updated > ? ORDER BY date DESC LIMIT 20", Date.now() - STALE).map((g) => JSON.parse(g.match)),
    };
  }

  // MARK: Games

  /// The whole game after every dart. Sending all of it means a lost or repeated update does no harm, and undo is just another one.
  putGame(me, id, b) {
    const old = this.one("SELECT * FROM games WHERE id = ?", id), rev = whole(b.rev, "Revision");
    if (old && old.scorer !== me.id) refuse(403, "Somebody else is scoring that game");
    if (old && old.rev >= rev) return json({});
    if (!Array.isArray(b.seats) || !b.seats.length || b.seats.length > 8) refuse(400, "Players are missing");
    if (b.match?.id !== id) refuse(400, "Game isn't valid");
    const kind = text(b.kind, 20, "Game"), variant = text(b.variant, 60, "Version"), date = whole(b.date, "Date"), done = b.done === true;
    const seats = b.seats.map((s) => ({ ...profile(s), id: uuid(s.id, "Player"), place: whole(s.place, "Place"), score: whole(s.score, "Score"), darts: whole(s.darts, "Darts") }));
    if (new Set(seats.map((s) => s.id)).size !== seats.length) refuse(400, "Somebody is playing twice");
    // Nobody can put games in the future, where they would sit on top of the history.
    const played = Math.min(date, Date.now());
    this.ctx.storage.transactionSync(() => {
      this.sql.exec("INSERT OR REPLACE INTO games VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)", id, done ? "done" : "live", rev, me.id, played, Date.now(),
        kind, variant, b.race === true ? 1 : 0, JSON.stringify(b.match));
      this.sql.exec("DELETE FROM seats WHERE game = ?", id);
      if (done) seats.forEach((s, i) => this.sql.exec("INSERT INTO seats VALUES (?, ?, ?, ?, ?, ?, ?, ?)", id, i, s.id, s.name, s.avatar, s.place, s.score, s.darts));
    });
    this.tell({ live: b.match });
    if (done || old?.state === "done") this.tell({ changed: "games" });
    return json({});
  }

  /// Finished games, newest first. `before` is the last date and id of the page above.
  history(q) {
    const date = Number(q.get("before")) || Number.MAX_SAFE_INTEGER, id = q.get("id") ?? "";
    const games = this.all("SELECT id, date, kind, variant FROM games WHERE state = 'done' AND (date, id) < (?, ?) ORDER BY date DESC, id DESC LIMIT 31", date, id);
    const more = games.length > 30;
    return { more, games: games.slice(0, 30).map((g) => ({ ...g, seats: this.all(`${SEAT} WHERE s.game = ? ORDER BY s.place, s.seat`, g.id) })) };
  }

  /// League points from games with somebody to beat.
  table(since) {
    return { rows: this.all(`
      WITH played AS (SELECT s.*, count(*) OVER (PARTITION BY s.game) AS crowd, sum(s.place = 1) OVER (PARTITION BY s.game) AS firsts
                      FROM seats s JOIN games g ON g.id = s.game WHERE g.state = 'done' AND g.date >= ?)
      SELECT m.id, m.name, m.avatar, count(*) AS played, sum(p.place = 1 AND p.firsts = 1) AS won,
             sum(CASE WHEN p.place = 1 AND p.firsts = 1 THEN ${POINTS.win}
                      WHEN p.place = 1 THEN ${POINTS.second}
                      WHEN p.place = 2 AND p.crowd > 2 THEN ${POINTS.second}
                      ELSE ${POINTS.played} END) AS points
      FROM played p JOIN members m ON m.id = p.member AND NOT m.gone
      WHERE p.crowd > 1 GROUP BY m.id ORDER BY points DESC, won DESC, played, m.name COLLATE NOCASE`, since) };
  }

  /// The three best performances at each version of each game: fewest darts for a race, otherwise the highest score.
  records() {
    return { rows: this.all(`
      WITH tries AS (
        SELECT g.id AS game, g.date, g.kind, g.variant, g.race, s.member, s.name, s.avatar, CASE WHEN g.race THEN s.darts ELSE s.score END AS value
        FROM games g JOIN seats s ON s.game = g.id
        WHERE g.state = 'done' AND (NOT g.race OR (s.place = 1 AND (SELECT count(*) FROM seats x WHERE x.game = g.id AND x.place = 1) = 1))),
      best AS (SELECT *, row_number() OVER (PARTITION BY kind, variant ORDER BY CASE WHEN race THEN value ELSE -value END, date, member) AS rank
               FROM tries WHERE value > 0)
      SELECT b.game, b.date, b.kind, b.variant, b.member AS id, coalesce(m.name, b.name) AS name, coalesce(m.avatar, b.avatar) AS avatar, b.value
      FROM best b LEFT JOIN members m ON m.id = b.member WHERE rank <= 3 ORDER BY kind, variant, rank`) };
  }

  // MARK: Events

  event(id) { return this.one("SELECT * FROM events WHERE id = ? AND NOT cancelled", id) ?? refuse(404, "That's been cancelled"); }

  eventFrom(b) {
    const at = whole(b.at, "Time");
    if (at < Date.now() - HOUR) refuse(400, "That's in the past");
    if (at > Date.now() + 2 * 366 * 24 * HOUR) refuse(400, "That's too far ahead");
    return { title: text(b.title, 40, "Title"), place: text(b.place, 80, "Place", { optional: true }), note: text(b.note, 300, "Note", { optional: true }), at };
  }
}

/// People go by their current name and face, even in old games.
const SEAT = `SELECT s.member AS id, coalesce(m.name, s.name) AS name, coalesce(m.avatar, s.avatar) AS avatar, s.place, s.score, s.darts
              FROM seats s LEFT JOIN members m ON m.id = s.member`;

// MARK: - The front door

export default {
  async fetch(request, env) {
    try {
      const url = new URL(request.url), path = url.pathname.split("/").slice(1);
      if (url.pathname === "/.well-known/apple-app-site-association") return siteAssociation(env);
      if (path[0] === "j" && path.length === 2) return await landing(request, env, url, path[1]);
      if (path[0] !== "v1" || path[1] !== "clubs") return new Response("Flight Risk clubs", { status: url.pathname === "/" ? 200 : 404 });

      const [, , id, ...rest] = path;
      if (id === undefined) {
        if (request.method !== "POST") refuse(405, "POST only");
        await throttle(env.NEW_CLUBS, request);
        const fresh = env.CLUB.newUniqueId(), b = await body(request);
        return await env.CLUB.get(fresh).fetch("https://club/create", { method: "POST", body: JSON.stringify({ ...b, id: fresh.toString() }) });
      }
      const club = clubFor(env, id);
      if (["create", "join", "invite-info"].includes(rest[0])) {
        // The only things a stranger can reach.
        await throttle(env.STRANGERS, request);
        if (rest[0] === "join" && rest.length === 1 && request.method === "POST") {
          return await club.fetch("https://club/join", { method: "POST", body: JSON.stringify({ ...(await body(request)), id }) });
        }
        if (rest[0] === "invite-info" && rest.length === 2 && CODE.test(rest[1])) {
          return await club.fetch(`https://club/invite-info/${rest[1]}${url.search}`);
        }
        refuse(404, "There's nothing here");
      }
      return await club.fetch(new Request(`https://club/${rest.join("/")}${url.search}`, request));
    } catch (e) {
      if (e instanceof Refusal) return json({ error: e.message }, e.status);
      throw e;
    }
  },
};

function clubFor(env, id) {
  if (!CLUB.test(id)) refuse(404, "There's no such club");
  try { return env.CLUB.get(env.CLUB.idFromString(id)); } catch { refuse(404, "There's no such club"); }
}

async function throttle(limiter, request) {
  const { success } = await limiter.limit({ key: request.headers.get("cf-connecting-ip") ?? "unknown" });
  if (!success) refuse(429, "Slow down. Try again in a minute.");
}

/// Lets invite links open the app directly, once APPLE_TEAM_ID is set.
function siteAssociation(env) {
  if (!env.APPLE_TEAM_ID) return new Response("Not set up", { status: 404 });
  return json({ applinks: { details: [{ appIDs: [`${env.APPLE_TEAM_ID}.za.flightrisk`], components: [{ "/": "/j/*" }] }] } });
}

const escape = (s) => String(s).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

/// The page behind an invite link: what it's for, and a button that opens the app.
async function landing(request, env, url, ticket) {
  await throttle(env.STRANGERS, request);
  const [id, code] = ticket.split(".");
  let info = null;
  if (CLUB.test(id) && CODE.test(code ?? "")) {
    const event = url.searchParams.get("event") ?? "";
    const reply = await clubFor(env, id).fetch(`https://club/invite-info/${code}${CODE.test(event) ? "?event=" + event : ""}`);
    if (reply.ok) info = { ...(await reply.json()), event_id: CODE.test(event) ? event : "" };
  }
  const nonce = secret();
  const open = info && `flightrisk://join/${id}.${code}${info.event ? "?event=" + info.event_id : ""}`;
  const title = !info ? "This invite has expired" : info.device ? `Add this device to ${info.name}` : info.event ? info.event.title : `Join ${info.name}`;
  const line = !info ? "Ask whoever sent it for a new one."
    : info.device ? `You'll be ${info.device.avatar} ${info.device.name} here too. Don't pass this link on.`
    : info.event ? `Darts with ${info.name}${info.event.place ? ` at ${info.event.place}` : ""}. Are you in?`
    : `${info.members} member${info.members === 1 ? "" : "s"}. One dartboard. No mercy.`;
  const page = `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${escape(title)}</title><meta name="robots" content="noindex"><meta name="referrer" content="no-referrer">
<meta property="og:title" content="${escape(title)}"><meta property="og:description" content="${escape(line)}">
<style nonce="${nonce}">
body{margin:0;min-height:100vh;display:grid;place-items:center;background:linear-gradient(#2b0f54,#170a2b) fixed;color:#fff5db;font:600 18px/1.5 ui-rounded,system-ui,sans-serif;text-align:center}
main{padding:32px 24px;max-width:30rem}h1{font-size:2.3rem;line-height:1.1;margin:.4em 0;color:#ffd140;overflow-wrap:anywhere}.face{font-size:4.5rem}
a{display:block;margin:28px 0 14px;padding:16px;border-radius:16px;background:#2ee6a8;color:#170a2b;font-size:1.3rem;font-weight:900;text-decoration:none}
a.plain{background:none;color:#fff5db;border:2px solid #fff5db66;font-size:1rem}small{opacity:.8}time{display:block;font-size:1.3rem}
</style></head><body><main><div class="face">🎯</div><h1>${escape(title)}</h1>
${info?.event ? `<time id="at" datetime="${new Date(info.event.at).toISOString()}"></time>` : ""}<p>${escape(line)}</p>
${info ? `<a href="${escape(open)}">Open in Flight Risk</a>` : ""}
${info && env.INSTALL_URL ? `<a class="plain" href="${escape(env.INSTALL_URL)}">Get the app</a>` : ""}
${info ? "<small>Nothing happened? You need the app first. Install it, then come back to this link.</small>" : ""}
</main><script nonce="${nonce}">const t=document.getElementById("at");if(t)t.textContent=new Date(t.dateTime).toLocaleString([],{weekday:"long",day:"numeric",month:"long",hour:"2-digit",minute:"2-digit"})</script></body></html>`;
  return new Response(page, {
    status: info ? 200 : 404,
    headers: {
      "content-type": "text/html; charset=utf-8", "cache-control": "no-store", "referrer-policy": "no-referrer", "x-content-type-options": "nosniff",
      "content-security-policy": `default-src 'none'; style-src 'nonce-${nonce}'; script-src 'nonce-${nonce}'; base-uri 'none'; frame-ancestors 'none'`,
    },
  });
}
