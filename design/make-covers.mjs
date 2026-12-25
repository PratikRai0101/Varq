// Generates the original Varq demo-library covers as standalone SVGs.
// Flat, one-motif-per-cover, warm inks on uncoated stock. No copyrighted art.
// Usage: node design/make-covers.mjs
import fs from "node:fs";
import path from "node:path";

const OUT = path.join(process.cwd(), "design", "covers");
fs.mkdirSync(OUT, { recursive: true });

const SERIF = `'New York', Georgia, 'Times New Roman', serif`;
const GROTESK = `'SF Pro', -apple-system, system-ui, sans-serif`;

// Grounds are drawn from the Varq room: indigo, ochre, terracotta, deep green,
// plum, slate blue. Each canvas picks a light or dark ink for legibility.
const CANVAS = {
  indigo: ["#221D3E", "#EDE4D0"],
  deepgreen: ["#1F3B33", "#EFE6D2"],
  terracotta: ["#B5502A", "#F6EBDD"],
  ochre: ["#E0A24E", "#2A2016"],
  plum: ["#4A2340", "#F0E6D6"],
  slate: ["#3C4A63", "#EDEBE2"],
  clay: ["#8C4A34", "#F4E8D8"],
  bone: ["#E7DFCD", "#33291D"],
  rose: ["#C57A6B", "#2A1A18"],
  moss: ["#5C6B3F", "#F1EAD8"],
  ink: ["#14111F", "#E6D8B8"],
  saffronfield: ["#E6AA5A", "#2A1F12"],
};

