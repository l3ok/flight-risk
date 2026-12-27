#!/usr/bin/env node
// Draws every theme's scenery and narrator as original SVG and renders them with Chromium (needs Playwright).
const path = require('path');
const fs = require('fs');
const os = require('os');
const { promisify } = require('util');
const execFile = promisify(require('child_process').execFile);
const OUT = path.join(__dirname, '..', 'FlightRisk', 'Art');

let seed = 7;
const rnd = (a = 0, b = 1) => { seed = (seed * 16807) % 2147483647; return a + (b - a) * (seed / 2147483647); };
const many = (n, f) => Array.from({ length: n }, (_, i) => f(i)).join('');
const lin = (id, stops, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}">${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</linearGradient>`;
const rad = (id, stops) => `<radialGradient id="${id}">${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</radialGradient>`;
const circle = (x, y, r, fill, extra = '') => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${extra}/>`;
const rect = (x, y, w, h, fill, extra = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" ${extra}/>`;
const stars = (n, h, colour = '#fff') => many(n, () => circle(rnd(0, 1600), rnd(0, h), rnd(1, 3.5), colour, `opacity="${rnd(.3, 1)}"`));

// ---------- Scenery: 1600 square, so both landscape and portrait crops keep the middle. ----------
const scenes = {
  pub() {
    const bricks = many(30, r => many(14, c => rect(c * 130 - (r % 2) * 65, r * 42, 124, 36, ['#4a1d24', '#53222a', '#43191f'][Math.floor(rnd(0, 3))])));
    const lamp = x => `<path d="M${x} 0 V330" stroke="#120810" stroke-width="7"/><path d="M${x - 70} 400 Q${x} 270 ${x + 70} 400Z" fill="#1f5a45" stroke="#0d2a20" stroke-width="6"/><path d="M${x - 62} 402 L${x - 420} 1500 H${x + 420} L${x + 62} 402Z" fill="url(#beam)" filter="url(#soft)"/><ellipse cx="${x}" cy="402" rx="62" ry="12" fill="#fff1b8"/>` + circle(x, 410, 90, 'url(#lampglow)');
    const bulbs = many(23, i => { const x = i * 72, y = 250 + Math.sin(i / 22 * Math.PI * 3) ** 2 * 60; const c = ['#ffd23f', '#ff5a5f', '#2ee6a8', '#4cc9f0'][i % 4];
      return `<path d="M${x} ${y - 16} v-10" stroke="#111" stroke-width="6"/>` + circle(x, y, 52, c, 'opacity=".55" filter="url(#glowblur)"') + circle(x, y, 15, c); });
    const bottles = many(19, i => { const x = 70 + i * 80 + rnd(-10, 10), h = rnd(90, 160), c = ['#1f6f4a', '#8a5a14', '#274b8a', '#7a1f3d'][i % 4];
      return rect(x, 1230 - h, 46, h, c, 'rx="12"') + rect(x + 14, 1185 - h, 18, 55, c, 'rx="5"') + rect(x + 7, 1230 - h * .6, 32, 34, '#e9dcc0', 'opacity=".8"') + rect(x + 8, 1236 - h, 7, h - 14, '#fff', 'opacity=".18"'); });
    return bricks + rect(0, 0, 1600, 1600, 'url(#shade)') + `<path d="M0 234 ${many(23, i => `L${i * 72} ${234 + Math.sin(i / 22 * Math.PI * 3) ** 2 * 60}`)}" stroke="#111" stroke-width="5" fill="none"/>` + bulbs
      + rect(0, 1040, 1600, 190, '#000', 'opacity=".25"') + bottles + rect(0, 1230, 1600, 10, '#c98d55') + rect(0, 1240, 1600, 18, '#8a5a32') + rect(0, 1258, 1600, 342, 'url(#wood)') + many(9, i => rect(i * 190 + 10, 1258, 6, 342, '#2a150a')) + lamp(330) + lamp(1270);
  },
  neon() {
    const grid = many(17, i => `<path d="M800 1100 L${-2400 + i * 400} 1600" stroke="#ff3df2" stroke-width="4"/>`) + many(9, i => rect(0, 1100 + (i * i) * 7.6 + 6, 1600, 3, '#ff3df2'));
    let x = 0, city = '';
    while (x < 1600) { const w = rnd(60, 130), h = rnd(90, 330); city += rect(x, 1100 - h, w, h, '#120a2e', 'stroke="#22e6ff" stroke-width="3"');
      city += many(14, () => rect(x + rnd(8, w - 18), 1100 - h + rnd(12, h - 20), 9, 14, rnd() < .5 ? '#22e6ff' : '#ffe95e', 'opacity=".75"')); x += w + 6; }
    const haze = (x, y, r, c) => circle(x, y, r, c, 'opacity=".28" filter="url(#haze)"');
    return rect(0, 0, 1600, 1600, 'url(#space)') + haze(380, 520, 330, '#22e6ff') + haze(900, 330, 300, '#ff3df2') + haze(1350, 760, 280, '#7a4dff') + stars(320, 1000) + circle(1250, 380, 230, 'url(#glow)') + circle(1250, 380, 130, 'url(#planet)')
      + `<ellipse cx="1250" cy="380" rx="240" ry="52" fill="none" stroke="#22e6ff" stroke-width="10" transform="rotate(-18 1250 380)" opacity=".8"/>`
      + `<g transform="translate(330 430) rotate(-12)"><path d="M-130 0 Q0 -70 150 0 Q0 44 -130 0Z" fill="#9fb4d8"/><ellipse cx="30" cy="-18" rx="48" ry="20" fill="#22e6ff"/><path d="M-130 -4 l-120 4 120 8z" fill="#ffe95e"/><path d="M-60 16 l-50 50 110 -40z" fill="#ff3df2"/></g>`
      + rect(0, 860, 1600, 240, 'url(#cityglow)') + city + rect(0, 1100, 1600, 500, '#12062a') + grid + rect(0, 1078, 1600, 44, '#22e6ff', 'opacity=".6" filter="url(#glowblur)"') + rect(0, 1096, 1600, 8, '#c9fbff');
  },
  pirate() {
    const waves = many(6, r => `<path d="M-80 ${1080 + r * 90} ${many(12, () => `q40 -${24 + r * 4} 80 0 t80 0`)} V1600 H-80Z" fill="${['#1f6f8f', '#19607f', '#14516f', '#10425e', '#0c344d', '#08263a'][r]}"/>`);
    const sails = (dx) => `<path d="M${dx} -330 q110 90 0 190 q-60 -20 -120 0 q50 -90 0 -190z M${dx} -120 q130 70 0 150 q-80 -25 -150 0 q60 -70 0 -150z" fill="#1c1420"/>`;
    const cloud = (x, y, k, c) => `<g transform="translate(${x} ${y}) scale(${k})" fill="${c}" opacity=".55" filter="url(#soft)"><ellipse rx="190" ry="24"/><ellipse cx="-50" cy="-22" rx="90" ry="30"/><ellipse cx="60" cy="-16" rx="70" ry="24"/></g>`;
    return rect(0, 0, 1600, 1600, 'url(#sunset)') + stars(90, 420, '#ffe9c2') + cloud(900, 520, 1.5, '#e58a6a') + cloud(1300, 640, 1.1, '#f2a65a') + cloud(200, 480, 1.2, '#a8506a') + cloud(700, 700, .9, '#f7bd77') + circle(430, 720, 300, 'url(#sunglow)') + circle(430, 720, 150, '#ffd873')
      + `<path d="M0 1080 Q180 830 300 960 Q380 880 520 1080Z" fill="#2b1b2e"/>`
      + `<g transform="translate(250 930)" stroke="#2b1b2e" fill="#2b1b2e"><path d="M0 0 q-10 -90 25 -170" stroke-width="18" fill="none"/>${many(5, i => `<path d="M25 -170 q${[-110, -60, 10, 80, 110][i]} ${[-20, -80, -100, -70, 10][i]} ${[-130, -90, 20, 110, 120][i]} ${[40, -30, -60, -10, 60][i]}" stroke-width="14" fill="none"/>`)}</g>`
      + `<g transform="translate(1180 1010)"><path d="M-260 0 L260 -20 L190 110 L-190 110Z M250 -18 L360 -80" fill="#1c1420" stroke="#1c1420" stroke-width="12"/>`
      + many(3, i => rect(-150 + i * 140, -370, 12, 370, '#1c1420')) + sails(-95) + sails(45) + sails(185)
      + `<path d="M-4 -370 h90 l-24 24 24 24 h-90z" fill="#111"/>` + circle(28, -346, 11, '#eee') + many(6, i => circle(-150 + i * 60, 40, 24, '#ffd873', 'opacity=".5" filter="url(#glowblur)"') + circle(-150 + i * 60, 40, 13, '#fff0b8')) + `</g>` + waves
      + many(34, i => rect(430 - rnd(20, 60 + i * 5), 1090 + i * 14, rnd(50, 130 + i * 4), 5, '#ffd873', `rx="3" opacity="${(.75 - i * .018).toFixed(2)}"`));
  },
  haunted() {
    const bat = (x, y, s) => `<path transform="translate(${x} ${y}) scale(${s})" d="M0 0 q-20 -30 -60 -22 q14 8 10 24 q-18 -10 -32 2 q28 4 34 30 q14 -18 30 -6 l6 -10 6 10 q16 -12 30 6 q6 -26 34 -30 q-14 -12 -32 -2 q-4 -16 10 -24 q-40 -8 -36 22z" fill="#0b1410"/>`;
    const tower = (x, w, h) => rect(x, 1100 - h, w, h, '#0d1a17') + `<path d="M${x - 14} ${1100 - h} L${x + w / 2} ${1100 - h - w * 1.1} L${x + w + 14} ${1100 - h}Z" fill="#081210"/>` + many(3, i => { const lit = i !== 1; return (lit ? rect(x + w / 2 - 24, 1100 - h + 30 + i * 90, 48, 64, '#c6ff7a', 'rx="20" opacity=".5" filter="url(#glowblur)"') : '') + rect(x + w / 2 - 13, 1100 - h + 40 + i * 90, 26, 44, lit ? '#e4ffb0' : '#0a1210', 'rx="13"'); });
    const stone = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s}) rotate(${rnd(-9, 9)})"><path d="M-50 80 V-30 a50 50 0 0 1 100 0 V80Z" fill="#40584f" stroke="#1c2a25" stroke-width="6"/><path d="M-22 -20 h44 M0 -42 v60" stroke="#1c2a25" stroke-width="9"/></g>`;
    return rect(0, 0, 1600, 1600, 'url(#murk)') + stars(90, 600, '#dfffe8') + circle(1180, 330, 300, 'url(#moonglow)') + circle(1180, 330, 145, '#e9ffd9')
      + circle(1130, 290, 30, '#cfe8c0') + circle(1225, 370, 45, '#cfe8c0') + `<g fill="#0b2a24" opacity=".8" filter="url(#soft)"><ellipse cx="1050" cy="420" rx="320" ry="26"/><ellipse cx="1400" cy="250" rx="260" ry="20"/></g>` + bat(1020, 300, 1.4) + bat(1300, 470, 1) + bat(350, 420, 1.8) + bat(520, 300, .8)
      + tower(200, 110, 380) + tower(330, 190, 270) + tower(540, 90, 440) + rect(180, 940, 480, 160, '#0d1a17')
      + `<path d="M0 1120 Q400 1030 800 1110 T1600 1090 V1600 H0Z" fill="#13241e"/>` + many(11, i => stone(90 + i * 150 + rnd(-30, 30), 1160 + rnd(-20, 60), rnd(.7, 1.3)))
      + many(7, () => `<ellipse cx="${rnd(0, 1600)}" cy="${rnd(1180, 1420)}" rx="${rnd(180, 380)}" ry="${rnd(30, 60)}" fill="#bfffe0" opacity=".22" filter="url(#haze)"/>`);
  },
  spy() {
    const cols = ['#ff6ba3', '#ffb22e', '#b8e040', '#47d6d1', '#8a3fa0'];
    const rays = many(24, i => { const a = i * 15 * Math.PI / 180, b = (i + 1) * 15 * Math.PI / 180, R = 1700;
      return `<path d="M800 620 Q${800 + 700 * Math.cos(a + .35)} ${620 + 700 * Math.sin(a + .35)} ${800 + R * Math.cos(a)} ${620 + R * Math.sin(a)} L${800 + R * Math.cos(b)} ${620 + R * Math.sin(b)} Q${800 + 700 * Math.cos(b + .35)} ${620 + 700 * Math.sin(b + .35)} 800 620Z" fill="${['#5b1766', '#7a1f6e', '#a12a72', '#4a1259'][i % 4]}"/>`; });
    const flower = (x, y, k, c, d) => `<g transform="translate(${x} ${y}) scale(${k}) rotate(${rnd(0, 60)})">${many(6, i => `<ellipse cx="0" cy="-58" rx="38" ry="52" fill="${c}" transform="rotate(${i * 60})"/>`)}${circle(0, 0, 34, d)}</g>`;
    const curtain = x => many(9, i => many(26, j => circle(x + i * 26, 20 + j * 34 + (i % 2) * 17, 11, cols[(i + j) % 5], 'opacity=".9"')));
    const lamp = (x, c, d) => `<g transform="translate(${x} 1040)">` + circle(0, -130, 190, c, 'opacity=".35" filter="url(#haze)"') + `<path d="M-46 -250 H46 L72 -40 H-72Z" fill="${d}" opacity=".85"/>` + circle(-8, -200, 24, c) + `<ellipse cx="14" cy="-140" rx="30" ry="36" fill="${c}"/><path d="M-60 -44 Q-40 -104 0 -84 Q44 -110 62 -44Z" fill="${c}"/><path d="M-32 -300 H32 L46 -250 H-46Z M-72 -40 H72 L34 40 H-34Z M-34 40 H34 L66 110 H-66Z" fill="#d9a441" stroke="#5a3410" stroke-width="6"/></g>`;
    const ball = circle(800, 300, 260, '#fff', 'opacity=".18" filter="url(#haze)"') + `<path d="M800 0 V170" stroke="#ddd" stroke-width="6"/>` + `<clipPath id="disco"><circle cx="800" cy="300" r="135"/></clipPath><g clip-path="url(#disco)">` + rect(660, 160, 280, 280, '#6c6f95') + many(9, r => many(9, c => rect(666 + c * 31, 166 + r * 31, 27, 27, ['#c9d2f0', '#8f95bd', '#ffffff', '#ff9cc4', '#9be8e5'][Math.floor(rnd(0, 5))], `opacity="${rnd(.45, 1)}"`))) + circle(840, 350, 170, 'url(#ballshade)') + '</g>';
    return rays + many(46, () => `<ellipse cx="${rnd(0, 1600)}" cy="${rnd(60, 1100)}" rx="${rnd(10, 24)}" ry="${rnd(7, 15)}" fill="#fff" opacity="${rnd(.12, .4)}"/>`) + ball
      + flower(330, 420, 1.5, '#ff6ba3', '#ffb22e') + flower(1290, 470, 1.7, '#ffb22e', '#ff6ba3') + flower(480, 760, .9, '#47d6d1', '#fff1d0') + flower(1110, 790, 1, '#b8e040', '#8a3fa0') + flower(1390, 850, .7, '#ff6ba3', '#fff1d0')
      + curtain(-20) + curtain(1410)
      + rect(0, 1150, 1600, 450, '#3a0f46') + many(5, r => many(18, c => { const w = 100 + r * 14, x = 800 + (c - 9) * w, y = 1150 + r * 74 + r * r * 5; return (r + c) % 2 ? rect(x, y, w, 80 + r * 10, cols[(c * 3 + r) % 5], 'opacity=".55"') : ''; }))
      + `<g stroke="#2a0b35" stroke-width="10" stroke-linejoin="round"><path d="M540 1210 L516 1290 M1060 1210 L1084 1290" stroke="#d9a441" stroke-width="20" stroke-linecap="round"/>` + many(3, i => `<path d="M${520 + i * 188} 1130 V960 Q${520 + i * 188} 890 ${590 + i * 188} 890 H${638 + i * 188} Q${708 + i * 188} 890 ${708 + i * 188} 960 V1130Z" fill="${['#ff7a2e', '#ff4f93', '#ff7a2e'][i]}"/>` + circle(614 + i * 188, 1000, 13, '#2a0b35')) + many(2, i => rect(522 + i * 280, 1096, 278, 84, '#ffb22e', 'rx="26"')) + rect(500, 1166, 600, 54, '#e0602a', 'rx="16"') + rect(436, 1010, 96, 214, '#ff9a3c', 'rx="46"') + rect(1068, 1010, 96, 214, '#ff9a3c', 'rx="46"') + '</g>'
      + lamp(330, '#ff5a8a', '#ffd9a0') + lamp(1270, '#b8e040', '#8fe6e2');
  },
  brit() {
    const paper = many(21, i => rect(i * 80, 0, 38, 1600, '#8a8f7e', 'opacity=".28"')) + many(20, c => many(12, r => `<path transform="translate(${c * 80 + 59} ${r * 100 + 40})" d="M0 18 V-4 M0 -4 q-13 -4 -10 -18 q10 2 10 14 q0 -12 10 -14 q3 14 -10 18" stroke="#6d7a68" stroke-width="3" fill="#a9ae97" opacity=".55"/>`));
    const damp = (x, y, r) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${r * .62}" fill="#4f5a3c" opacity=".4" filter="url(#soft)"/><ellipse cx="${x + 20}" cy="${y + 8}" rx="${r * .55}" ry="${r * .32}" fill="#343d28" opacity=".45" filter="url(#soft)"/>`;
    const terrace = many(6, i => { const x = 480 + i * 118; return rect(x, 700, 112, 190, ['#8a4a3c', '#7c4438', '#94523f'][i % 3]) + `<path d="M${x - 4} 704 L${x + 56} 630 L${x + 116} 704Z" fill="#3f4657"/>` + rect(x + 74, 612, 24, 62, '#6e3c32') + rect(x + 20, 740, 32, 44, i % 3 ? '#2b3448' : '#ffdf8a') + rect(x + 66, 800, 32, 90, ['#2f6b57', '#a33', '#345a9a'][i % 3]); });
    const rain = many(120, () => { const x = rnd(470, 1180), y = rnd(250, 850); return `<path d="M${x} ${y} l-8 36" stroke="#d8e6f5" stroke-width="3" opacity="${rnd(.25, .7)}"/>`; });
    const flags = many(15, i => { const x = 20 + i * 110, y = 96 + Math.sin(i / 14 * Math.PI * 2) ** 2 * 60; return `<g transform="translate(${x} ${y})"><path d="M0 0 H84 L42 96Z" fill="${['#c8313a', '#f4efe2', '#27407c'][i % 3]}" stroke="#1a2238" stroke-width="4"/></g>`; });
    const shirt = `<g transform="translate(1390 560)"><path d="M0 -150 q-4 -40 22 -40 q26 4 14 32 L0 -128 L-100 -78 M0 -128 L100 -78" stroke="#2a3040" stroke-width="9" fill="none"/>` + circle(0, 90, 250, '#fff', 'opacity=".28" filter="url(#haze)"')
      + `<path d="M-42 -112 L-118 -76 L-168 110 L-112 128 L-92 40 V310 H92 V40 L112 128 L168 110 L118 -76 L42 -112 Q0 -76 -42 -112Z" fill="#fdfdfb" stroke="#1a2238" stroke-width="10" stroke-linejoin="round"/><path d="M-42 -112 L-54 -58 L0 -80 L54 -58 L42 -112 M0 -78 V310" stroke="#1a2238" stroke-width="7" fill="none" stroke-linejoin="round"/>${many(5, i => circle(16, -30 + i * 66, 7, '#8fa3c4'))}`
      + many(3, i => `<path transform="translate(${[-170, 175, 150][i]} ${[-90, -40, 250][i]}) scale(${[1, .8, 1.1][i]})" d="M0 -40 Q4 -4 40 0 Q4 4 0 40 Q-4 4 -40 0 Q-4 -4 0 -40Z" fill="#fff"/>`) + '</g>';
    return rect(0, 0, 1600, 1600, '#b9b59b') + paper + damp(180, 170, 170) + damp(1330, 260, 130) + damp(330, 980, 120)
      + rect(440, 220, 760, 700, '#f4efe2', 'stroke="#1a2238" stroke-width="10"') + rect(470, 250, 700, 640, 'url(#drizzle)') + `<g fill="#8b96a8" opacity=".9" filter="url(#soft)"><ellipse cx="640" cy="370" rx="200" ry="56"/><ellipse cx="960" cy="330" rx="230" ry="64"/><ellipse cx="830" cy="470" rx="240" ry="44"/></g>` + terrace + rain + rect(808, 250, 24, 640, '#f4efe2') + rect(470, 470, 700, 20, '#f4efe2') + rect(410, 900, 820, 40, '#f4efe2', 'stroke="#1a2238" stroke-width="8"')
      + `<path d="M400 170 H1240 V200 H400Z" fill="#5a3a24"/><path d="M400 200 Q520 560 420 960 H300 Q360 560 320 200Z M1240 200 Q1120 560 1215 960 H1325 Q1270 560 1310 200Z" fill="#7a2f3a" stroke="#1a2238" stroke-width="8"/>`
      + `<path d="M0 96 ${many(15, i => `L${20 + i * 110} ${96 + Math.sin(i / 14 * Math.PI * 2) ** 2 * 60} h84 `)} L1600 96" stroke="#1a2238" stroke-width="5" fill="none"/>` + flags + shirt
      + `<g transform="translate(190 620)">` + circle(0, 0, 92, '#f4efe2', 'stroke="#1a2238" stroke-width="10"') + `<path d="M0 0 V-58 M0 0 L38 22" stroke="#1a2238" stroke-width="10" stroke-linecap="round"/>` + many(12, i => `<path d="M0 -78 V-68" stroke="#1a2238" stroke-width="6" transform="rotate(${i * 30})"/>`) + '</g>'
      + rect(0, 1230, 1600, 370, '#6d5a4a') + many(30, i => many(6, r => `<path d="M${i * 56 + (r % 2) * 28} ${1250 + r * 60} l28 22 -28 22 -28 -22z" fill="${r % 2 ? '#7d3b3b' : '#48566e'}" opacity=".6"/>`))
      + `<path d="M420 1240 V1070 Q420 1010 480 1010 H1120 Q1180 1010 1180 1070 V1240Z" fill="#7f8a5a" stroke="#1a2238" stroke-width="10"/><path d="M350 1290 V1130 Q350 1090 395 1090 Q440 1090 440 1130 V1160 H1160 V1130 Q1160 1090 1205 1090 Q1250 1090 1250 1130 V1290Z" fill="#93a068" stroke="#1a2238" stroke-width="10" stroke-linejoin="round"/><path d="M800 1012 V1160" stroke="#1a2238" stroke-width="6"/>`
      + `<g transform="translate(200 1190)"><rect x="-130" y="0" width="260" height="22" fill="#8a5a32" stroke="#1a2238" stroke-width="7"/><path d="M-100 22 V170 M100 22 V170" stroke="#1a2238" stroke-width="14"/><path d="M-62 0 V-86 H42 V0Z" fill="#f4efe2" stroke="#1a2238" stroke-width="8"/><path d="M42 -68 q44 0 40 28 q-4 28 -40 24" fill="none" stroke="#1a2238" stroke-width="12"/><path d="M-62 -52 H42" stroke="#c8313a" stroke-width="13"/><path d="M-36 -106 q-16 -24 0 -46 q16 -22 0 -46 M10 -106 q-16 -24 0 -46 q16 -22 0 -46" stroke="#fff" stroke-width="9" fill="none" opacity=".6" stroke-linecap="round"/></g>`;
  },
  braai() {
    const acacia = (x, y, k) => `<g transform="translate(${x} ${y}) scale(${k})" fill="#10241a" stroke="#10241a"><path d="M0 0 Q-6 -110 -70 -190 M0 0 Q4 -120 74 -200 M-2 -70 Q10 -140 0 -210" stroke-width="18" fill="none"/><path d="M-210 -190 Q-190 -262 -60 -250 Q20 -300 120 -252 Q210 -262 224 -196 Q120 -176 0 -190 Q-120 -174 -210 -190Z"/></g>`;
    const posts = `<g stroke="#fff6dc" stroke-width="16" stroke-linecap="round"><path d="M1120 1120 V500 M1330 1120 V500 M1120 850 H1330"/></g>` + [1120, 1330].map(x => rect(x - 22, 990, 44, 130, '#14724a', 'rx="12" stroke="#0c2a1c" stroke-width="6"')).join('');
    const flame = (x, h, w, c) => `<path d="M${x} ${1232 - h} q${w * .2} ${h * .3} ${w * .7} ${h * .55} q${w * .35} ${h * .3} -${w * .25} ${h * .45} h-${w * .9} q-${w * .6} -${h * .2} -${w * .2} -${h * .5} q${w * .1} ${h * .12} ${w * .22} ${h * .14} q-${w * .05} -${h * .35} ${w * .43} -${h * .64}z" fill="${c}"/>`;
    const wors = `<g transform="translate(470 1176)" fill="none" stroke-linecap="round"><path d="M0 0 a24 10 0 1 1 46 4 a46 18 0 1 1 -88 -8 a68 26 0 1 1 132 10" stroke="#3a140c" stroke-width="27"/><path d="M0 0 a24 10 0 1 1 46 4 a46 18 0 1 1 -88 -8 a68 26 0 1 1 132 10" stroke="#a8482a" stroke-width="17"/></g>`;
    const chop = x => `<g transform="translate(${x} 1178)"><path d="M-62 4 Q-66 -34 -14 -34 Q30 -36 44 -8 L92 -16 V4 L44 12 Q20 28 -30 22 Q-58 18 -62 4Z" fill="#8a3a22" stroke="#3a140c" stroke-width="7"/><path d="M44 -6 L90 -14 V2 L44 8Z" fill="#f3e2c4"/><path d="M-34 -22 L-18 14 M-6 -26 L10 12" stroke="#3a140c" stroke-width="7"/></g>`;
    // The East Rand skyline: flat-topped mine dumps and the headgear of an old shaft.
    const dumps = `<path d="M0 1000 L120 850 H420 L540 960 L640 800 H1010 L1160 960 L1250 880 H1600 V1200 H0Z" fill="#6a3b4c"/><path d="M640 800 H1010 L1160 960 L1110 1010 L980 850 L900 960 L820 840 L740 960 L690 860 L560 1000 L540 960Z M120 850 H420 L500 925 L400 900 L330 980 L260 890 L170 970Z" fill="#8f5455"/>`;
    const headgear = `<g transform="translate(905 1050)" stroke="#2a1830" stroke-width="13" fill="none" stroke-linecap="round" stroke-linejoin="round"><path d="M-60 0 L-34 -420 H34 L60 0 M34 -420 L190 0 M-56 -70 L48 -190 M56 -70 L-48 -190 M-46 -190 L42 -310 M46 -190 L-42 -310 M-50 -190 H50 M-42 -310 H42 M66 -330 L70 0"/><circle cx="-24" cy="-452" r="44"/><circle cx="46" cy="-452" r="44"/><path d="M-24 -496 V-408 M-68 -452 H20 M46 -496 V-408 M2 -452 H90" stroke-width="7"/></g>`;
    const bakkie = `<g transform="translate(1235 1180)" stroke="#0c2a1c" stroke-width="10" stroke-linejoin="round"><ellipse cx="0" cy="66" rx="290" ry="20" fill="#08160e" opacity=".55" stroke="none"/><path d="M-262 40 V-66 H-20 L22 -146 H140 Q160 -146 172 -120 L198 -62 L256 -44 Q270 -38 270 -20 V40Z" fill="#e9e2cf"/><path d="M34 -66 L62 -124 H100 V-66Z M116 -124 H138 L164 -66 H116Z" fill="#7fb3c9" stroke-width="7"/><path d="M108 -140 V36 M-20 -66 V36 M-262 -40 H-20" stroke-width="6" fill="none"/><path d="M-200 -6 h70 M190 -10 h60" stroke="#b5562f" stroke-width="14" stroke-linecap="round" opacity=".7"/>${rect(244, -34, 24, 24, '#ffe08a', 'rx="5" stroke-width="6"')}${[-170, 180].map(x => circle(x, 40, 48, '#1a1a1e') + circle(x, 40, 20, '#b9b3a8', 'stroke-width="6"')).join('')}</g>`;
    const trophy = `<g transform="translate(1180 1274)" stroke="#5a3410" stroke-width="6" stroke-linejoin="round"><path d="M-24 -72 q-26 2 -18 24 q6 14 24 14 M24 -72 q26 2 18 24 q-6 14 -24 14" fill="none"/><path d="M-26 -80 H26 Q26 -32 0 -26 Q-26 -32 -26 -80Z" fill="#ffc52e"/><path d="M-6 -28 H6 V-12 H-6Z M-22 -12 H22 V2 H-22Z" fill="#d9a441"/></g>`;
    return rect(0, 0, 1600, 1600, 'url(#veld)') + stars(70, 330, '#fff2cf') + circle(420, 790, 360, 'url(#sunglow)') + circle(420, 790, 150, '#ffe08a')
      + `<g fill="#ff9d6a" opacity=".6" filter="url(#soft)"><ellipse cx="980" cy="430" rx="300" ry="22"/><ellipse cx="1200" cy="480" rx="220" ry="18"/><ellipse cx="260" cy="520" rx="240" ry="18"/></g>`
      + dumps + headgear
      + acacia(120, 1080, 1.05) + `<path d="M0 1060 Q400 1010 820 1050 T1600 1040 V1600 H0Z" fill="#1c5a35"/>` + many(8, i => `<path d="M${i * 230 - 60} 1600 L${i * 150 + 260} 1050 h75 L${i * 230 + 60} 1600Z" fill="#2a7344" opacity=".5"/>`) + posts + bakkie
      + `<ellipse cx="560" cy="1560" rx="430" ry="40" fill="#08160e" opacity=".6"/><path d="M330 1290 L270 1580 M790 1290 L850 1580" stroke="#1a1412" stroke-width="24"/>`
      + circle(560, 1150, 340, '#ff7a2e', 'opacity=".4" filter="url(#haze)"')
      + many(7, i => flame(300 + i * 84, [150, 220, 170, 260, 190, 230, 150][i], 90, '#ff6a2a')) + many(6, i => flame(350 + i * 82, [100, 130, 150, 120, 150, 100][i], 58, '#ffc83a'))
      + rect(262, 1196, 596, 14, '#d9d3c8') + many(19, i => rect(276 + i * 31, 1186, 8, 26, '#b9b3a8')) + wors + chop(660) + chop(345)
      + `<path d="M250 1212 H870 Q860 1390 560 1400 Q260 1390 250 1212Z" fill="#2a2320" stroke="#120d0b" stroke-width="10"/>` + many(16, i => circle(300 + i * 35, 1232 + (i % 3) * 7, 13, i % 2 ? '#ff7a2e' : '#ffb03a')) + `<path d="M290 1290 Q560 1340 830 1290" stroke="#4a3d36" stroke-width="10" fill="none"/>`
      + `<g transform="translate(1180 1390)"><rect x="-130" y="-70" width="260" height="190" rx="16" fill="#e8483a" stroke="#0c2a1c" stroke-width="10"/><rect x="-146" y="-116" width="292" height="60" rx="16" fill="#fff6dc" stroke="#0c2a1c" stroke-width="10"/><path d="M-90 -40 q90 70 180 0" fill="none" stroke="#0c2a1c" stroke-width="14"/></g>` + trophy
      + `<g transform="translate(1410 1470) rotate(-24)"><ellipse rx="112" ry="66" fill="#f4efe2" stroke="#0c2a1c" stroke-width="10"/><path d="M-106 -16 Q0 -66 106 -16 Q60 -58 0 -61 Q-60 -58 -106 -16Z M-106 16 Q0 66 106 16 Q60 58 0 61 Q-60 58 -106 16Z" fill="#14724a"/><path d="M-108 0 H108" stroke="#0c2a1c" stroke-width="5"/></g>`;
  },
  // A hill of semis and street lights in Chatsworth, the takeaway, and a boxy old coupe going sideways.
  bimmer() {
    const wall = ['#c98a5a', '#d9b36a', '#7fa7b8', '#b8707a', '#8fb08a', '#c9b7a0'];
    const house = (x, y, k, i) => `<g transform="translate(${x} ${y}) scale(${k})" stroke="#0a0d1e" stroke-width="6">` + rect(0, 0, 150, 96, wall[i % 6]) + `<path d="M-12 4 L28 -46 H122 L162 4Z" fill="${['#5a2430', '#3a3f58', '#4a3a30'][i % 3]}"/>`
      + rect(16, 24, 34, 32, i % 3 ? '#ffdf8a' : '#26304f') + rect(100, 24, 34, 32, i % 4 ? '#ffc861' : '#26304f') + rect(62, 36, 26, 60, '#3a2430') + (i % 5 ? '' : `<path d="M126 -50 V-84 M112 -80 H140 M116 -70 H136" fill="none" stroke-width="5"/>`) + '</g>';
    const row = (y, k, n, off) => many(n, i => house(off + i * 172 * k, y + Math.sin((off + i * 172 * k) / 1600 * Math.PI) * -70, k, i * 5 + Math.round(y)));
    const lamp = (x, y, k) => `<g transform="translate(${x} ${y}) scale(${k})">` + circle(60, -300, 170, '#ffb64a', 'opacity=".3" filter="url(#haze)"') + `<path d="M0 0 V-300 Q0 -326 26 -326 H70" stroke="#1a2036" stroke-width="13" fill="none"/><path d="M44 -330 H92 L84 -312 H50Z" fill="#ffe2a0"/></g>`;
    const palm = (x, y, k) => `<g transform="translate(${x} ${y}) scale(${k})"><path d="M0 0 Q-22 -200 14 -390" stroke="#0b1020" stroke-width="26" fill="none"/>${many(8, i => `<path d="M14 -390 Q${14 + 120 * Math.cos(i * .785)} ${-470 + 60 * Math.sin(i * .785)} ${14 + 190 * Math.cos(i * .785)} ${-370 + 110 * Math.sin(i * .785)} Q${14 + 90 * Math.cos(i * .785)} ${-420 + 60 * Math.sin(i * .785)} 14 -390Z" fill="#0f1a2a"/>`)}</g>`;
    const shop = `<g transform="translate(1130 820)" stroke="#0a0d1e" stroke-width="9" stroke-linejoin="round">` + rect(0, 0, 400, 290, '#d9574a') + rect(26, 116, 226, 174, '#ffd98a') + rect(280, 116, 92, 174, '#3a2230') + `<path d="M-16 84 H416 L396 132 H4Z" fill="#fff4dc"/>` + many(6, i => `<path d="M${-16 + i * 72} 84 h36 l${i < 3 ? 2 : -2} 48 h-34Z" fill="#2f7fc4" stroke="none"/>`)
      + rect(-6, -76, 412, 122, '#141a35', 'rx="12"') + `<text x="200" y="-20" font-family="DejaVu Sans" font-weight="bold" font-size="44" text-anchor="middle" fill="#ffc238" stroke="none">BUNNY CHOW</text><text x="200" y="26" font-family="DejaVu Sans" font-weight="bold" font-size="27" text-anchor="middle" fill="#7fd0ff" stroke="none">QUARTER · HALF · FULL</text>`
      + `<path d="M60 290 V214 H222 V290Z" fill="#8a4a2c" stroke-width="6"/><path d="M96 214 V170 Q96 156 110 156 H166 Q182 156 182 170 V214Z" fill="#d99a4e" stroke-width="6"/><path d="M104 172 Q138 146 174 172 Q160 188 138 184 Q116 188 104 172Z" fill="#a8401f" stroke-width="5"/></g>`;
    const wheel = (x, spin) => circle(x, 0, 78, '#101116', 'stroke="#05060d" stroke-width="9"') + circle(x, 0, 52, '#c9d2e0', 'stroke="#05060d" stroke-width="6"') + many(10, i => `<path d="M${x} 0 L${x + 48 * Math.cos(i * .628 + spin)} ${48 * Math.sin(i * .628 + spin)}" stroke="#59647a" stroke-width="7"/>`) + circle(x, 0, 13, '#59647a');
    const car = `<g transform="translate(790 1375) rotate(-3)"><ellipse cx="0" cy="84" rx="490" ry="26" fill="#02030a" opacity=".6"/>`
      + `<g stroke="#05060d" stroke-width="10" stroke-linejoin="round"><path d="M-470 20 V-92 Q-470 -118 -440 -122 L-262 -138 L-168 -256 Q-156 -270 -136 -270 H92 Q112 -270 126 -256 L222 -136 L446 -112 Q474 -108 476 -84 V20 Q476 38 456 38 H-450 Q-470 38 -470 20Z" fill="#d8262f"/>`
      + `<path d="M-226 -140 L-150 -238 Q-144 -246 -132 -246 H-50 V-140Z M-28 -140 V-246 H84 Q96 -246 104 -238 L180 -140Z" fill="#1b2748" stroke-width="8"/><path d="M-200 -140 L-128 -236 M20 -140 L70 -240" stroke="#5f7fb5" stroke-width="9" opacity=".6"/>`
      + `<path d="M-39 -138 V36 M186 -136 V-40" fill="none" stroke-width="6"/><path d="M-466 -44 H472" stroke="#7a0f18" stroke-width="7"/><path d="M-86 -104 h34" stroke-width="9" stroke-linecap="round"/><path d="M-440 -120 V-134 M-366 -126 V-138" stroke-width="16"/><path d="M-476 -130 H-330 L-342 -152 H-484Z" fill="#a8161f"/>`
      + `<path d="M390 -18 H486 V34 H372Z M-480 -10 H-392 V38 H-474Z" fill="#1a1c26" stroke-width="7"/>` + rect(438, -96, 36, 42, '#fff3c0', 'rx="8" stroke-width="7"') + rect(-470, -96, 30, 40, '#ff7a3a', 'rx="4" stroke-width="7"') + '</g>'
      + ['#5fc0ff', '#2a3f9a', '#ffffff'].map((c, i) => `<path d="M-${436 - i * 4} ${-22 + i * 13} H-392 M-200 ${-22 + i * 13} H196" stroke="${c}" stroke-width="10"/>`).join('')
      + `<g transform="translate(-296 30)">${circle(0, 0, 96, '#05060d')}${wheel(0, .2)}</g><g transform="translate(290 30)">${circle(0, 0, 96, '#05060d')}<g transform="scale(.86 1)">${wheel(0, .5)}</g></g></g>`;
    const smoke = many(26, i => circle(rnd(-40, 620), rnd(1250, 1500), rnd(60, 150), ['#e9eefc', '#c5cdea', '#aab4dc'][i % 3], `opacity="${rnd(.12, .3)}" filter="url(#soft)"`));
    return rect(0, 0, 1600, 1600, 'url(#durban)') + stars(90, 520) + circle(1290, 250, 180, '#fff', 'opacity=".16" filter="url(#haze)"') + circle(1290, 250, 72, '#f4f0dc') + circle(1318, 236, 64, '#1d1f50', 'opacity=".9"')
      + `<path d="M0 760 Q420 560 860 660 T1600 600 V1200 H0Z" fill="#161b3c"/>` + many(70, () => circle(rnd(0, 1600), rnd(700, 800), rnd(2, 5), '#ffd98a', `opacity="${rnd(.4, 1)}"`))
      + `<path d="M0 860 Q800 740 1600 860 V1300 H0Z" fill="#1c2547"/>` + row(840, .62, 16, -40) + `<path d="M0 960 Q800 850 1600 960 V1300 H0Z" fill="#202c4c"/>` + row(975, .86, 12, -70) + `<path d="M0 1080 H1600 V1300 H0Z" fill="#26304a"/>`
      + palm(90, 1110, 1) + shop + lamp(330, 1120, 1.25) + lamp(940, 1120, 1.25)
      + rect(0, 1108, 1600, 26, '#7c8399') + rect(0, 1134, 1600, 466, 'url(#tar)') + many(140, () => circle(rnd(0, 1600), rnd(1150, 1600), rnd(1, 3), '#8890b0', 'opacity=".35"'))
      + `<g fill="none" stroke="#07080f" opacity=".8"><ellipse cx="800" cy="1455" rx="640" ry="105" stroke-width="24"/><ellipse cx="830" cy="1462" rx="560" ry="80" stroke-width="18"/><ellipse cx="760" cy="1450" rx="700" ry="122" stroke-width="12"/></g>`
      + `<path d="M1262 1290 L1700 1210 V1440Z" fill="url(#headlight)"/>` + car + smoke;
  },
};
const blur = (id, d) => `<filter id="${id}" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="${d}"/></filter>`;
const sceneDefs = blur('soft', 10) + blur('glowblur', 16) + blur('haze', 60) + lin('beam', [[0, '#ffe9a8', .34], [1, '#ffe9a8', 0]]) + rad('lampglow', [[0, '#fff1b8', .9], [1, '#fff1b8', 0]])
  + lin('cityglow', [[0, '#ff3df2', 0], [1, '#ff3df2', .55]]) + `<radialGradient id="vignette" r=".75"><stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".55"/></radialGradient>`
  + lin('shade', [[0, '#12061c', .75], [.5, '#12061c', .25], [1, '#12061c', .7]]) + lin('wood', [[0, '#5b3119'], [1, '#24100a']])
  + lin('space', [[0, '#05031a'], [.6, '#1b0b45'], [1, '#4a1262']]) + rad('glow', [[0, '#ff3df2', .5], [1, '#ff3df2', 0]]) + lin('planet', [[0, '#ff9bf7'], [1, '#4a1a9a']], 1, 1)
  + lin('sunset', [[0, '#17153b'], [.35, '#5a2a5e'], [.6, '#c8553d'], [.72, '#f2a65a']]) + rad('sunglow', [[0, '#ffd873', .7], [1, '#ffd873', 0]])
  + lin('murk', [[0, '#04100f'], [.65, '#123a32'], [1, '#1d4a3a']]) + rad('moonglow', [[0, '#c6ff9a', .45], [1, '#c6ff9a', 0]])
  + rad('ballshade', [[.55, '#2a0f3a', 0], [1, '#2a0f3a', .75]]) + lin('drizzle', [[0, '#6f7c92'], [1, '#b8c2cf']])
  + lin('veld', [[0, '#1c1440'], [.22, '#6a2a5a'], [.42, '#e0603a'], [.6, '#ffb84a']])
  + lin('durban', [[0, '#080a20'], [.3, '#1d1f50'], [.5, '#6a3a7a']]) + lin('tar', [[0, '#2c3044'], [1, '#12141f']]) + lin('headlight', [[0, '#fff3c0', .7], [1, '#fff3c0', 0]], 1, 0);

