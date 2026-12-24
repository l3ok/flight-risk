#!/usr/bin/env node
// Draws every theme's scenery and narrator as original SVG and renders them with Chromium (needs Playwright).
const path = require('path');
const fs = require('fs');
const os = require('os');
const { execFileSync } = require('child_process');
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
    const bulbs = many(23, i => { const x = i * 72, y = 250 + Math.sin(i / 22 * Math.PI * 3) ** 2 * 60; const c = ['#ffd23f', '#ff5a5f', '#2ee6a8', '#4cc9f0'][i % 4];
      return `<path d="M${x} ${y - 16} v-10" stroke="#111" stroke-width="6"/>` + circle(x, y, 48, c, 'opacity=".18"') + circle(x, y, 15, c); });
    const bottles = many(19, i => { const x = 70 + i * 80 + rnd(-10, 10), h = rnd(90, 160), c = ['#1f6f4a', '#8a5a14', '#274b8a', '#7a1f3d'][i % 4];
      return rect(x, 1230 - h, 46, h, c, 'rx="12"') + rect(x + 14, 1185 - h, 18, 55, c, 'rx="5"') + rect(x + 7, 1230 - h * .6, 32, 34, '#e9dcc0', 'opacity=".8"') + rect(x + 8, 1236 - h, 7, h - 14, '#fff', 'opacity=".18"'); });
    return bricks + rect(0, 0, 1600, 1600, 'url(#shade)') + `<path d="M0 234 ${many(23, i => `L${i * 72} ${234 + Math.sin(i / 22 * Math.PI * 3) ** 2 * 60}`)}" stroke="#111" stroke-width="5" fill="none"/>` + bulbs
      + bottles + rect(0, 1230, 1600, 28, '#8a5a32') + rect(0, 1258, 1600, 342, 'url(#wood)') + many(9, i => rect(i * 190 + 10, 1258, 6, 342, '#2a150a'));
  },
  neon() {
    const grid = many(17, i => `<path d="M800 1100 L${-2400 + i * 400} 1600" stroke="#ff3df2" stroke-width="4"/>`) + many(9, i => rect(0, 1100 + (i * i) * 7.6 + 6, 1600, 3, '#ff3df2'));
    let x = 0, city = '';
    while (x < 1600) { const w = rnd(60, 130), h = rnd(90, 330); city += rect(x, 1100 - h, w, h, '#120a2e', 'stroke="#22e6ff" stroke-width="3"');
      city += many(14, () => rect(x + rnd(8, w - 18), 1100 - h + rnd(12, h - 20), 9, 14, rnd() < .5 ? '#22e6ff' : '#ffe95e', 'opacity=".75"')); x += w + 6; }
    return rect(0, 0, 1600, 1600, 'url(#space)') + stars(260, 1000) + circle(1250, 380, 230, 'url(#glow)') + circle(1250, 380, 130, 'url(#planet)')
      + `<ellipse cx="1250" cy="380" rx="240" ry="52" fill="none" stroke="#22e6ff" stroke-width="10" transform="rotate(-18 1250 380)" opacity=".8"/>`
      + `<g transform="translate(330 430) rotate(-12)"><path d="M-130 0 Q0 -70 150 0 Q0 44 -130 0Z" fill="#9fb4d8"/><ellipse cx="30" cy="-18" rx="48" ry="20" fill="#22e6ff"/><path d="M-130 -4 l-120 4 120 8z" fill="#ffe95e"/><path d="M-60 16 l-50 50 110 -40z" fill="#ff3df2"/></g>`
      + city + rect(0, 1100, 1600, 500, '#12062a') + grid + rect(0, 1096, 1600, 8, '#22e6ff');
  },
  pirate() {
    const waves = many(6, r => `<path d="M-80 ${1080 + r * 90} ${many(12, () => `q40 -${24 + r * 4} 80 0 t80 0`)} V1600 H-80Z" fill="${['#1f6f8f', '#19607f', '#14516f', '#10425e', '#0c344d', '#08263a'][r]}"/>`);
    const sails = (dx) => `<path d="M${dx} -330 q110 90 0 190 q-60 -20 -120 0 q50 -90 0 -190z M${dx} -120 q130 70 0 150 q-80 -25 -150 0 q60 -70 0 -150z" fill="#1c1420"/>`;
    return rect(0, 0, 1600, 1600, 'url(#sunset)') + stars(70, 420, '#ffe9c2') + circle(430, 720, 300, 'url(#sunglow)') + circle(430, 720, 150, '#ffd873')
      + `<path d="M0 1080 Q180 830 300 960 Q380 880 520 1080Z" fill="#2b1b2e"/>`
      + `<g transform="translate(250 930)" stroke="#2b1b2e" fill="#2b1b2e"><path d="M0 0 q-10 -90 25 -170" stroke-width="18" fill="none"/>${many(5, i => `<path d="M25 -170 q${[-110, -60, 10, 80, 110][i]} ${[-20, -80, -100, -70, 10][i]} ${[-130, -90, 20, 110, 120][i]} ${[40, -30, -60, -10, 60][i]}" stroke-width="14" fill="none"/>`)}</g>`
      + `<g transform="translate(1180 1010)"><path d="M-260 0 L260 -20 L190 110 L-190 110Z M250 -18 L360 -80" fill="#1c1420" stroke="#1c1420" stroke-width="12"/>`
      + many(3, i => rect(-150 + i * 140, -370, 12, 370, '#1c1420')) + sails(-95) + sails(45) + sails(185)
      + `<path d="M-4 -370 h90 l-24 24 24 24 h-90z" fill="#111"/>` + circle(28, -346, 11, '#eee') + many(6, i => circle(-150 + i * 60, 40, 14, '#ffd873')) + `</g>` + waves;
  },
  haunted() {
    const bat = (x, y, s) => `<path transform="translate(${x} ${y}) scale(${s})" d="M0 0 q-20 -30 -60 -22 q14 8 10 24 q-18 -10 -32 2 q28 4 34 30 q14 -18 30 -6 l6 -10 6 10 q16 -12 30 6 q6 -26 34 -30 q-14 -12 -32 -2 q-4 -16 10 -24 q-40 -8 -36 22z" fill="#0b1410"/>`;
    const tower = (x, w, h) => rect(x, 1100 - h, w, h, '#0d1a17') + `<path d="M${x - 14} ${1100 - h} L${x + w / 2} ${1100 - h - w * 1.1} L${x + w + 14} ${1100 - h}Z" fill="#081210"/>` + many(3, i => rect(x + w / 2 - 13, 1100 - h + 40 + i * 90, 26, 44, rnd() < .7 ? '#c6ff7a' : '#0a1210', 'rx="13"'));
    const stone = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s}) rotate(${rnd(-9, 9)})"><path d="M-50 80 V-30 a50 50 0 0 1 100 0 V80Z" fill="#40584f" stroke="#1c2a25" stroke-width="6"/><path d="M-22 -20 h44 M0 -42 v60" stroke="#1c2a25" stroke-width="9"/></g>`;
    return rect(0, 0, 1600, 1600, 'url(#murk)') + stars(90, 600, '#dfffe8') + circle(1180, 330, 300, 'url(#moonglow)') + circle(1180, 330, 145, '#e9ffd9')
      + circle(1130, 290, 30, '#cfe8c0') + circle(1225, 370, 45, '#cfe8c0') + bat(1020, 300, 1.4) + bat(1300, 470, 1) + bat(350, 420, 1.8) + bat(520, 300, .8)
      + tower(200, 110, 380) + tower(330, 190, 270) + tower(540, 90, 440) + rect(180, 940, 480, 160, '#0d1a17')
      + `<path d="M0 1120 Q400 1030 800 1110 T1600 1090 V1600 H0Z" fill="#13241e"/>` + many(11, i => stone(90 + i * 150 + rnd(-30, 30), 1160 + rnd(-20, 60), rnd(.7, 1.3)))
      + many(7, () => `<ellipse cx="${rnd(0, 1600)}" cy="${rnd(1180, 1420)}" rx="${rnd(180, 380)}" ry="${rnd(30, 60)}" fill="#bfffe0" opacity=".08"/>`);
  },
};
const sceneDefs = lin('shade', [[0, '#12061c', .75], [.5, '#12061c', .25], [1, '#12061c', .7]]) + lin('wood', [[0, '#5b3119'], [1, '#24100a']])
  + lin('space', [[0, '#05031a'], [.6, '#1b0b45'], [1, '#4a1262']]) + rad('glow', [[0, '#ff3df2', .5], [1, '#ff3df2', 0]]) + lin('planet', [[0, '#ff9bf7'], [1, '#4a1a9a']], 1, 1)
  + lin('sunset', [[0, '#17153b'], [.35, '#5a2a5e'], [.6, '#c8553d'], [.72, '#f2a65a']]) + rad('sunglow', [[0, '#ffd873', .7], [1, '#ffd873', 0]])
  + lin('murk', [[0, '#04100f'], [.65, '#123a32'], [1, '#1d4a3a']]) + rad('moonglow', [[0, '#c6ff9a', .45], [1, '#c6ff9a', 0]]);