// Motifs draw in the cover's accent; return SVG markup sized to 400x600.
const MOTIF = {
  arch: (c, a) => `
    <path d="M110 470 V300 a90 90 0 0 1 180 0 V470" fill="none" stroke="${a}" stroke-width="12"/>
    <path d="M150 470 V310 a50 50 0 0 1 100 0 V470" fill="none" stroke="${c}" stroke-width="10" opacity=".55"/>`,
  jali: (c, a) => {
    let s = "";
    for (let y = 0; y < 5; y++) for (let x = 0; x < 3; x++) {
      const cx = 100 + x * 100, cy = 150 + y * 82;
      s += `<circle cx="${cx}" cy="${cy}" r="26" fill="none" stroke="${a}" stroke-width="7"/>`;
      s += `<path d="M${cx - 26} ${cy} h52 M${cx} ${cy - 26} v52" stroke="${a}" stroke-width="7"/>`;
    }
    return s;
  },
  compass: (c, a) => `
    <path d="M200 130 228 258 356 286 228 314 200 442 172 314 44 286 172 258Z" fill="${a}"/>
    <path d="M200 200 214 272 286 286 214 300 200 372 186 300 114 286 186 272Z" fill="${c}"/>`,
  sun: (c, a) => {
    let s = `<circle cx="200" cy="286" r="72" fill="${a}"/>`;
    for (let i = 0; i < 12; i++) {
      const t = (i / 12) * Math.PI * 2;
      s += `<line x1="${200 + Math.cos(t) * 100}" y1="${286 + Math.sin(t) * 100}" x2="${200 + Math.cos(t) * 140}" y2="${286 + Math.sin(t) * 140}" stroke="${a}" stroke-width="9" stroke-linecap="round"/>`;
    }
    return s;
  },
  wave: (c, a) => {
    let s = "";
    for (let i = 0; i < 5; i++) {
      const y = 240 + i * 40;
      s += `<path d="M60 ${y} q35 -34 70 0 t70 0 t70 0 t70 0" fill="none" stroke="${i % 2 ? c : a}" stroke-width="10" stroke-linecap="round" opacity="${1 - i * 0.12}"/>`;
    }
    return s;
  },
  ladder: (c, a) => {
    let s = `<line x1="130" y1="150" x2="130" y2="460" stroke="${a}" stroke-width="12"/><line x1="270" y1="150" x2="270" y2="460" stroke="${a}" stroke-width="12"/>`;
    for (let i = 0; i < 7; i++) s += `<line x1="130" y1="${165 + i * 47}" x2="270" y2="${165 + i * 47}" stroke="${c}" stroke-width="9" opacity=".7"/>`;
    return s;
  },
  lotus: (c, a) => {
    let s = "";
    for (let i = -3; i <= 3; i++) {
      const rot = i * 24;
      s += `<ellipse cx="200" cy="210" rx="30" ry="96" fill="none" stroke="${a}" stroke-width="8" transform="rotate(${rot} 200 320)"/>`;
    }
    s += `<circle cx="200" cy="320" r="26" fill="${a}"/>`;
    return s;
  },
  spiral: (c, a) => {
    let s = "";
    for (let i = 0; i < 7; i++) s += `<path d="M${200 - i * 20} ${300 - i * 20} a${i * 20 + 20} ${i * 20 + 20} 0 0 1 ${i * 40 + 40} 0" fill="none" stroke="${i % 2 ? c : a}" stroke-width="8" stroke-linecap="round"/>`;
    return s;
  },
  rooftop: (c, a) => `
    <path d="M60 470 160 250 230 380 300 190 350 470Z" fill="${a}"/>
    <path d="M160 250 190 320 130 320Z" fill="${c}" opacity=".8"/>`,
  moon: (c, a) => `
    <path d="M250 170 a90 90 0 1 0 40 170 74 74 0 0 1-40-170Z" fill="${a}"/>
    <circle cx="150" cy="220" r="8" fill="${a}"/><circle cx="120" cy="320" r="5" fill="${a}"/><circle cx="290" cy="400" r="6" fill="${a}"/>`,
  kite: (c, a) => `
    <path d="M200 140 320 280 200 460 80 280Z" fill="none" stroke="${a}" stroke-width="12"/>
    <path d="M200 140 V460 M80 280 H320" stroke="${c}" stroke-width="7" opacity=".7"/>`,
  agram: (c, a) => {
    let s = "";
    for (let y = 0; y < 4; y++) for (let x = 0; x < 3; x++) {
      const cx = 100 + x * 100, cy = 180 + y * 90;
      s += `<rect x="${cx - 26}" y="${cy - 26}" width="52" height="52" rx="6" fill="${(x + y) % 2 ? a : "none"}" stroke="${a}" stroke-width="7"/>`;
    }
    return s;
  },
  eye: (c, a) => `
    <path d="M70 300 Q200 170 330 300 Q200 430 70 300Z" fill="none" stroke="${a}" stroke-width="12"/>
    <circle cx="200" cy="300" r="42" fill="${a}"/><circle cx="200" cy="300" r="16" fill="${c}"/>`,
  gate: (c, a) => `
    <path d="M120 470 V260 a80 80 0 0 1 160 0 V470" fill="none" stroke="${a}" stroke-width="12"/>
    <path d="M120 380 H280" stroke="${c}" stroke-width="8" opacity=".7"/>
    <circle cx="200" cy="250" r="14" fill="${a}"/>`,
};