// ---------- Narrators: 512 square, four moods each. ----------
const INK = '#170a2b';
const eyes = (mood, xs, y, r, white = '#fff', pupil = INK) => xs.map((x, i) => {
  const R = mood === 'shocked' ? r * 1.18 : r, dy = mood === 'sad' ? R * .4 : mood === 'shocked' ? 0 : R * .15;
  return circle(x, y, R, white, `stroke="${INK}" stroke-width="10"`) + circle(x + (i ? -R * .08 : R * .15), y + dy, mood === 'shocked' ? R * .24 : R * .45, pupil) + circle(x + (i ? -R * .2 : R * .04), y + dy - R * .2, R * .13, '#fff'); }).join('');
const brows = (mood, xs, y, w, colour) => {
  const slope = { idle: 5, happy: -7, shocked: -8, sad: 20 }[mood], lift = mood === 'shocked' ? -22 : mood === 'sad' ? 6 : 0;
  const mid = xs.length === 1 ? 256 : (xs[0] + xs[1]) / 2;
  return xs.map((x, i) => { const left = x < mid, cock = mood === 'idle' && i === 1 ? -10 : 0;   // one raised eyebrow at rest
    return `<path d="M${x - w} ${y + lift + cock + (left ? -slope : slope)} L${x + w} ${y + lift + cock + (left ? slope : -slope)}" stroke="${colour}" stroke-width="20" stroke-linecap="round" fill="none"/>`; }).join('');
};
const mouth = (mood, x, y, w, inside = INK, line = INK) => ({
  happy: `<path d="M${x - w} ${y} Q${x} ${y + w * 1.5} ${x + w} ${y}Z" fill="${inside}" stroke="${line}" stroke-width="8" stroke-linejoin="round"/><path d="M${x - w * .45} ${y + w * .55} Q${x} ${y + w * .3} ${x + w * .45} ${y + w * .55} Q${x} ${y + w * .85} ${x - w * .45} ${y + w * .55}Z" fill="#ff8fa3"/>`,
  shocked: `<ellipse cx="${x}" cy="${y + w * .3}" rx="${w * .5}" ry="${w * .65}" fill="${inside}" stroke="${line}" stroke-width="8"/>`,
  sad: `<path d="M${x - w * .8} ${y + w * .5} Q${x} ${y - w * .35} ${x + w * .8} ${y + w * .5}" stroke="${line}" stroke-width="18" fill="none" stroke-linecap="round"/>`,
  idle: `<path d="M${x - w * .8} ${y + w * .15} Q${x + w * .1} ${y + w * .55} ${x + w * .8} ${y - w * .05}" stroke="${line}" stroke-width="18" fill="none" stroke-linecap="round"/>`,
}[mood]);
const board = (cx, cy, r, a, b, c, d) => circle(cx, cy, r * 1.07, INK) + [[r, a, b], [r * .84, c, d], [r * .6, a, b], [r * .44, c, d]].map(([R, x, y]) => many(20, i => {
  const p = k => { const t = (k * 18 - 99) * Math.PI / 180; return `${cx + R * Math.cos(t)} ${cy + R * Math.sin(t)}`; };
  return `<path d="M${cx} ${cy} L${p(i)} A${R} ${R} 0 0 1 ${p(i + 1)}Z" fill="${i % 2 ? y : x}"/>`; })).join('');

