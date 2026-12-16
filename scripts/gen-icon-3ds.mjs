// PokéHub 3DS – Windows-App-Symbol erzeugen (passend zum adaptiven Android-Symbol: 3DS-Spielkarte mit typischer Nase
// oben rechts + Pokéball im Rubin-Gold-Saphir-Verlauf auf dunklem Rubin-Navy-Saphir-Hintergrund).
// Gegenstück zu melonDS/tools/pokehub/gen-icon.mjs.
//
// Erzeugt in src/pokehub3ds/icons/:
//   pokehub3ds.svg  – Vorlage (512 × 512)
//   pokehub3ds.ico  – Windows-Symbol in der .exe (16, 20, 24, 32, 40, 48, 64, 128, 256 px)
//   app-16/32/48/256.png – Qt-Fenstersymbol über pokehub3ds.qrc
//
// Aufruf (aus dem Azahar-Fork): node scripts/gen-icon-3ds.mjs
// Braucht rsvg-convert aus MSYS2 (C:\msys64\ucrt64\bin).

import { execFileSync } from 'node:child_process';
import { mkdirSync, writeFileSync, readFileSync, rmSync, mkdtempSync } from 'node:fs';
import { join, dirname, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const RSVG = process.platform === 'win32' ? 'C:\\msys64\\ucrt64\\bin\\rsvg-convert.exe' : 'rsvg-convert';

// ---- Entwurf (Einheiten: 512 × 512, angelehnt an pokehub3ds_launcher_{background,foreground}.xml) ----
const BACKGROUND = [[0, '#4a1e38'], [0.5, '#15193b'], [1, '#133a63']];
const NEON = [[0, '#ff5e6c'], [0.5, '#ffd60a'], [1, '#4dd5ff']];
const NEON_LINE = { x1: 96, y1: 72, x2: 420, y2: 440 };
const DARK = '#11142d';
const GLOW = { blur: 9, alpha: 0.65 };

// 3DS-Spielkarte mit Nase oben rechts (optisch zentriert wie im Android-Vektor)
const CARD =
  'M138 78 H344 Q362 78 362 96 V104 H380 Q392 104 392 116 V148 Q392 160 380 160 H362 V416 Q362 434 344 434 H138 Q120 434 120 416 V96 Q120 78 138 78 Z';
const CONTACTS = { xs: [168, 198, 228, 258, 288, 318], y1: 104, y2: 130, width: 8, opacity: 0.72 };
const LABEL = { x: 148, y: 162, w: 186, h: 238, r: 16, width: 10 };
const BALL = { cx: 241, cy: 281, r: 66, ring: 13, band: 11, bandIn: 25, knob: 23, dark: 11, darkWidth: 7 };
const BALL_TINY = { cx: 241, cy: 272, r: 78, ring: 13, band: 11, bandIn: 33, knob: 31, dark: 0, darkWidth: 0 };

const n = v => +v.toFixed(2);
const circle = (cx, cy, r) =>
  `M${n(cx - r)},${n(cy)}A${n(r)},${n(r)} 0 1,1 ${n(cx + r)},${n(cy)}A${n(r)},${n(r)} 0 1,1 ${n(cx - r)},${n(cy)}Z`;
const roundRect = ({ x, y, w, h, r }) =>
  `M${x + r},${y}H${x + w - r}A${r},${r} 0 0,1 ${x + w},${y + r}V${y + h - r}A${r},${r} 0 0,1 ${x + w - r},${y + h}` +
  `H${x + r}A${r},${r} 0 0,1 ${x},${y + h - r}V${y + r}A${r},${r} 0 0,1 ${x + r},${y}Z`;

function shapes({ bold = 1, detail = true, tiny = false } = {}) {
  const { cx, cy, r, ring, band, bandIn, knob, dark, darkWidth } = tiny ? BALL_TINY : BALL;
  const s = [{ d: CARD, fill: DARK, stroke: 'neon', width: 16 * bold }];
  if (detail && !tiny) {
    s.push(...CONTACTS.xs.map(x => ({
      d: `M${x} ${CONTACTS.y1}V${CONTACTS.y2}`, stroke: 'neon',
      width: CONTACTS.width * bold, opacity: CONTACTS.opacity,
    })));
  }
  if (!tiny) s.push({ d: roundRect(LABEL), stroke: 'neon', width: LABEL.width * bold });
  s.push({ d: circle(cx, cy, r), stroke: 'neon', width: ring * bold });
  s.push({ d: `M${cx - r},${cy}H${cx - bandIn}M${cx + bandIn},${cy}H${cx + r}`, stroke: 'neon', width: band * bold });
  s.push({ d: circle(cx, cy, knob), fill: 'neon' });
  if (dark) s.push({ d: circle(cx, cy, dark), stroke: DARK, width: darkWidth });
  return s;
}

const stops = list => list.map(([o, c]) => `<stop offset="${o}" stop-color="${c}"/>`).join('');
const paint = c => (c === 'neon' ? 'url(#neon)' : c);
const svgShapes = list => list.map(p => {
  const fill = p.fill ? paint(p.fill) : 'none';
  const stroke = p.stroke ? ` stroke="${paint(p.stroke)}" stroke-width="${n(p.width)}"` : '';
  const opacity = p.opacity ? ` opacity="${p.opacity}"` : '';
  return `<path d="${p.d}" fill="${fill}"${stroke}${opacity}/>`;
}).join('\n    ');

const defs = () => `<defs>
  <linearGradient id="bg" gradientUnits="userSpaceOnUse" x1="32" y1="32" x2="480" y2="480">${stops(BACKGROUND)}</linearGradient>
  <linearGradient id="neon" gradientUnits="userSpaceOnUse" x1="${NEON_LINE.x1}" y1="${NEON_LINE.y1}" x2="${NEON_LINE.x2}" y2="${NEON_LINE.y2}">${stops(NEON)}</linearGradient>
  <filter id="glow" x="-20%" y="-20%" width="140%" height="140%">
    <feGaussianBlur in="SourceGraphic" stdDeviation="${GLOW.blur}" result="b"/>
    <feComponentTransfer in="b" result="b2"><feFuncA type="linear" slope="${GLOW.alpha}"/></feComponentTransfer>
    <feMerge><feMergeNode in="b2"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
</defs>`;

function svgDesktop(corner, opts = {}) {
  const z = opts.zoom || 1;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
<!-- PokéHub 3DS – erzeugt von scripts/gen-icon-3ds.mjs, nicht von Hand ändern -->
${defs()}
<rect width="512" height="512" rx="${corner}" fill="url(#bg)"/>
<g transform="translate(262 256) scale(${z}) translate(-256 -256)">
  <g filter="url(#glow)" stroke-linecap="round" stroke-linejoin="round">
    ${svgShapes(shapes(opts))}
  </g>
</g>
</svg>
`;
}

const tmp = mkdtempSync(join(tmpdir(), 'pokehub3ds-icon-'));
function render(svg, size, out) {
  const src = join(tmp, 'icon.svg');
  writeFileSync(src, svg);
  execFileSync(RSVG, ['-w', String(size), '-h', String(size), '-o', out, src]);
}
function writeIco(pngs, out) {
  const head = Buffer.alloc(6 + 16 * pngs.length);
  head.writeUInt16LE(0, 0); head.writeUInt16LE(1, 2); head.writeUInt16LE(pngs.length, 4);
  let offset = head.length;
  pngs.forEach(({ size, data }, i) => {
    const e = 6 + 16 * i;
    head.writeUInt8(size >= 256 ? 0 : size, e);
    head.writeUInt8(size >= 256 ? 0 : size, e + 1);
    head.writeUInt16LE(1, e + 4);
    head.writeUInt16LE(32, e + 6);
    head.writeUInt32LE(data.length, e + 8);
    head.writeUInt32LE(offset, e + 12);
    offset += data.length;
  });
  writeFileSync(out, Buffer.concat([head, ...pngs.map(p => p.data)]));
}

const optsFor = size => (size <= 24 ? { bold: 1.7, tiny: true, zoom: 1.12 }
  : size <= 32 ? { bold: 1.5, detail: false }
  : size <= 48 ? { bold: 1.3 } : {});
const CORNER = 92;

const desk = join(ROOT, 'src/pokehub3ds/icons');
mkdirSync(desk, { recursive: true });
writeFileSync(join(desk, 'pokehub3ds.svg'), svgDesktop(CORNER));
console.log('  ' + join(desk, 'pokehub3ds.svg'));

const icoPngs = [16, 20, 24, 32, 40, 48, 64, 128, 256].map(size => {
  const f = join(tmp, `ico-${size}.png`);
  render(svgDesktop(CORNER, optsFor(size)), size, f);
  return { size, data: readFileSync(f) };
});
writeIco(icoPngs, join(desk, 'pokehub3ds.ico'));
console.log('  ' + join(desk, 'pokehub3ds.ico'));

for (const size of [16, 32, 48, 256]) {
  const out = join(desk, `app-${size}.png`);
  render(svgDesktop(CORNER, optsFor(size)), size, out);
  console.log('  ' + out);
}

rmSync(tmp, { recursive: true, force: true });
console.log('Fertig.');
