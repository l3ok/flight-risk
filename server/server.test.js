import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { after, before, beforeEach, test } from "node:test";
import { createTestHarness } from "wrangler";

const server = createTestHarness({
  workers: [{ configPath: "./wrangler.jsonc", vars: { INSTALL_URL: "https://testflight.apple.com/join/abc", APPLE_TEAM_ID: "ABCDE12345" } }],
});
let address = 0;
before(() => server.listen());
after(() => server.close());
beforeEach(() => address++);        // each test calls from its own address

const uuid = () => randomUUID().toUpperCase();
async function call(method, path, { token, body } = {}) {
  const headers = { "cf-connecting-ip": `10.0.0.${address}` };
  if (token) headers.authorization = `Bearer ${token}`;
  const r = await server.fetch(`https://x.test${path}`, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  const raw = await r.text();
  let data; try { data = JSON.parse(raw); } catch { data = raw; }
  return { status: r.status, data };
}
async function ok(...args) { const r = await call(...args); assert.ok(r.status < 300, `${args[0]} ${args[1]}: ${r.status} ${JSON.stringify(r.data)}`); return r.data; }
async function no(status, ...args) { const r = await call(...args); assert.equal(r.status, status, JSON.stringify(r.data)); return r.data; }

/// A club with an admin and one more member per name.
async function club(...names) {
  const a = await ok("POST", "/v1/clubs", { body: { name: "The Oche", me: { name: "Ann", avatar: "🐸" } } });
  const c = { id: a.club, at: `/v1/clubs/${a.club}`, ann: a };
  c.code = (await ok("GET", c.at, { token: a.token })).code;
  for (const name of names) c[name.toLowerCase()] = await ok("POST", `${c.at}/join`, { body: { code: c.code, name, avatar: "🦆" } });
  return c;
}
let clock = 1;
const game = (players, { id = uuid(), done = true, kind = "x01", variant = "501, double out", race = true, date = Date.now(), rev = clock++ } = {}) =>
  ({ rev, done, kind, variant, race, date, match: { id, anything: true },
     seats: players.map(([who, place, darts = 30, score = 0]) => ({ id: who.member, name: "Old name", avatar: "🐸", place, darts, score })) });
const put = (c, who, g) => ok("PUT", `${c.at}/games/${g.match.id}`, { token: who.token, body: g });

test("joining takes a valid invite, and members need their token", async () => {
  const c = await club("Bob");
  const seen = await ok("GET", c.at, { token: c.bob.token });
  assert.deepEqual(seen.members.map((m) => [m.name, m.admin, m.joined]), [["Ann", true, true], ["Bob", false, true]]);
  assert.equal(seen.me, c.bob.member);
  await no(401, "GET", c.at);
  await no(401, "GET", c.at, { token: "x".repeat(43) });
  await no(404, "POST", `${c.at}/join`, { body: { code: "A".repeat(22), name: "Eve", avatar: "👻" } });
  await no(404, "POST", `${c.at}/join`, { body: { name: "Eve", avatar: "👻" } });
  await no(404, "GET", `/v1/clubs/${"0".repeat(64)}`, { token: c.bob.token });
  await no(404, "POST", `${c.at}/create`, { body: { name: "Mine now", me: { name: "Eve", avatar: "👻" } } });
  await no(400, "POST", `${c.at}/join`, { body: { code: c.code, name: "  ", avatar: "👻" } });
});

test("a token for one club is no use at another", async () => {
  const a = await club(), b = await club();
  await no(401, "GET", b.at, { token: a.ann.token });
});

test("a new invite kills the old one, and only an admin can make one", async () => {
  const c = await club("Bob");
  await no(403, "POST", `${c.at}/invite`, { token: c.bob.token });
  await ok("POST", `${c.at}/invite`, { token: c.ann.token });
  await no(404, "GET", `${c.at}/invite-info/${c.code}`);
  const fresh = (await ok("GET", c.at, { token: c.bob.token })).code;
  assert.equal((await ok("GET", `${c.at}/invite-info/${fresh}`)).name, "The Oche");
});

test("someone added without a phone can be claimed once", async () => {
  const c = await club();
  const { id } = await ok("POST", `${c.at}/members`, { token: c.ann.token, body: { name: "Gogo", avatar: "🦉" } });
  assert.deepEqual((await ok("GET", `${c.at}/invite-info/${c.code}`)).unclaimed.map((m) => m.name), ["Gogo"]);
  assert.equal((await ok("POST", `${c.at}/join`, { body: { code: c.code, claim: id } })).member, id);
  assert.deepEqual((await ok("GET", `${c.at}/invite-info/${c.code}`)).unclaimed, []);
  await no(409, "POST", `${c.at}/join`, { body: { code: c.code, claim: id } });
  await no(409, "POST", `${c.at}/join`, { body: { code: c.code, claim: c.ann.member } });
});

test("a second device is the same member, by a link that works once", async () => {
  const c = await club("Bob");
  const { code } = await ok("POST", `${c.at}/devices`, { token: c.bob.token });
  assert.equal((await ok("GET", `${c.at}/invite-info/${code}`)).device.name, "Bob");
  const ipad = await ok("POST", `${c.at}/join`, { body: { code } });
  assert.equal(ipad.member, c.bob.member);
  await ok("GET", c.at, { token: ipad.token });
  await ok("GET", c.at, { token: c.bob.token });
  await no(404, "POST", `${c.at}/join`, { body: { code } });
});

test("who may change whom", async () => {
  const c = await club("Bob", "Cat"), bob = `${c.at}/members/${c.bob.member}`, cat = `${c.at}/members/${c.cat.member}`;
  await ok("PATCH", bob, { token: c.bob.token, body: { name: "Bobby", avatar: "🤖" } });
  await no(403, "PATCH", cat, { token: c.bob.token, body: { name: "Smelly", avatar: "🐷" } });
  await no(403, "PATCH", bob, { token: c.bob.token, body: { admin: true } });
  await no(403, "DELETE", cat, { token: c.bob.token });
  await no(403, "PATCH", c.at, { token: c.bob.token, body: { name: "Bob's" } });
  await no(403, "DELETE", c.at, { token: c.bob.token });
  await no(409, "PATCH", `${c.at}/members/${c.ann.member}`, { token: c.ann.token, body: { admin: false } });
  await ok("DELETE", cat, { token: c.ann.token });
  await no(401, "GET", c.at, { token: c.cat.token });
  // The last admin leaves: somebody has to take over.
  await ok("DELETE", `${c.at}/members/${c.ann.member}`, { token: c.ann.token });
  const left = await ok("GET", c.at, { token: c.bob.token });
  assert.deepEqual(left.members.map((m) => [m.name, m.admin]), [["Bobby", true]]);
  // The last member leaves: the club goes.
  await ok("DELETE", bob, { token: c.bob.token });
  await no(404, "GET", c.at, { token: c.bob.token });
});

test("league points", async () => {
  const c = await club("Bob", "Cat"), { ann, bob, cat } = c;
  await put(c, ann, game([[ann, 1], [bob, 2]]));                                    // 3, 1
  await put(c, bob, game([[bob, 1], [ann, 2], [cat, 3]]));                          // 3, 2, 1
  await put(c, ann, game([[ann, 1], [bob, 1]], { kind: "countUp", variant: "8 rounds", race: false }));    // a draw: 2 each
  await put(c, cat, game([[cat, 1]]));                                              // alone: nothing
  await put(c, ann, game([[ann, 1], [cat, 2]], { done: false }));                   // still going: nothing
  await put(c, ann, game([[ann, 1], [cat, 2]], { date: Date.now() - 90 * 864e5 }));  // months ago
  const row = ({ rows }) => rows.map((r) => [r.name, r.played, r.won, r.points]);
  assert.deepEqual(row(await ok("GET", `${c.at}/table`, { token: cat.token })), [["Ann", 4, 2, 10], ["Bob", 3, 1, 6], ["Cat", 2, 0, 2]]);
  assert.deepEqual(row(await ok("GET", `${c.at}/table?since=${Date.now() - 30 * 864e5}`, { token: cat.token })), [["Ann", 3, 1, 7], ["Bob", 3, 1, 6], ["Cat", 1, 0, 1]]);
});

test("the hall of fame ranks races by darts, the rest by score, three deep", async () => {
  const c = await club("Bob"), { ann, bob } = c, points = { kind: "countUp", variant: "8 rounds", race: false };
  for (const [a, b] of [[40, 15], [22, 9], [31, 9], [18, 9]]) await put(c, ann, game([[ann, 1, a], [bob, 2, b]]));
  await put(c, ann, game([[ann, 1, 24, 300], [bob, 2, 24, 280]], points));
  await put(c, ann, game([[ann, 1, 24, 0]], points));
  const { rows } = await ok("GET", `${c.at}/records`, { token: bob.token });
  assert.deepEqual(rows.map((r) => [r.kind, r.name, r.value]), [["countUp", "Ann", 300], ["countUp", "Bob", 280], ["x01", "Ann", 18], ["x01", "Ann", 22], ["x01", "Ann", 31]]);
});

test("a live game shows, updates, finishes and can be undone", async () => {
  const c = await club("Bob"), { ann, bob } = c, id = uuid(), both = [[ann, 1], [bob, 2]];
  const live = async () => (await ok("GET", c.at, { token: bob.token })).live.map((m) => m.id);
  const done = async () => (await ok("GET", `${c.at}/games`, { token: bob.token })).games.map((g) => g.id);
  await put(c, ann, game(both, { id, done: false, rev: 1000 }));
  assert.deepEqual([await live(), await done()], [[id], []]);
  await put(c, ann, game(both, { id, rev: 1002 }));
  assert.deepEqual([await live(), await done()], [[], [id]]);
  await put(c, ann, game(both, { id, done: false, rev: 1001 }));       // late: ignored
  assert.deepEqual([await live(), await done()], [[], [id]]);
  await put(c, ann, game(both, { id, done: false, rev: 1003 }));       // undone
  assert.deepEqual([await live(), await done()], [[id], []]);
  assert.deepEqual((await ok("GET", `${c.at}/table`, { token: bob.token })).rows, []);
  await no(403, "PUT", `${c.at}/games/${id}`, { token: bob.token, body: game(both, { id, rev: 1004 }) });
  await no(403, "DELETE", `${c.at}/games/${id}`, { token: bob.token });
  await ok("DELETE", `${c.at}/games/${id}?rev=1005`, { token: ann.token });
  assert.deepEqual([await live(), await done()], [[], []]);
  await no(404, "GET", `${c.at}/games/${id}`, { token: ann.token });
});

test("bad games are turned away", async () => {
  const c = await club("Bob"), { ann, bob } = c, t = { token: ann.token };
  const bad = (edit) => { const g = game([[ann, 1], [bob, 2]]); edit(g); return no(400, "PUT", `${c.at}/games/${g.match?.id ?? uuid()}`, { ...t, body: g }); };
  await bad((g) => { g.seats = []; });
  await bad((g) => { g.seats[1].id = g.seats[0].id; });
  await bad((g) => { g.seats[0].darts = -1; });
  await bad((g) => { g.seats[0].id = "' OR 1=1"; });
  await bad((g) => { delete g.match; });
  await no(413, "PUT", `${c.at}/games/${uuid()}`, { ...t, body: { junk: "x".repeat(500_000) } });
});

test("history comes in pages with today's names", async () => {
  const c = await club("Bob"), { ann, bob } = c, at = Date.now() - 1e6;
  for (let i = 0; i < 35; i++) await put(c, ann, game([[bob, 2], [ann, 1]], { date: at + (i >> 1) }));      // pairs share a time
  const one = await ok("GET", `${c.at}/games`, { token: bob.token }), last = one.games.at(-1);
  const two = await ok("GET", `${c.at}/games?before=${last.date}&id=${last.id}`, { token: bob.token });
  assert.deepEqual([one.games.length, one.more, two.games.length, two.more], [30, true, 5, false]);
  assert.equal(new Set([...one.games, ...two.games].map((g) => g.id)).size, 35);
  assert.deepEqual(one.games[0].seats.map((s) => s.name), ["Ann", "Bob"]);
});

test("events and answers", async () => {
  const c = await club("Bob", "Cat"), at = Date.now() + 864e5, plan = { title: "Friday league", place: "Garage", at };
  const { id } = await ok("POST", `${c.at}/events`, { token: c.bob.token, body: plan });
  await ok("PUT", `${c.at}/events/${id}/rsvp`, { token: c.cat.token, body: { answer: "yes" } });
  await ok("PUT", `${c.at}/events/${id}/rsvp`, { token: c.cat.token, body: { answer: "maybe" } });
  await no(400, "PUT", `${c.at}/events/${id}/rsvp`, { token: c.cat.token, body: { answer: "perhaps" } });
  const [e] = (await ok("GET", c.at, { token: c.ann.token })).events;
  assert.deepEqual(e.answers, { [c.bob.member]: "yes", [c.cat.member]: "maybe" });
  assert.equal(e.host, c.bob.member);
  await no(403, "PATCH", `${c.at}/events/${id}`, { token: c.cat.token, body: plan });
  await no(400, "POST", `${c.at}/events`, { token: c.cat.token, body: { ...plan, at: Date.now() - 864e5 } });
  await ok("PATCH", `${c.at}/events/${id}`, { token: c.ann.token, body: { ...plan, title: "Saturday" } });
  assert.equal((await ok("GET", `${c.at}/invite-info/${c.code}?event=${id}`)).event.title, "Saturday");
  await ok("DELETE", `${c.at}/events/${id}`, { token: c.bob.token });
  await no(404, "PUT", `${c.at}/events/${id}/rsvp`, { token: c.cat.token, body: { answer: "yes" } });
});

test("watchers hear about every dart, until they're thrown out", async () => {
  const c = await club("Bob"), { ann, bob } = c;
  const r = await server.fetch(`https://x.test${c.at}/watch`, { headers: { upgrade: "websocket", authorization: `Bearer ${bob.token}` } });
  assert.equal(r.status, 101);
  const heard = []; let closed;
  const shut = new Promise((done) => r.webSocket.addEventListener("close", (e) => { closed = e.code; done(); }));
  r.webSocket.addEventListener("message", (e) => heard.push(e.data));
  r.webSocket.accept();
  const pong = new Promise((done) => r.webSocket.addEventListener("message", done, { once: true }));
  r.webSocket.send("ping");
  await pong;       // it travels apart from the games below, so nothing else fixes the order
  const id = uuid();
  await put(c, ann, game([[ann, 1], [bob, 2]], { id, done: false }));
  await put(c, ann, game([[ann, 1], [bob, 2]], { id }));
  await ok("DELETE", `${c.at}/members/${bob.member}`, { token: ann.token });
  await shut;
  assert.equal(heard[0], "pong");
  const told = heard.slice(1).map((x) => JSON.parse(x));
  assert.deepEqual(told.map((t) => t.live?.id ?? t.changed), [id, id, "games"]);
  assert.equal(closed, 4001);
  await no(401, "GET", `${c.at}/watch`);
});

test("strangers get slowed down", async () => {
  const start = () => call("POST", "/v1/clubs", { body: { name: "Spam", me: { name: "Eve", avatar: "👻" } } });
  const codes = []; for (let i = 0; i < 5; i++) codes.push((await start()).status);
  assert.deepEqual(codes, [201, 201, 201, 429, 429]);
});

test("the invite page is safe with hostile names", async () => {
  const a = await ok("POST", "/v1/clubs", { body: { name: `<img src=x onerror=1>"&`, me: { name: "Ann", avatar: "🐸" } } });
  const { code } = await ok("GET", `/v1/clubs/${a.club}`, { token: a.token });
  const page = await ok("GET", `/j/${a.club}.${code}`);
  assert.ok(!page.includes("<img"));
  assert.ok(page.includes(`href="flightrisk://join/${a.club}.${code}"`));
  assert.ok(page.includes("testflight.apple.com"));
  await no(404, "GET", `/j/${a.club}.nonsense`);
  assert.equal((await ok("GET", "/.well-known/apple-app-site-association")).applinks.details[0].appIDs[0], "ABCDE12345.za.flightrisk");
});