const narrators = {
  pub: mood => board(256, 268, 224, '#ff5a5f', '#2ee6a8', '#2a2233', '#fff4dc') + circle(256, 268, 36, '#ff5a5f')
    + eyes(mood, [190, 322], 208, 62) + brows(mood, [185, 327], 128, 46, INK) + mouth(mood, 256, 330, 92),
  neon: mood => `<path d="M256 96 V40" stroke="#22e6ff" stroke-width="12"/>` + circle(256, 38, 22, mood === 'sad' ? '#4a6' : '#ff3df2')
    + rect(56, 180, 44, 130, '#ff3df2', `rx="18" stroke="${INK}" stroke-width="10"`) + rect(412, 180, 44, 130, '#ff3df2', `rx="18" stroke="${INK}" stroke-width="10"`)
    + rect(86, 96, 340, 370, '#9fb4d8', `rx="90" stroke="${INK}" stroke-width="14"`) + rect(108, 118, 296, 90, '#fff', 'rx="50" opacity=".25"')
    + rect(116, 160, 280, 150, '#0b0a24', 'rx="56" stroke="#22e6ff" stroke-width="10"')
    + eyes(mood, [192, 320], 236, 40, '#22e6ff', '#0b0a24') + brows(mood, [192, 320], 178, 38, '#ff3df2')
    + rect(150, 336, 212, 96, '#0b0a24', 'rx="26"') + mouth(mood, 256, 352, 62, '#123', '#22e6ff')
    + [130, 382].map(x => circle(x, 440, 9, '#ffe95e')).join(''),
  pirate: mood => `<path d="M112 250 Q96 470 256 500 Q416 470 400 250 Q340 330 256 320 Q172 330 112 250Z" fill="#3a2418" stroke="${INK}" stroke-width="12"/>`
    + circle(256, 248, 148, '#e7b07e', `stroke="${INK}" stroke-width="12"`)
    + eyes(mood, [200], 240, 40) + brows(mood, [200], 182, 36, '#3a2418')
    + `<path d="M108 170 L404 262" stroke="${INK}" stroke-width="14"/>` + `<path d="M270 204 q50 -16 96 16 q-8 66 -52 66 q-46 -4 -44 -82z" fill="${INK}"/>`
    + `<path d="M170 318 q45 -36 86 -6 q41 -30 86 6 q-44 4 -86 18 q-42 -14 -86 -18z" fill="#3a2418"/>` + circle(256, 292, 30, '#d9936a', `stroke="${INK}" stroke-width="8"`)
    + mouth(mood, 256, 368, 58, '#2a0d0d', '#f3e2c4') + (mood === 'happy' ? rect(238, 370, 26, 26, '#ffd23f') : '')
    + `<path d="M60 172 Q96 96 176 108 Q196 20 256 20 Q316 20 336 108 Q416 96 452 172 Q360 138 256 142 Q152 138 60 172Z" fill="#241a30" stroke="#f2b84b" stroke-width="10" stroke-linejoin="round"/>`
    + circle(256, 84, 24, '#f3e2c4') + circle(247, 80, 6, INK) + circle(265, 80, 6, INK) + `<path d="M222 108 L290 128 M290 108 L222 128" stroke="#f3e2c4" stroke-width="10" stroke-linecap="round"/>`
    + circle(108, 300, 24, 'none', 'stroke="#ffd23f" stroke-width="10"'),
  haunted: mood => `<path d="M96 250 Q96 60 256 60 Q416 60 416 250 V470 q-40 -44 -80 0 q-40 -44 -80 0 q-40 -44 -80 0 q-40 -44 -80 0Z" fill="#e4fff3" stroke="#2f6b57" stroke-width="14" stroke-linejoin="round"/>`
    + `<path d="M126 210 Q140 100 240 90" stroke="#fff" stroke-width="20" fill="none" stroke-linecap="round"/>`
    + circle(256, 62, 46, '#8c6bb1', `stroke="${INK}" stroke-width="10"`) + `<path d="M168 100 q88 -50 176 0 q-20 34 -88 24 q-68 10 -88 -24z" fill="#8c6bb1" stroke="${INK}" stroke-width="10"/>`
    + eyes(mood, [196, 316], 228, 50) + brows(mood, [192, 320], 158, 36, '#2f6b57') + mouth(mood, 256, 326, 62, '#173b31', '#173b31')
    + [146, 366].map(x => circle(x, 300, 24, '#ff9bbd', 'opacity=".6"')).join(''),
  // Ginger curls, heart-shaped shades and a polo neck.
  spy: mood => { const lens = x => `<path transform="translate(${x} 232)" d="M0 58 C-78 6 -62 -52 -26 -50 Q-6 -48 0 -26 Q6 -48 26 -50 C62 -52 78 6 0 58Z" fill="#ff4f93" stroke="${INK}" stroke-width="11" stroke-linejoin="round"/>`;
    const look = { idle: [6, 0], happy: [0, -4], shocked: [0, 0], sad: [0, 12] }[mood], r = mood === 'shocked' ? 9 : 14;
    return many(15, i => { const a = (150 + i * 17.2) * Math.PI / 180; return circle(256 + 158 * Math.cos(a), 214 + 150 * Math.sin(a), 50, '#d9601f', `stroke="${INK}" stroke-width="12"`); }) + circle(256, 200, 156, '#d9601f')
      + `<path d="M150 512 Q150 418 206 400 H306 Q362 418 362 512Z" fill="#7a2fa0" stroke="${INK}" stroke-width="12"/><rect x="196" y="380" width="120" height="62" rx="22" fill="#9a48c4" stroke="${INK}" stroke-width="11"/>` + circle(256, 470, 22, '#ffd23f', `stroke="${INK}" stroke-width="8"`)
      + `<path d="M140 226 Q140 102 256 102 Q372 102 372 226 Q372 404 256 404 Q140 404 140 226Z" fill="#f5c199" stroke="${INK}" stroke-width="12"/>`
      + `<path d="M140 214 Q124 330 176 344 Q180 280 166 222Z M372 214 Q388 330 336 344 Q332 280 346 222Z" fill="#d9601f" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/><path d="M146 186 Q150 84 256 88 Q362 84 366 186 Q330 128 280 146 Q250 122 218 148 Q172 132 146 186Z" fill="#d9601f"/>`
      + lens(198) + lens(314) + `<path d="M240 212 Q256 202 272 212" stroke="${INK}" stroke-width="11" fill="none"/>` + [198, 314].map(x => circle(x + look[0], 228 + look[1], r + 9, '#fff', 'opacity=".9"') + circle(x + look[0], 228 + look[1], r, INK) + circle(x - 24, 206, 7, '#fff', 'opacity=".8"')).join('')
      + brows(mood, [196, 316], 160, 36, '#a8430f') + `<path d="M256 256 q22 34 -4 40" stroke="${INK}" stroke-width="9" fill="none" stroke-linecap="round"/>`
      + `<path d="M256 308 Q218 292 184 326 Q222 336 256 322 Q290 336 328 326 Q294 292 256 308Z" fill="#d9601f" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>` + mouth(mood, 256, 342, 40); },
  // A side parting, a tie and one very clean shirt.
  brit: mood => `<path d="M60 512 Q64 414 176 396 H336 Q448 414 452 512Z" fill="#fdfdfb" stroke="${INK}" stroke-width="12"/><path d="M236 408 H276 L290 512 H222Z" fill="#8a2f3a" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/><path d="M196 380 L172 408 L226 454 L256 412 L286 454 L340 408 L316 380Z" fill="#fff" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>`
    + `<path transform="translate(112 456)" d="M0 -30 Q3 -3 30 0 Q3 3 0 30 Q-3 3 -30 0 Q-3 -3 0 -30Z" fill="#8fc7f0"/><path transform="translate(396 440) scale(.7)" d="M0 -30 Q3 -3 30 0 Q3 3 0 30 Q-3 3 -30 0 Q-3 -3 0 -30Z" fill="#8fc7f0"/>`
    + [128, 384].map(x => circle(x, 246, 30, '#f0bfa6', `stroke="${INK}" stroke-width="11"`)).join('')
    + `<path d="M134 210 Q134 84 256 84 Q378 84 378 210 Q382 398 256 398 Q130 398 134 210Z" fill="#f7cdb5" stroke="${INK}" stroke-width="12"/>`
    + `<path d="M126 218 Q104 70 214 58 Q330 30 380 110 Q400 160 386 218 Q376 170 350 146 Q250 156 186 112 Q172 160 146 172 Q132 190 126 218Z" fill="#4a3426" stroke="${INK}" stroke-width="11" stroke-linejoin="round"/><path d="M190 110 Q200 82 236 68" stroke="#75533c" stroke-width="8" fill="none" stroke-linecap="round"/>`
    + [172, 340].map(x => circle(x, 300, 26, '#f08a7a', 'opacity=".5"')).join('') + eyes(mood, [204, 308], 224, 36) + (mood === 'sad' ? `<path d="M174 186 L230 156 M284 156 L340 186" stroke="#4a3426" stroke-width="20" stroke-linecap="round"/>` : brows(mood, [202, 310], 170, 30, '#4a3426'))
    + `<path d="M252 240 q-24 44 6 48" stroke="${INK}" stroke-width="9" fill="none" stroke-linecap="round"/>` + mouth(mood, 256, 330, 46)
    + (mood === 'happy' ? '' : `<path d="M352 128 q-17 28 0 40 q19 -10 0 -40z" fill="#8fd0f5" stroke="${INK}" stroke-width="7"/>`) + (mood === 'shocked' || mood === 'sad' ? `<path d="M154 176 q-15 25 0 36 q17 -9 0 -36z" fill="#8fd0f5" stroke="${INK}" stroke-width="7"/>` : ''),
  // A head like a mielie bag: taped ears, a nose that's been everywhere, one tooth short, in the jersey that used to fit.
  braai: mood => { const skin = '#e8a884', up = mood === 'happy' || mood === 'shocked';
    return `<path d="M22 512 Q28 404 150 384 H362 Q484 404 490 512Z" fill="#0f6b45" stroke="${INK}" stroke-width="12"/><path d="M150 388 Q256 470 362 388 L380 404 Q256 512 132 404Z" fill="#ffc52e" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/><path d="M60 474 H112 M400 474 H452" stroke="#ffc52e" stroke-width="18"/>`
    + [[92, -1], [420, 1]].map(([x, k]) => `<path transform="translate(${x} 250) scale(${k} 1)" d="M-16 -44 Q34 -66 38 -20 Q54 6 34 28 Q28 60 -14 48Z" fill="#d98f70" stroke="${INK}" stroke-width="11" stroke-linejoin="round"/><path transform="translate(${x} 250) scale(${k} 1)" d="M2 -20 q22 0 12 18 q-14 10 4 22" stroke="${INK}" stroke-width="7" fill="none" stroke-linecap="round"/>`).join('')
    + `<path d="M104 226 Q104 74 256 74 Q408 74 408 226 V286 Q408 424 256 424 Q104 424 104 286Z" fill="${skin}" stroke="${INK}" stroke-width="12"/>`
    + `<path d="M118 306 Q128 416 256 416 Q384 416 394 306 Q372 350 330 346 Q256 312 182 346 Q140 350 118 306Z" fill="#8a5a3a" opacity=".38"/>`
    + `<path d="M108 196 Q112 70 256 66 Q400 70 404 196 Q392 150 352 132 Q256 112 160 132 Q120 150 108 196Z" fill="#b5763a" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/>`
    + `<path d="M102 176 Q256 120 410 176 L408 208 Q256 152 104 208Z" fill="#fdfdf4" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/><path d="M150 164 L158 188 M226 148 L228 174 M300 150 L294 176 M364 164 L352 188" stroke="#c9c4b0" stroke-width="6"/>`
    + eyes(mood, [194, 318], 244, 35) + `<path d="M156 ${up ? 288 : 284} q38 16 74 0 M282 ${up ? 288 : 284} q38 16 74 0" stroke="#b56f55" stroke-width="8" fill="none" stroke-linecap="round"/>` + brows(mood, [192, 320], 198, 36, '#8a5426')
    + [152, 360].map(x => circle(x, 316, 26, '#e8604a', 'opacity=".5"')).join('')
    + `<path d="M250 222 L238 262 L272 286 Q300 312 270 324 Q246 332 226 320 Q208 306 226 292" fill="#dc9170" stroke="${INK}" stroke-width="10" stroke-linejoin="round" stroke-linecap="round"/><g transform="translate(252 262) rotate(16)">${rect(-38, -11, 76, 22, '#fff1d8', `rx="7" stroke="${INK}" stroke-width="7"`)}</g>`
    + mouth(mood, 256, 354, 56, '#5a0f1a', INK) + (mood === 'happy' ? `<path d="M212 358 h24 v20 h-24z M262 358 h26 v20 h-26z" fill="#fffbe8"/>` : '')
    + `<g transform="translate(${up ? 448 : mood === 'sad' ? 430 : 456} ${up ? 326 : 372}) rotate(${{ idle: 8, happy: 16, shocked: -6, sad: 24 }[mood]})"><path d="M-6 130 L-${up ? 36 : 24} -78 M6 130 L${up ? 36 : 24} -78" stroke="${INK}" stroke-width="25" stroke-linecap="round"/><path d="M-6 130 L-${up ? 36 : 24} -78 M6 130 L${up ? 36 : 24} -78" stroke="#cfd6de" stroke-width="11" stroke-linecap="round"/>${circle(0, 96, 34, skin, `stroke="${INK}" stroke-width="10"`)}</g>`; },
  // A sharp fade, shades parked on top, a gold chain, racing stripes and the car key.
  bimmer: mood => { const up = mood === 'happy' || mood === 'shocked', skin = '#a86b43';
    return `<path d="M62 512 Q68 418 182 398 H330 Q444 418 450 512Z" fill="#1b1f33" stroke="${INK}" stroke-width="12"/>` + ['#5fc0ff', '#3350c0', '#e8323c'].map((c, i) => `<path d="M${108 + i * 19} ${424 - i * 5} V506" stroke="${c}" stroke-width="15"/>`).join('')
    + `<path d="M204 370 H308 V412 Q256 456 204 412Z" fill="#955a36" stroke="${INK}" stroke-width="11"/><path d="M186 402 Q256 500 326 402" stroke="${INK}" stroke-width="20" fill="none"/><path d="M186 402 Q256 500 326 402" stroke="#ffc52e" stroke-width="10" fill="none" stroke-dasharray="13 5"/>`
    + [130, 382].map(x => circle(x, 252, 27, skin, `stroke="${INK}" stroke-width="11"`)).join('') + circle(384, 280, 8, '#ffe28a', `stroke="${INK}" stroke-width="5"`)
    + `<path d="M138 216 Q138 96 256 96 Q374 96 374 216 Q376 316 330 366 Q256 420 182 366 Q136 316 138 216Z" fill="${skin}" stroke="${INK}" stroke-width="12"/>`
    + `<path d="M140 236 V186 L166 172 V214Z M372 236 V186 L346 172 V214Z" fill="#17131c" opacity=".55"/><path d="M132 190 Q120 84 196 62 Q216 26 292 36 Q372 40 386 112 Q392 160 380 190 Q366 160 340 146 Q256 122 172 146 Q146 160 132 190Z" fill="#17131c" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/><path d="M206 76 Q246 50 306 62 M190 104 Q240 78 330 92" stroke="#4a4560" stroke-width="8" fill="none" stroke-linecap="round"/>`
    + `<g stroke="${INK}" stroke-width="9" stroke-linejoin="round"><path d="M146 122 H244 Q242 168 196 168 Q150 168 146 122Z M268 122 H366 Q362 168 316 168 Q270 168 268 122Z" fill="#2f7fc4"/><path d="M244 130 Q256 122 268 130" fill="none"/></g><path d="M164 134 L190 134 M286 134 L312 134" stroke="#bfe6ff" stroke-width="8" stroke-linecap="round"/>`
    + eyes(mood, [204, 308], 242, 34) + brows(mood, [202, 310], 194, 30, '#17131c') + `<path d="M256 254 q20 36 -6 40 q-10 2 -16 -4" stroke="${INK}" stroke-width="9" fill="none" stroke-linecap="round"/>`
    + `<path d="M214 322 Q256 300 298 322" stroke="#17131c" stroke-width="11" fill="none" stroke-linecap="round"/>` + mouth(mood, 256, 338, 42) + (mood === 'happy' ? `<path d="M222 341 H290 L284 354 H228Z" fill="#fffbe8"/>` + rect(272, 341, 12, 13, '#ffc52e') : '') + `<path d="M242 394 H270 L264 410 H248Z" fill="#17131c"/>`
    + `<g transform="translate(436 ${up ? 372 : 424}) rotate(${{ idle: 6, happy: 14, shocked: -8, sad: 30 }[mood]})"><path d="M0 -52 V-104 M0 -100 H16 M0 -84 H12" stroke="${INK}" stroke-width="24" stroke-linecap="round"/><path d="M0 -52 V-104 M0 -100 H16 M0 -84 H12" stroke="#cfd6de" stroke-width="10" stroke-linecap="round"/>${rect(-24, -62, 48, 66, '#22263a', `rx="14" stroke="${INK}" stroke-width="9"`)}${circle(0, -38, 7, '#5fc0ff')}<path d="M-34 -8 Q-38 48 0 52 Q40 48 34 -8 Q18 -22 0 -12 Q-20 -22 -34 -8Z" fill="${skin}" stroke="${INK}" stroke-width="10" stroke-linejoin="round"/></g>`; },
};