// ---------- Narrators: 512 square, four moods each. ----------
const INK = '#170a2b';
const eyes = (mood, xs, y, r, white = '#fff', pupil = INK) => xs.map((x, i) => {
  const R = mood === 'shocked' ? r * 1.18 : r, dy = mood === 'sad' ? R * .4 : mood === 'shocked' ? 0 : R * .15;
  return circle(x, y, R, white, `stroke="${INK}" stroke-width="10"`) + circle(x + (i ? -R * .08 : R * .15), y + dy, mood === 'shocked' ? R * .24 : R * .45, pupil) + circle(x + (i ? -R * .2 : R * .04), y + dy - R * .2, R * .13, '#fff'); }).join('');
const brows = (mood, xs, y, w, colour) => {
  const tilt = { idle: [8, -8], happy: [-6, 6], shocked: [-4, 4], sad: [-20, 20] }[mood], lift = mood === 'shocked' ? -22 : 0;
  return xs.map((x, i) => `<path d="M${x - w} ${y + lift + (i ? -tilt[1] : tilt[0]) / 2} L${x + w} ${y + lift - (i ? -tilt[1] : tilt[0]) / 2}" stroke="${colour}" stroke-width="20" stroke-linecap="round" fill="none"/>`).join('');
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

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'art-'));
const render = (svg, size, file) => {
  const page = path.join(tmp, 'page.html');
  fs.writeFileSync(page, `<style>html,body{margin:0;overflow:hidden}svg{display:block}</style>${svg}`);
  execFileSync(process.env.CHROME || 'google-chrome', ['--headless', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
    '--default-background-color=00000000', `--window-size=${size},${size}`, `--screenshot=${path.join(OUT, file)}`, `file://${page}`], { stdio: 'ignore' });
};
for (const [name, scene] of Object.entries(scenes)) {
  seed = 7;
  render(`<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="1600"><defs>${sceneDefs}</defs>${scene()}</svg>`, 1600, `${name}_bg.png`);
  execFileSync('python3', ['-c', 'import sys,os; from PIL import Image; Image.open(sys.argv[1]).convert("RGB").save(sys.argv[2], quality=82); os.remove(sys.argv[1])',
    path.join(OUT, `${name}_bg.png`), path.join(OUT, `${name}_bg.jpg`)]);
}
for (const [name, draw] of Object.entries(narrators))
  for (const mood of ['idle', 'happy', 'shocked', 'sad'])
    render(`<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 512 512">${draw(mood)}</svg>`, 400, `${name}_${mood}.png`);
fs.rmSync(tmp, { recursive: true });
