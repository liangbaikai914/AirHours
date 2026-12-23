// 生成 AirHours 应用图标（1024x1024 PNG），运行：node tools/gen_icon.js
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const W = 1024, H = 1024;
const buf = Buffer.alloc(W * H * 4);

const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
const mix = (a, b, t) => a + (b - a) * t;
const mix3 = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)];
const smooth = (e0, e1, x) => { const t = clamp((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t); };
const deg = 180 / Math.PI;

// ---- 工具：点到线段的距离 ----
function segDist(px, py, ax, ay, bx, by) {
  const vx = bx - ax, vy = by - ay, wx = px - ax, wy = py - ay;
  const t = clamp((wx * vx + wy * vy) / (vx * vx + vy * vy), 0, 1);
  return Math.hypot(px - (ax + vx * t), py - (ay + vy * t));
}
// ---- 圆角矩形 SDF ----
function sdRoundRect(px, py, cx, cy, hw, hh, r) {
  const dx = Math.abs(px - cx) - (hw - r);
  const dy = Math.abs(py - cy) - (hh - r);
  const ox = Math.max(dx, 0), oy = Math.max(dy, 0);
  return Math.hypot(ox, oy) + Math.min(Math.max(dx, dy), 0) - r;
}
// ---- 圆弧 SDF（带圆头），角度单位为度，a0->a1 逆时针（屏幕坐标 y 向下，角度按数学方向计算）----
function sdArc(px, py, cx, cy, R, a0, a1, sweep) {
  const dx = px - cx, dy = py - cy;
  let a = Math.atan2(dy, dx) * deg;
  if (a < 0) a += 360;
  let s = a0, e = a0 + sweep;
  // 归一到 [s, s+360)
  let an = a;
  while (an < s) an += 360;
  while (an >= s + 360) an -= 360;
  if (an >= s && an <= e) {
    return Math.abs(Math.hypot(dx, dy) - R);
  }
  const p0 = [cx + R * Math.cos(s / deg), cy + R * Math.sin(s / deg)];
  const p1 = [cx + R * Math.cos(e / deg), cy + R * Math.sin(e / deg)];
  return Math.min(Math.hypot(px - p0[0], py - p0[1]), Math.hypot(px - p1[0], py - p1[1]));
}

// ---- 配色 ----
const C_BG_A = [0.17, 0.25, 0.80];
const C_BG_B = [0.40, 0.23, 0.78];
const C_MINT = [0.22, 0.85, 0.74];
const C_PINK = [1.00, 0.45, 0.62];
const C_ACCENT = [0.34, 0.55, 1.00];
const C_ACCENT2 = [0.60, 0.42, 0.97];

const RING_C = [512, 512];
const RING_R = 342;
const RING_W = 27; // 半宽
const RING_START = 100; // 起点角度（度），底部偏左
const RING_SWEEP = 338; // 弧长（度），底部留缺口
const G_STOPS = [
  [0.00, [0.36, 0.64, 1.00]],
  [0.33, [0.23, 0.85, 0.77]],
  [0.66, [1.00, 0.45, 0.63]],
  [1.00, [0.62, 0.42, 0.98]],
];
function gradColor(t) {
  t = clamp(t, 0, 1);
  for (let i = 0; i < G_STOPS.length - 1; i++) {
    const [t0, c0] = G_STOPS[i], [t1, c1] = G_STOPS[i + 1];
    if (t >= t0 && t <= t1) return mix3(c0, c1, (t - t0) / (t1 - t0));
  }
  return G_STOPS[G_STOPS.length - 1][1];
}

// ---- 耳机形状参数 ----
const BAND_C = [512, 498], BAND_R = 232, BAND_W = 27; // 头梁半宽
const BAND_START = 196, BAND_SWEEP = 148;
const CUP_HW = 56, CUP_HH = 96, CUP_R = 48;
const CUP_Y = 574;
const CUP_L = [512 - 246, CUP_Y];
const CUP_RT = [512 + 246, CUP_Y];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    const px = x + 0.5, py = y + 0.5;
    let r, g, b;

    // ===== 背景：斜向渐变 + 极光 =====
    const t = clamp((px * 0.55 + py * 0.45) / 1024, 0, 1);
    let col = mix3(C_BG_A, C_BG_B, t);
    // 底部深一点，营造层次
    const vign = 1 - 0.22 * smooth(0.55, 1.05, (Math.hypot(px - 512, py - 512) / 720));
    col = [col[0] * vign, col[1] * vign, col[2] * vign];
    function glow(cx, cy, rad, c, k) {
      const d = Math.hypot(px - cx, py - cy) / rad;
      const f = Math.exp(-d * d) * k;
      col = [col[0] + (1 - col[0]) * c[0] * f, col[1] + (1 - col[1]) * c[1] * f, col[2] + (1 - col[2]) * c[2] * f];
    }
    glow(170, 880, 420, C_MINT, 0.52);
    glow(880, 150, 400, C_PINK, 0.42);
    glow(860, 820, 360, C_ACCENT, 0.35);
    glow(120, 140, 360, C_ACCENT2, 0.30);
    r = col[0]; g = col[1]; b = col[2];

    // ===== 圆环内侧的磨砂玻璃盘 =====
    const dc = Math.hypot(px - RING_C[0], py - RING_C[1]);
    const disk = 1 - smooth(RING_R - RING_W - 2, RING_R - RING_W + 6, dc);
    if (disk > 0) {
      const a = disk * 0.10;
      r = mix(r, 1, a); g = mix(g, 1, a); b = mix(b, 1, a);
    }

    // ===== 进度圆环 =====
    // 参数化角度：从 RING_START 顺时针扫过 RING_SWEEP（屏幕坐标 y 向下，顺时针为角度增大）
    let ang = Math.atan2(py - RING_C[1], px - RING_C[0]) * deg;
    if (ang < 0) ang += 360;
    let rel = ang - RING_START;
    if (rel < 0) rel += 360;
    const inArc = rel <= RING_SWEEP;
    let dRing;
    let relColor = rel;
    if (inArc) {
      dRing = Math.abs(dc - RING_R) - RING_W;
    } else {
      const c0 = [RING_C[0] + RING_R * Math.cos(RING_START / deg), RING_C[1] + RING_R * Math.sin(RING_START / deg)];
      const c1 = [RING_C[0] + RING_R * Math.cos((RING_START + RING_SWEEP) / deg), RING_C[1] + RING_R * Math.sin((RING_START + RING_SWEEP) / deg)];
      const d0 = Math.hypot(px - c0[0], py - c0[1]);
      const d1 = Math.hypot(px - c1[0], py - c1[1]);
      dRing = Math.min(d0, d1) - RING_W;
      relColor = d0 <= d1 ? 0 : RING_SWEEP;
    }
    const ringCol = gradColor(relColor / RING_SWEEP);
    // 外发光
    const glowAmt = Math.exp(-Math.pow(Math.max(dRing, 0) / 20, 2)) * 0.55;
    r = Math.min(1, r + ringCol[0] * glowAmt * 0.7);
    g = Math.min(1, g + ringCol[1] * glowAmt * 0.7);
    b = Math.min(1, b + ringCol[2] * glowAmt * 0.7);
    // 环体
    const ringA = smooth(1.2, -1.2, dRing);
    if (ringA > 0) {
      // 内侧边缘一条高光
      const hi = smooth(0.30, 0.15, (dc - (RING_R - RING_W)) / (RING_W * 2)) * 0.22;
      const rc = [Math.min(1, ringCol[0] + hi), Math.min(1, ringCol[1] + hi), Math.min(1, ringCol[2] + hi)];
      // 顶端轻微提亮
      const topLight = 1 - 0.16 * smooth(0.2, 1.0, (py - (RING_C[1] - RING_R)) / (RING_R * 2));
      r = mix(r, rc[0] * topLight, ringA);
      g = mix(g, rc[1] * topLight, ringA);
      b = mix(b, rc[2] * topLight, ringA);
    }

    // ===== 耳机（头梁 + 耳罩）=====
    const dBand = sdArc(px, py, BAND_C[0], BAND_C[1], BAND_R, BAND_START, BAND_START + BAND_SWEEP, BAND_SWEEP) - BAND_W;
    // 注：sdArc 的 a0 语义为起始角，sweep 需覆盖 [start, start+sweep]；头梁从 196° 扫到 344°
    const dCupL = sdRoundRect(px, py, CUP_L[0], CUP_L[1], CUP_HW, CUP_HH, CUP_R);
    const dCupR = sdRoundRect(px, py, CUP_RT[0], CUP_RT[1], CUP_HW, CUP_HH, CUP_R);
    let dHead = Math.min(dBand, Math.min(dCupL, dCupR));

    // 投影
    const sh = Math.exp(-Math.pow(Math.max(dHead, 0) / 30, 2)) * 0.42 * (dHead > 0 ? 1 : 0);
    r *= 1 - sh; g *= 1 - sh; b *= 1 - sh;

    const headA = smooth(1.2, -1.2, dHead);
    if (headA > 0) {
      const ty = clamp((py - (BAND_C[1] - BAND_R - BAND_W)) / 260, 0, 1);
      const white = mix3([1.0, 1.0, 1.0], [0.84, 0.89, 1.0], ty);
      // 耳罩内衬细节
      let detail = 0;
      const dl = sdRoundRect(px, py, CUP_L[0], CUP_L[1] + 6, 24, 58, 24);
      const dr = sdRoundRect(px, py, CUP_RT[0], CUP_RT[1] + 6, 24, 58, 24);
      detail = smooth(1.2, -1.2, Math.min(dl, dr));
      const cc = mix3(white, [0.36, 0.34, 0.78], 0.30);
      const fr = mix(white[0], cc[0], detail), fg = mix(white[1], cc[1], detail), fb = mix(white[2], cc[2], detail);
      r = mix(r, fr, headA); g = mix(g, fg, headA); b = mix(b, fb, headA);
      // 顶部柔和高光
      const spec = Math.exp(-Math.pow((px - 512) / 150, 2) - Math.pow((py - (BAND_C[1] - BAND_R)) / 46, 2)) * 0.35 * headA;
      r = Math.min(1, r + spec); g = Math.min(1, g + spec); b = Math.min(1, b + spec);
    }

    const idx = (y * W + x) * 4;
    buf[idx] = Math.round(clamp(r, 0, 1) * 255);
    buf[idx + 1] = Math.round(clamp(g, 0, 1) * 255);
    buf[idx + 2] = Math.round(clamp(b, 0, 1) * 255);
    buf[idx + 3] = 255;
  }
}

// ===== PNG 编码 =====
const crcTable = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();
function crc32(b) {
  let c = 0xffffffff;
  for (let i = 0; i < b.length; i++) c = crcTable[(c ^ b[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const td = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(td), 0);
  return Buffer.concat([len, td, crc]);
}
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4);
ihdr[8] = 8; ihdr[9] = 6; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;
const raw = Buffer.alloc(H * (1 + W * 4));
for (let y = 0; y < H; y++) {
  raw[y * (1 + W * 4)] = 0;
  buf.copy(raw, y * (1 + W * 4) + 1, y * W * 4, (y + 1) * W * 4);
}
const png = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  chunk("IHDR", ihdr),
  chunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
  chunk("IEND", Buffer.alloc(0)),
]);
const out = path.join(__dirname, "..", "AirHours", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png");
fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, png);
console.log("written", out, png.length, "bytes");