// ---------- Game icons: 256 square. ----------
const O = `stroke="${INK}" stroke-width="10" stroke-linejoin="round" stroke-linecap="round"`;
const icons = {
  x01: rect(24, 74, 208, 124, '#2a2233', `rx="22" ${O}`) + `<text x="128" y="164" font-family="DejaVu Sans" font-weight="bold" font-size="82" text-anchor="middle" fill="#ffd23f">501</text>`
    + `<path d="M196 30 L150 84" stroke="#ff5a5f" stroke-width="16" stroke-linecap="round"/><path d="M190 22 l34 -8 -8 34 -22 4z" fill="#4cc9f0" ${O}/>`,
  cricket: `<path d="M60 170 L30 210 M96 184 L84 226 M150 180 L206 118 L226 200" fill="none" stroke="${INK}" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>`
    + `<ellipse cx="128" cy="156" rx="86" ry="38" fill="#7ed957" ${O}/><path d="M110 122 q60 -10 100 34 q-60 14 -110 6z" fill="#4fae3a" ${O}/>` + circle(56, 132, 38, '#7ed957', O) + circle(48, 122, 14, '#fff', O) + circle(46, 122, 5, INK)
    + `<path d="M66 98 Q90 40 140 34 M50 94 Q50 40 86 20" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round"/>`,
  clock: `<path d="M52 66 L26 40 M204 66 L230 40 M72 214 L52 238 M184 214 L204 238" stroke="${INK}" stroke-width="16" stroke-linecap="round"/>` + circle(62, 54, 30, '#ff5a5f', O) + circle(194, 54, 30, '#ff5a5f', O)
    + circle(128, 138, 92, '#ff5a5f', O) + circle(128, 138, 66, '#fff4dc', O) + `<path d="M128 138 V94 M128 138 L160 156" stroke="${INK}" stroke-width="12" stroke-linecap="round"/>`,
  killer: `<path d="M44 112 a84 80 0 0 1 168 0 q0 40 -30 58 v34 h-108 v-34 q-30 -18 -30 -58z" fill="#fff4dc" ${O}/>` + circle(96, 116, 24, INK) + circle(160, 116, 24, INK) + `<path d="M128 140 l-12 22 h24z M104 204 v-24 M128 204 v-24 M152 204 v-24" fill="${INK}" stroke="${INK}" stroke-width="7"/>`
    + `<g transform="rotate(38 190 70)"><path d="M178 -10 h26 v84 l-13 22 -13 -22z" fill="#c9d6ea" ${O}/></g>`,
  shanghai: `<path d="M20 92 Q70 86 88 46 H168 Q186 86 236 92 L214 112 H42Z" fill="#ff5a5f" ${O}/><path d="M36 168 Q78 160 88 126 H168 Q178 160 220 168 L200 188 H56Z" fill="#ff5a5f" ${O}/>` + rect(82, 104, 92, 28, '#ffd23f', O) + rect(70, 186, 116, 44, '#ffd23f', O) + rect(114, 196, 28, 34, INK) + `<path d="M128 14 V44" stroke="${INK}" stroke-width="14" stroke-linecap="round"/>`,
  halveIt: `<path d="M116 40 a76 76 0 0 0 0 152z" fill="#ffd23f" ${O}/><path d="M146 56 a76 76 0 0 1 0 152z" fill="#f2a63b" ${O}/><path d="M132 14 L118 70 L144 112 L118 158 L134 240" fill="none" stroke="${INK}" stroke-width="10" stroke-dasharray="4 18" stroke-linecap="round"/><text x="84" y="138" font-family="DejaVu Sans" font-weight="bold" font-size="56" text-anchor="middle" fill="${INK}">½</text>`,
  countUp: rect(30, 150, 46, 74, '#4cc9f0', O) + rect(92, 112, 46, 112, '#2ee6a8', O) + rect(154, 70, 46, 154, '#ffd23f', O) + `<path d="M34 104 L92 60 L122 78 L204 24 M168 18 L210 20 L200 60" fill="none" stroke="#ff5a5f" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>`,
};

