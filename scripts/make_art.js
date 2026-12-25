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
};
const blur = (id, d) => `<filter id="${id}" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="${d}"/></filter>`;
const sceneDefs = blur('soft', 10) + blur('glowblur', 16) + blur('haze', 60) + lin('beam', [[0, '#ffe9a8', .34], [1, '#ffe9a8', 0]]) + rad('lampglow', [[0, '#fff1b8', .9], [1, '#fff1b8', 0]])
  + lin('cityglow', [[0, '#ff3df2', 0], [1, '#ff3df2', .55]]) + `<radialGradient id="vignette" r=".75"><stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".55"/></radialGradient>`
  + lin('shade', [[0, '#12061c', .75], [.5, '#12061c', .25], [1, '#12061c', .7]]) + lin('wood', [[0, '#5b3119'], [1, '#24100a']])
  + lin('space', [[0, '#05031a'], [.6, '#1b0b45'], [1, '#4a1262']]) + rad('glow', [[0, '#ff3df2', .5], [1, '#ff3df2', 0]]) + lin('planet', [[0, '#ff9bf7'], [1, '#4a1a9a']], 1, 1)
  + lin('sunset', [[0, '#17153b'], [.35, '#5a2a5e'], [.6, '#c8553d'], [.72, '#f2a65a']]) + rad('sunglow', [[0, '#ffd873', .7], [1, '#ffd873', 0]])
  + lin('murk', [[0, '#04100f'], [.65, '#123a32'], [1, '#1d4a3a']]) + rad('moonglow', [[0, '#c6ff9a', .45], [1, '#c6ff9a', 0]]);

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
