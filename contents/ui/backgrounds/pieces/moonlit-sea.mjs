/* moonlit-sea: a full moon over a slow sea, with a lighthouse that watches the cursor. */
import { Grid, fbm, gradient, palette, KEYS, rng, clamp } from "../lib/kit.mjs";

const SKY = gradient(["#0e1838", "#24396e", "#4a6aa8", "#8aa6d6"], 10);   // 0-9
const SEA = gradient(["#071226", "#123063", "#2c5a9a", "#6b93cc"], 10);   // a-j
const MOON = gradient(["#f7e7a8", "#fff8e0"], 4);                          // k-n
const BEAM = gradient(["#4a5a80", "#8c8a78", "#d8c888", "#fff2b8"], 4);    // 25-28
const pal = palette([...SKY, ...SEA, ...MOON, "#dfe8ff",                   // o = star (24)
  ...BEAM, "#d4d6e0", "#a83c3c", "#2a2a3a"]);                              // 29 white, 30 red, 31 rock

export const meta = {
  slug: "moonlit-sea",
  name: "Moonlit Sea",
  category: "landscapes",
  note: "A full moon over a calm night sea, with a lighthouse beam that follows the cursor.",
  tags: ["night", "ocean", "moon", "lighthouse", "wallpaper", "hero"],
  cols: 96, rows: 36, fps: 20,
  palette: pal,
};

const SHADE = " ░▒▓█";

// Beam tuning
const TURN_SPEED = 0.6;    // max radians per second
const EASE = 1.2;          // higher = settles onto the cursor faster
const HALF_WIDTH = 0.11;   // half the beam's spread, in radians
const REACH = 75;          // how far the light carries, in columns