const BOOKS = [
  { slug: "salt-road", title: "The Salt Road", author: "Nadia Farouk", canvas: "indigo", motif: "wave", layout: "top" },
  { slug: "monsoon", title: "Notes on a Monsoon", author: "Ila Deshmukh", canvas: "slate", motif: "jali", layout: "bottom" },
  { slug: "cartographer", title: "The Compass and the Cartographer", author: "Tomás Ferreira", canvas: "bone", motif: "compass", layout: "top" },
  { slug: "jali", title: "Jali", author: "Priya Raghunathan", canvas: "terracotta", motif: "arch", layout: "bottom" },
  { slug: "paper-lanterns", title: "Paper Lanterns", author: "Kenji Watanabe", canvas: "indigo", motif: "sun", layout: "top" },
  { slug: "weight-of-water", title: "The Weight of Water", author: "Amara Okonkwo", canvas: "deepgreen", motif: "spiral", layout: "bottom" },
  { slug: "cold-coast", title: "Field Notes from a Cold Coast", author: "Ewan MacLeod", canvas: "slate", motif: "ladder", layout: "top" },
  { slug: "small-machines", title: "A Grammar of Small Machines", author: "O. V. Lindqvist", canvas: "ochre", motif: "agram", layout: "bottom" },
  { slug: "long-afternoon", title: "The Long Afternoon", author: "Sofia Marchetti", canvas: "saffronfield", motif: "moon", layout: "top" },
  { slug: "nightjar", title: "Nightjar", author: "D. K. Bhatt", canvas: "ink", motif: "kite", layout: "bottom" },
  { slug: "collected-weather", title: "Collected Weather", author: "Hana Suzuki", canvas: "moss", motif: "wave", layout: "top" },
  { slug: "ninth-gate", title: "The Ninth Gate of the Garden", author: "Reza Mirza", canvas: "plum", motif: "gate", layout: "bottom" },
  { slug: "indigo-alphabet", title: "An Indigo Alphabet", author: "Meera Joshi", canvas: "rose", motif: "lotus", layout: "top" },
  { slug: "tin-roofs", title: "Tin Roofs, Blue Hour", author: "Rui Almeida", canvas: "clay", motif: "rooftop", layout: "bottom" },
];

const width = 400, height = 600;

function titleSVG(book, ink, base) {
  const words = book.title.split(" ");
  // Wrap to at most 3 lines of ~16 chars.
  const lines = [];
  let line = "";
  for (const w of words) {
    if ((line + " " + w).trim().length > 16 && line) { lines.push(line.trim()); line = w; }
    else line = (line + " " + w).trim();
  }
  if (line) lines.push(line.trim());
  const size = lines.length >= 3 ? 34 : lines.length === 2 ? 38 : 44;
  const top = book.layout === "top" ? 60 : 600 - 96 - lines.length * (size + 4);
  const anchor = book.layout === "top" ? "hanging" : "auto";
  let y = book.layout === "top" ? top : top;
  const tspans = lines.map((l, i) => `<tspan x="40" dy="${i === 0 ? 0 : size + 2}">${l.replace(/&/g, "&amp;")}</tspan>`).join("");
  const authorY = book.layout === "top"
    ? top + lines.length * (size + 2) + 26
    : 600 - 40;
  // A subtle base-tone scrim behind the title block keeps text legible over
  // whatever motif sits behind it, and reads as a designed label band.
  const blockTop = book.layout === "top" ? 0 : Math.max(0, top - 20);
  const blockBottom = book.layout === "top" ? authorY + 12 : 600;
  const scrim = `<rect x="0" y="${blockTop}" width="${width}" height="${blockBottom - blockTop}" fill="${base}" opacity=".9"/>`;
  return `
    ${scrim}
    <text x="40" y="${y}" font-family="${SERIF}" font-size="${size}" font-weight="600" fill="${ink}" letter-spacing="-0.6">${tspans}</text>
    <text x="40" y="${authorY}" font-family="${GROTESK}" font-size="17" font-weight="500" fill="${ink}" opacity=".72" letter-spacing="0.4">${book.author.replace(/&/g, "&amp;")}</text>`;
}

for (const book of BOOKS) {
  const [base, ink] = CANVAS[book.canvas];
  // Accent: the ink of the canvas so the motif reads but stays on canvas.
  const accent = ink;
  const motif = MOTIF[book.motif](base, accent);
  // Keep the motif in its own band so it never runs under the title:
  // top-laid titles occupy y 44-215, bottom-laid titles y 392-560.
  const bandY = book.layout === "top" ? 360 : 250;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
  <rect width="${width}" height="${height}" fill="${base}"/>
  <rect x="14" y="14" width="${width - 28}" height="${height - 28}" fill="none" stroke="${accent}" stroke-width="1.5" opacity=".22"/>
  <g opacity=".95" transform="translate(200 ${bandY}) scale(.7) translate(-200 -300)">${motif}</g>
  ${titleSVG(book, ink, base)}
</svg>`;
  fs.writeFileSync(path.join(OUT, `${book.slug}.svg`), svg);
}

console.log(`Wrote ${BOOKS.length} covers to ${OUT}`);