// Usage: make_art.js [filter]   e.g. "neon" or "game_" redraws only the files whose names contain it.
const only = process.argv[2] || '';
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'art-'));
const jobs = [];
const render = (svg, size, file) => {
  if (!file.includes(only)) return;
  jobs.push(async () => {
    const page = path.join(tmp, `${file}.html`), png = path.join(file.endsWith('.jpg') ? tmp : OUT, file.replace('.jpg', '.png'));
    fs.writeFileSync(page, `<style>html,body{margin:0;overflow:hidden}svg{display:block}</style>${svg}`);
    await execFile(process.env.CHROME || 'google-chrome', ['--headless', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
      `--user-data-dir=${path.join(tmp, `${file}.profile`)}`, '--default-background-color=00000000', `--window-size=${size},${size}`, `--screenshot=${png}`, `file://${page}`]);
    if (file.endsWith('.jpg'))
      await execFile('python3', ['-c', // also a small crop for the theme picker
        'import sys; from PIL import Image; i = Image.open(sys.argv[1]).convert("RGB"); i.save(sys.argv[2], quality=82); w = i.width; i.crop((0, int(w * .2), w, int(w * .85))).resize((520, 338)).save(sys.argv[3], quality=82)',
        png, path.join(OUT, file), path.join(OUT, file.replace('_bg', '_thumb'))]);
  });
};
for (const [name, scene] of Object.entries(scenes)) {
  seed = 7;
  render(`<svg xmlns="http://www.w3.org/2000/svg" width="2200" height="2200" viewBox="0 0 1600 1600"><defs>${sceneDefs}</defs>${scene()}${rect(0, 0, 1600, 1600, 'url(#vignette)')}</svg>`, 2200, `${name}_bg.jpg`);
}
for (const [name, draw] of Object.entries(narrators))
  for (const mood of ['idle', 'happy', 'shocked', 'sad'])
    render(`<svg xmlns="http://www.w3.org/2000/svg" width="560" height="560" viewBox="0 0 512 512">${draw(mood)}</svg>`, 560, `${name}_${mood}.png`);
for (const [name, body] of Object.entries(icons))
  render(`<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">${body}</svg>`, 256, `game_${name}.png`);
// Three browsers at a time: quicker, without swamping the machine.
const worker = async () => { while (jobs.length) await jobs.shift()(); };
Promise.all([worker(), worker(), worker()]).finally(() => fs.rmSync(tmp, { recursive: true, force: true }));