export function create() {
  const { cols, rows } = meta;
  const g = new Grid(cols, rows);
  const horizon = Math.floor(rows * 0.56);
  const mx = cols * 0.66, my = rows * 0.25, mr = 6.5;
  const lx = 14, ly = 10;  // lamp position, in cells
  const r = rng(7);
  const stars = Array.from({ length: 55 }, () => [Math.floor(r() * cols), Math.floor(r() * (horizon - 6)), r() * 6.28]);

  // Parts that never change with time, computed once
  const skyBase = new Float32Array(cols * horizon);
  for (let y = 0; y < horizon; y++) for (let x = 0; x < cols; x++) {
    const dm = Math.hypot((x - mx) / 2, y - my);
    skyBase[x + y * cols] = 0.25 + (y / horizon) * 0.35 + Math.exp(-dm / 9) * 0.5;
  }
  const moonCells = [];
  for (let y = 0; y < horizon; y++) for (let x = 0; x < cols; x++) {
    const d = Math.hypot((x - mx) / mr, (y - my) / (mr * 0.5));
    if (d < 1) {
      const crater = fbm(x * 0.4, y * 0.8, 2) > 0.62;
      moonCells.push([x, y, crater ? "▓" : "█", KEYS[20 + Math.min(3, Math.floor((1 - d) * 4 + (crater ? -1 : 0)))]]);
    }
  }
  const seaBase = new Float32Array(cols * rows);
  const seaBeam = new Float32Array(cols * rows);
  for (let y = horizon; y < rows; y++) {
    const depth = (y - horizon) / (rows - horizon);
    for (let x = 0; x < cols; x++) {
      const i = x + y * cols;
      seaBase[i] = 0.55 - depth * 0.35;
      seaBeam[i] = Math.exp(-(((x - mx) / (4 + depth * 12)) ** 2));
    }
  }

  // Polar coordinates of every cell as seen from the lamp (cells are twice as tall as wide)
  const cellAngle = new Float32Array(cols * rows);
  const cellFall = new Float32Array(cols * rows);
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
    const dx = x - lx, dy = (y - ly) * 2;
    cellAngle[x + y * cols] = Math.atan2(dy, dx);
    cellFall[x + y * cols] = clamp(1.15 - Math.hypot(dx, dy) / REACH);
  }

  // Wrap an angle difference into -PI..PI so the beam turns the short way round
  const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));

  let angle = 0, lastT = 0;

  // How brightly the beam lights a cell, 0..1
  const lightAt = (i) => {
    const off = Math.abs(wrap(cellAngle[i] - angle));
    return off < HALF_WIDTH ? (1 - off / HALF_WIDTH) * cellFall[i] : 0;
  };
  const beamKey = (l) => KEYS[25 + Math.min(3, Math.floor(l * 4))];
  // Foreground cells need the beam applied after they are drawn, keeping their glyph
  const litSet = (x, y, ch, key) => {
    if (!g.inside(x, y)) return;
    const l = lightAt(x + y * cols);
    g.set(x, y, ch, l > 0.08 ? beamKey(l) : key);
  };

  // pointer is { x, y } in cell units, or null
  return (t, pointer) => {
    const dt = Math.min(0.2, Math.max(0, t - lastT));
    lastT = t;
    if (pointer) {
      const target = Math.atan2((pointer.y - ly) * 2, pointer.x - lx);
      const step = wrap(target - angle) * (1 - Math.exp(-EASE * dt));
      angle = wrap(angle + Math.max(-TURN_SPEED * dt, Math.min(TURN_SPEED * dt, step)));
    } else {
      angle = wrap(angle + 0.25 * dt);  // slow sweep until the cursor shows up
    }

    g.clear();
    // sky: a gradient lit around the moon, with slow cloud bands
    const tSky = t * 0.04;
    for (let y = 0; y < horizon; y++) {
      const yy = y * 0.16;
      for (let x = 0; x < cols; x++) {
        const i = x + y * cols;
        const cloud = fbm(x * 0.035 + tSky, yy, 4);
        const v = clamp(skyBase[i] + (cloud - 0.5) * 0.6);
        const shade = 1 + Math.min(3, Math.floor(v * 4));
        const l = lightAt(i);
        if (l > 0.08) g.set(x, y, SHADE[Math.min(4, shade + 1)], beamKey(l));
        else g.set(x, y, SHADE[shade], KEYS[Math.min(9, Math.floor(v * 10))]);
      }
    }
    for (const [sx, sy, ph] of stars) {
      const tw = Math.sin(t * 1.6 + ph);
      if (tw > 0) g.set(sx, sy, tw > 0.75 ? "*" : "·", "o");
    }
    // the moon, with a soft limb
    for (const [x, y, ch, key] of moonCells)
      g.set(x, y, ch, key);
    // the sea: moving swell, darker with depth, a broken moon path down the middle
    const tSea = t * 0.3, tRise = t * 0.1, tGlint = t * 2.6;
    for (let y = horizon; y < rows; y++) {
      const yy = y * 0.6;
      for (let x = 0; x < cols; x++) {
        const i = x + y * cols;
        const w = fbm(x * 0.07 - tSea, yy + tRise, 3);
        const beam = seaBeam[i];
        if (beam >= 0.5) {
          const glint = beam * (0.55 + 0.45 * Math.sin(tGlint + x * 0.6 + y * 1.3)) * (w > 0.45 ? 1 : 0.4);
          if (glint > 0.5) {
            g.set(x, y, glint > 0.78 ? "█" : "▓", KEYS[20 + (glint > 0.78 ? 3 : 1)]);
            continue;
          }
        }
        const v = clamp(seaBase[i] + (w - 0.5) * 0.9);
        const shade = 1 + Math.min(3, Math.floor(v * 4));
        const l = lightAt(i);
        if (l > 0.08) g.set(x, y, SHADE[Math.min(4, shade + 1)], beamKey(l));
        else g.set(x, y, SHADE[shade], KEYS[10 + Math.min(9, Math.floor(v * 10))]);
      }
    }

    // the rocks
    for (let k = 0; k < 5; k++) {
      const half = 4 + k * 2;
      for (let x = lx - half; x <= lx + half; x++)
        litSet(x, horizon + 1 + k, Math.abs(x - lx) > half - 2 ? "▓" : "█", KEYS[31]);
    }
    // the tower, striped and slightly wider at the base
    for (let y = ly + 2; y <= horizon; y++) {
      const half = y > ly + 6 ? 2 : 1;
      const key = KEYS[Math.floor((y - ly - 2) / 3) % 2 ? 30 : 29];
      for (let x = lx - half; x <= lx + half; x++) litSet(x, y, "█", key);
    }
    // roof, lamp room and gallery
    for (let x = lx - 1; x <= lx + 1; x++) {
      litSet(x, ly - 1, "▓", KEYS[30]);
      litSet(x, ly, "█", KEYS[28]);
    }
    for (let x = lx - 2; x <= lx + 2; x++) litSet(x, ly + 1, "▓", KEYS[29]);

    return g.frame();
  };
}