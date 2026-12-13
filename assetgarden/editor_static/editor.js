// Top-view section editor. The section is edited in memory (`sec`, the same shape as the YAML) and saved
// to the server, which writes the YAML and rebuilds the Godot scene.
// Frame: x east (right on screen), z south (down on screen), tile from -24 to 24. turn 0 faces +z (south).
"use strict";

const $ = (id) => document.getElementById(id);
const canvas = $("map");
const ctx = canvas.getContext("2d");

let TILE = 48, HALF = 24;
let sec = null;            // the section being edited
let assets = {};           // id -> {id, group, w, d, h}
let neighbours = [];
let ground = null;      // {n, heights, water}: the tile's ground as `ag world` builds it (refreshed on save)
let groundImage = null; // the ground shaded from the north-west, water blue, one pixel per height sample
let view = { cx: 0, cz: 0, k: 14 };   // centre (m) and scale (px per m)
let sel = [];              // selected items: {t: "prop"|"building"|"connector"|"surface"|"boundary"|"stream"|"walk", i}
let selPoint = null;       // {owner: "surface"|"boundary"|"stream"|"walk", i, p} handle picked within a selected line
let armed = null;          // asset id waiting to be placed by a click
let drag = null;           // current mouse gesture
let hover = null;
let undoStack = [], redoStack = [];
let savedJSON = "";
let snap = false;
let mouse = { x: 0, z: 0 };
let here = null;           // {x, z, yaw}: where the walker stood when E was pressed in the game, or null
let hereSeq = 0;           // the server bumps it each time the game moves "you are here"

const SURFACE_COLOR = { dirt: "#8b6b45", cobbles: "#8e8b82", grass: "#5f7f3c" };
// hedges, walls and fences (sections.py BOUNDARY_KINDS): colour and thickness in metres; a gate leaves GATE_M
const BOUNDARY_STYLE = { hedge: ["#2f5524", 1.0], wall: ["#9a968c", 0.6], fence: ["#7a5a36", 0.2] };
const GATE_M = 3.0;
const GROUP_COLOR = {
  street: "#6aa6d8", market: "#e0a24a", countryside: "#b8c95a", garden: "#6fd08a", mystic: "#b48ae0",
  landmarks: "#e07a6a",
};

// ------------------------------------------------------------------------------------------- utilities

const rad = (d) => (d * Math.PI) / 180;
const round = (v, step) => Math.round(v / step) * step;
const fix = (v) => Math.round(v * 1000) / 1000;
const posStep = () => (snap ? 0.5 : 0.05);
const clone = (o) => JSON.parse(JSON.stringify(o));

function toScreen(x, z) {
  return [(x - view.cx) * view.k + canvas.width / 2, (z - view.cz) * view.k + canvas.height / 2];
}
function toWorld(sx, sz) {
  return [(sx - canvas.width / 2) / view.k + view.cx, (sz - canvas.height / 2) / view.k + view.cz];
}
// local (lx, lz) of something turned `turn` degrees -> world offset (Godot's turn about y)
function rotate(lx, lz, turn) {
  const c = Math.cos(rad(turn)), s = Math.sin(rad(turn));
  return [c * lx + s * lz, -s * lx + c * lz];
}
function distToSegment(px, pz, ax, az, bx, bz) {
  const dx = bx - ax, dz = bz - az;
  const l2 = dx * dx + dz * dz;
  let t = l2 ? ((px - ax) * dx + (pz - az) * dz) / l2 : 0;
  t = Math.max(0, Math.min(1, t));
  return [Math.hypot(px - (ax + t * dx), pz - (az + t * dz)), t];
}
function distToLine(px, pz, pts) {
  let best = Infinity, seg = -1;
  for (let i = 0; i + 1 < pts.length; i++) {
    const [d] = distToSegment(px, pz, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]);
    if (d < best) { best = d; seg = i; }
  }
  return [best, seg];
}
// the whole box of a prop (a tree's canopy), [width, depth]
function footprint(p) {
  const a = assets[p.id];
  const s = p.scale || 1;
  return a ? [a.w * s, a.d * s] : [1, 1];
}
// where it meets the ground (a tree's trunk): {x, z} centre in the world, w, d
function baseOf(p) {
  const a = assets[p.id];
  const s = p.scale || 1;
  if (!a) return { x: p.x, z: p.z, w: 1, d: 1 };
  const [ox, oz] = rotate(a.bx * s, a.bz * s, p.turn);
  return { x: p.x + ox, z: p.z + oz, w: a.bw * s, d: a.bd * s };
}
// solid all the way down (a bale, a crate) rather than standing on a trunk or legs (a tree, a shrub, a table)
function isSolid(a) {
  return !!a && a.bw * a.bd >= 0.6 * a.w * a.d;
}
function insideRotRect(px, pz, cx, cz, w, d, turn) {
  // world -> local is the inverse turn
  const [lx, lz] = rotate(px - cx, pz - cz, -turn);
  return Math.abs(lx) <= w / 2 && Math.abs(lz) <= d / 2;
}

// ----------------------------------------------------------------------------------------------- stacking
// A prop whose centre lands on another prop rests on its top (y = that prop's y + height), so bales pile up.
// Only low, solid props carry others (not a shrub's or tree's canopy), and tall props (a tree) never stack.
const STACK_MAX_H = 2;

function propTop(q) {
  const a = assets[q.id];
  return (q.y || 0) + (a ? a.h : 1) * (q.scale || 1);
}
// the height a prop at its (x, z) would rest at, on the props in `under` (indices), or 0 on the ground
function restHeight(p, under) {
  let y = 0;
  const pa = assets[p.id];
  if (pa && pa.h * (p.scale || 1) > STACK_MAX_H) return 0;
  for (const j of under) {
    const q = sec.props[j];
    if (propTop(q) - (q.y || 0) > STACK_MAX_H || !isSolid(assets[q.id])) continue;
    const [w, d] = footprint(q);
    if (insideRotRect(p.x, p.z, q.x, q.z, w, d, q.turn)) y = Math.max(y, propTop(q));
  }
  return fix(y);
}
// props resting on the given ones (and on those, ...): they ride along when their base moves
function riders(base) {
  const out = new Set(base);
  let grew = true;
  while (grew) {
    grew = false;
    sec.props.forEach((p, i) => {
      if (out.has(i) || !(p.y > 0)) return;
      for (const j of out) {
        const q = sec.props[j];
        const [w, d] = footprint(q);
        if (Math.abs(propTop(q) - p.y) < 0.02 && insideRotRect(p.x, p.z, q.x, q.z, w, d, q.turn)) {
          out.add(i); grew = true; return;
        }
      }
    });
  }
  base.forEach((i) => out.delete(i));
  return [...out];
}
// after moving the props `moved`, let each land on whatever is under it, lowest first so piles keep together
function settle(moved, origY) {
  const fixed = sec.props.map((_, i) => i).filter((i) => !moved.includes(i));
  const order = [...moved].sort((a, b) => (origY[a] ?? 0) - (origY[b] ?? 0));
  for (const i of order) {
    sec.props[i].y = restHeight(sec.props[i], fixed);
    fixed.push(i);
  }
}
// props in drawing order: lowest first (hit testing walks it backwards, so the top of a pile is picked)
function propOrder() {
  return sec.props.map((_, i) => i).sort((a, b) => (sec.props[a].y || 0) - (sec.props[b].y || 0) || a - b);
}

// ------------------------------------------------------------------------------------------ undo, dirty

function checkpoint() {
  undoStack.push(JSON.stringify(sec));
  if (undoStack.length > 300) undoStack.shift();
  redoStack = [];
}
function undo() {
  if (!undoStack.length) return;
  redoStack.push(JSON.stringify(sec));
  sec = JSON.parse(undoStack.pop());
  sel = sel.filter(valid); selPoint = null;
  changed();
}
function redo() {
  if (!redoStack.length) return;
  undoStack.push(JSON.stringify(sec));
  sec = JSON.parse(redoStack.pop());
  sel = sel.filter(valid); selPoint = null;
  changed();
}
function valid(s) {
  if (s.t === "walk") return true;
  const list = listOf(s.t);
  return list && s.i < list.length;
}
function listOf(t) {
  return { prop: sec.props, building: sec.buildings, connector: sec.connectors, surface: sec.surfaces,
           boundary: sec.boundaries, stream: sec.streams }[t];
}
function isLine(t) {
  return t === "surface" || t === "boundary" || t === "stream" || t === "walk" || t === "branch";
}
// every walk path: the main one and the branches the walker may turn onto (sec.walks)
function allWalks() {
  return [sec.walk, ...sec.walks].filter((w) => w.length > 1);
}
// the points of a line (a road or path, a boundary, the walk path) by its type and index
function linePoints(t, i) {
  return t === "walk" ? sec.walk : t === "branch" ? sec.walks[i] : listOf(t)[i].points;
}
function itemOf(s) {
  return s.t === "walk" ? sec.walk : s.t === "branch" ? sec.walks[s.i] : listOf(s.t)[s.i];
}
function dirty() {
  return JSON.stringify(sec) !== savedJSON;
}
function changed(keepInspector) {
  $("save").classList.toggle("dirty", dirty());
  document.title = (dirty() ? "• " : "") + `${sec.name} — section editor`;
  if (!keepInspector) inspector();
  draw();
}
function status(msg, kind) {
  const el = $("status");
  el.textContent = msg;
  el.className = kind || "";
}

// --------------------------------------------------------------------------------------------- drawing

function resize() {
  const r = canvas.getBoundingClientRect();
  canvas.width = Math.max(100, r.width * devicePixelRatio);
  canvas.height = Math.max(100, r.height * devicePixelRatio);
  draw();
}

function frameTile() {
  view.cx = 0; view.cz = 0;
  view.k = Math.min(canvas.width, canvas.height) / (TILE + 10);
  draw();
}

function line(pts, width, color, dash) {
  if (pts.length < 2) return;
  ctx.beginPath();
  pts.forEach(([x, z], i) => {
    const [sx, sz] = toScreen(x, z);
    i ? ctx.lineTo(sx, sz) : ctx.moveTo(sx, sz);
  });
  ctx.lineWidth = width;
  ctx.strokeStyle = color;
  ctx.setLineDash(dash || []);
  ctx.stroke();
  ctx.setLineDash([]);
}

function label(text, x, z, color, size, dy) {
  const [sx, sz] = toScreen(x, z);
  ctx.font = `${size || 12 * devicePixelRatio}px system-ui, sans-serif`;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.lineWidth = 3 * devicePixelRatio;
  ctx.strokeStyle = "rgba(0,0,0,.65)";
  ctx.strokeText(text, sx, sz + (dy || 0));
  ctx.fillStyle = color || "#fff";
  ctx.fillText(text, sx, sz + (dy || 0));
}

// draw within a turned frame at (x, z): callback draws in local metres (x across, z toward the front)
function inFrame(x, z, turn, fn) {
  const [sx, sz] = toScreen(x, z);
  const c = Math.cos(rad(turn)), s = Math.sin(rad(turn));
  ctx.save();
  ctx.translate(sx, sz);
  ctx.transform(c * view.k, -s * view.k, s * view.k, c * view.k, 0, 0);
  fn();
  ctx.restore();
}

// The ground's relief: shading from the north-west, water in blue, contour lines every metre (every 5 m bolder).
function setGround(g) {
  ground = g;
  groundImage = null;
  if (!g) return;
  const n = g.n, h = g.heights;
  const img = document.createElement("canvas");
  img.width = n; img.height = n;
  const c = img.getContext("2d");
  const data = c.createImageData(n, n);
  for (let j = 0; j < n; j++) {
    for (let i = 0; i < n; i++) {
      const k = j * n + i;
      const dx = h[j * n + Math.min(i + 1, n - 1)] - h[j * n + Math.max(i - 1, 0)];
      const dz = h[Math.min(j + 1, n - 1) * n + i] - h[Math.max(j - 1, 0) * n + i];
      const shade = Math.max(0.55, Math.min(1.35, 1 - (dx + dz) * 0.35));  // lit from the north-west
      const w = g.water[k];
      let rgb;
      if (w !== null && h[k] < w) {
        const d = Math.min(1, (w - h[k]) / 3);
        rgb = [40 - 25 * d, 95 - 45 * d, 130 - 40 * d];
      } else {
        rgb = [77 * shade, 106 * shade, 48 * shade];
      }
      data.data.set([...rgb, 255], k * 4);
    }
  }
  c.putImageData(data, 0, 0);
  groundImage = img;
}

function contours() {
  // marching squares over the height grid; returns [[level, [[x0, z0, x1, z1], ...]], ...]
  const n = ground.n, h = ground.heights, s = TILE / (n - 1);
  const lo = Math.floor(Math.min(...h)), hi = Math.ceil(Math.max(...h));
  const out = [];
  for (let lv = lo; lv <= hi; lv++) {
    const segs = [];
    for (let j = 0; j < n - 1; j++) {
      for (let i = 0; i < n - 1; i++) {
        const c = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]].map(([a, b]) => [a, b, h[b * n + a]]);
        const pts = [];
        for (let e = 0; e < 4; e++) {
          const [ax, az, av] = c[e], [bx, bz, bv] = c[(e + 1) % 4];
          if ((av < lv) !== (bv < lv)) {
            const t = (lv - av) / (bv - av);
            pts.push([(ax + (bx - ax) * t) * s - HALF, (az + (bz - az) * t) * s - HALF]);
          }
        }
        if (pts.length === 2) segs.push([...pts[0], ...pts[1]]);
        if (pts.length === 4) segs.push([...pts[0], ...pts[1]], [...pts[2], ...pts[3]]);
      }
    }
    out.push([lv, segs]);
  }
  return out;
}

function drawGround(tx, tz) {
  if (!groundImage) return;
  const n = ground.n;
  // the image's pixels are the samples; stretch it so pixel centres land on the grid points
  ctx.imageSmoothingEnabled = true;
  const px = view.k * TILE / (n - 1);
  ctx.drawImage(groundImage, tx - px / 2, tz - px / 2, n * px, n * px);
  ctx.save();
  ctx.beginPath();
  ctx.rect(tx, tz, TILE * view.k, TILE * view.k);
  ctx.clip();
  for (const [lv, segs] of contours()) {
    ctx.beginPath();
    for (const [x0, z0, x1, z1] of segs) {
      const [ax, az] = toScreen(x0, z0), [bx, bz] = toScreen(x1, z1);
      ctx.moveTo(ax, az); ctx.lineTo(bx, bz);
    }
    const bold = lv % 5 === 0;
    ctx.strokeStyle = bold ? "rgba(255,240,200,.45)" : "rgba(255,240,200,.18)";
    ctx.lineWidth = (bold ? 1.5 : 1) * devicePixelRatio;
    ctx.stroke();
  }
  ctx.restore();
}

// ground height at (x, z), bilinear on the grid like Godot (null when there is no ground data)
function groundAt(x, z) {
  if (!ground) return null;
  const n = ground.n, h = ground.heights, s = TILE / (n - 1);
  const gx = Math.max(0, Math.min(n - 1, (x + HALF) / s)), gz = Math.max(0, Math.min(n - 1, (z + HALF) / s));
  const i = Math.min(Math.floor(gx), n - 2), j = Math.min(Math.floor(gz), n - 2);
  const fx = gx - i, fz = gz - j;
  const a = h[j * n + i], b = h[j * n + i + 1], c = h[(j + 1) * n + i], d = h[(j + 1) * n + i + 1];
  return (a + (b - a) * fx) * (1 - fz) + (c + (d - c) * fx) * fz;
}

function drawSurfaces(s, alpha) {
  for (const f of s.surfaces) {
    ctx.globalAlpha = alpha;
    ctx.lineJoin = "round";
    ctx.lineCap = "butt";
    line(f.points, f.width * view.k, SURFACE_COLOR[f.kind] || "#888");
    if (f.kind === "dirt" && f.ruts && view.k > 6) {
      ctx.globalAlpha = alpha * 0.35;
      for (const side of [-0.8, 0.8]) line(offsetLine(f.points, side), 0.3 * view.k, "#3c2a18");
    }
  }
  ctx.globalAlpha = 1;
}

// the point d metres along a line and the direction there
function along(pts, d) {
  for (let k = 0; k < pts.length - 1; k++) {
    const [ax, az] = pts[k], [bx, bz] = pts[k + 1];
    const l = Math.hypot(bx - ax, bz - az);
    if (d <= l || k === pts.length - 2) {
      const t = l ? Math.min(1, Math.max(0, d / l)) : 0;
      return [[ax + (bx - ax) * t, az + (bz - az) * t], [(bx - ax) / (l || 1), (bz - az) / (l || 1)]];
    }
    d -= l;
  }
  return [pts[0], [1, 0]];
}

function lineLength(pts) {
  let l = 0;
  for (let k = 0; k < pts.length - 1; k++) l += Math.hypot(pts[k + 1][0] - pts[k][0], pts[k + 1][1] - pts[k][1]);
  return l;
}

// streams (sections.py Stream): the bed at its width, with an arrow at the mouth showing which way it flows
function drawStreams(s, alpha, selected) {
  (s.streams || []).forEach((st, i) => {
    ctx.globalAlpha = alpha;
    ctx.lineJoin = "round";
    ctx.lineCap = "round";
    line(st.points, Math.max(st.width * view.k, 2 * devicePixelRatio), "#3d7fb8");
    if (selected && selected(i)) line(st.points, 1.5 * devicePixelRatio, "#fff", [4, 4]);
    const n = st.points.length;
    const [ax, az] = st.points[n - 2], [bx, bz] = st.points[n - 1];
    const l = Math.hypot(bx - ax, bz - az) || 1;
    const ux = (bx - ax) / l, uz = (bz - az) / l, h = Math.max(st.width, 1.5);
    line([[bx - ux * h - uz * h * 0.6, bz - uz * h + ux * h * 0.6], [bx, bz], [bx - ux * h + uz * h * 0.6, bz - uz * h - ux * h * 0.6]],
      2 * devicePixelRatio, "#cfe6ff");
  });
  ctx.globalAlpha = 1;
}

function drawBoundaries(s, alpha, selected) {
  (s.boundaries || []).forEach((b, i) => {
    const [color, w] = BOUNDARY_STYLE[b.kind] || ["#888", 0.5];
    ctx.globalAlpha = alpha;
    ctx.lineJoin = "round";
    ctx.lineCap = "butt";
    const px = Math.max(w * view.k, 2 * devicePixelRatio);
    line(b.points, px, color, b.kind === "fence" ? [6 * devicePixelRatio, 3 * devicePixelRatio] : undefined);
    if (selected && selected(i)) line(b.points, 1.5 * devicePixelRatio, "#fff", [4, 4]);
    for (const g of b.gates || []) {  // a gate: the gap in the line, with the gate across it
      const [[x, z], [ux, uz]] = along(b.points, g);
      const h = GATE_M / 2;
      line([[x - ux * h, z - uz * h], [x + ux * h, z + uz * h]], px + 2 * devicePixelRatio, "#6f8f4a");
      line([[x - ux * h, z - uz * h], [x + ux * h, z + uz * h]], 3 * devicePixelRatio, "#d8b77a");
    }
  });
  ctx.globalAlpha = 1;
}

function offsetLine(pts, d) {
  // parallel line d metres to the right (for the wheel ruts), mitred at the joints
  return pts.map((p, i) => {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)];
    let dx = b[0] - a[0], dz = b[1] - a[1];
    const l = Math.hypot(dx, dz) || 1;
    dx /= l; dz /= l;
    return [p[0] - dz * d, p[1] + dx * d];
  });
}

function drawBuilding(b, alpha, selected) {
  const [w, , d] = b.size;
  inFrame(b.at[0], b.at[1], b.turn, () => {
    ctx.globalAlpha = alpha;
    ctx.fillStyle = b.wall;
    ctx.fillRect(-w / 2, -d / 2, w, d);
    // roof: two slopes either side of the ridge, which runs along x
    ctx.fillStyle = b.roof;
    ctx.globalAlpha = alpha * 0.85;
    ctx.fillRect(-w / 2 + 0.25, -d / 2 + 0.25, w - 0.5, d / 2 - 0.3);
    ctx.globalAlpha = alpha * 0.65;
    ctx.fillRect(-w / 2 + 0.25, 0.05, w - 0.5, d / 2 - 0.3);
    ctx.globalAlpha = alpha;
    // front wall and door
    ctx.fillStyle = b.trim;
    ctx.fillRect(-w / 2, d / 2 - 0.35, w, 0.35);
    const door = (b.door_offset || 0) * w;
    ctx.fillStyle = "#222";
    ctx.fillRect(door - 0.6, d / 2 - 0.1, 1.2, 0.7);
    if (b.chimney) {
      ctx.fillStyle = "#555";
      ctx.fillRect(w / 2 - 1.6, -0.5, 0.8, 0.8);
    }
    if (b.shop_front) {
      ctx.fillStyle = b.awning || "#b3261f";
      ctx.fillRect(-w / 2 + 0.6, d / 2, w - 1.2, 1.0);
    }
    ctx.lineWidth = (selected ? 3 : 1) / view.k * devicePixelRatio;
    ctx.strokeStyle = selected ? "#fff" : "rgba(0,0,0,.6)";
    ctx.strokeRect(-w / 2, -d / 2, w, d);
  });
  ctx.globalAlpha = 1;
  if (alpha === 1 && view.k > 5) label(b.name, b.at[0], b.at[1], "#fff");
}

function drawProp(p, alpha, selected, warn) {
  const a = assets[p.id];
  const color = a ? GROUP_COLOR[a.group] || "#ccc" : "#f33";
  if (a && !isSolid(a)) {
    // canopy (or table top, ...): a faint dashed outline; the filled box below is where it stands
    const [cw, cd] = footprint(p);
    inFrame(p.x, p.z, p.turn, () => {
      ctx.globalAlpha = alpha * (selected ? 0.25 : 0.12);
      ctx.fillStyle = color;
      ctx.fillRect(-cw / 2, -cd / 2, cw, cd);
      ctx.globalAlpha = alpha * (selected ? 0.9 : 0.5);
      ctx.setLineDash([4 * devicePixelRatio / view.k, 3 * devicePixelRatio / view.k]);
      ctx.lineWidth = 1 / view.k * devicePixelRatio;
      ctx.strokeStyle = selected ? "#fff" : color;
      ctx.strokeRect(-cw / 2, -cd / 2, cw, cd);
      ctx.setLineDash([]);
    });
    ctx.globalAlpha = 1;
  }
  const b = baseOf(p);
  const w = b.w, d = b.d;
  inFrame(b.x, b.z, p.turn, () => {
    if (p.y > 0) {  // a shadow, so a stacked prop stands out from the one under it
      ctx.globalAlpha = alpha * 0.5;
      ctx.fillStyle = "#000";
      const o = 0.12 + Math.min(p.y, 3) * 0.06;
      ctx.fillRect(-w / 2 + o, -d / 2 + o, w, d);
    }
    ctx.globalAlpha = alpha * (p.y > 0 ? 0.8 : 0.55);
    ctx.fillStyle = color;
    ctx.fillRect(-w / 2, -d / 2, w, d);
    ctx.globalAlpha = alpha;
    ctx.lineWidth = (selected ? 2.5 : 1) / view.k * devicePixelRatio;
    ctx.strokeStyle = selected ? "#fff" : warn ? "#ff4040" : "rgba(0,0,0,.7)";
    if (warn && !selected) ctx.lineWidth = 2 / view.k * devicePixelRatio;
    ctx.strokeRect(-w / 2, -d / 2, w, d);
    // the front: a small triangle on the +z side
    const t = Math.min(w, d, 1) * 0.35;
    ctx.fillStyle = selected ? "#fff" : "rgba(0,0,0,.75)";
    ctx.beginPath();
    ctx.moveTo(-t, d / 2 - t * 0.9);
    ctx.lineTo(t, d / 2 - t * 0.9);
    ctx.lineTo(0, d / 2);
    ctx.fill();
  });
  ctx.globalAlpha = 1;
}

function drawConnector(c, alpha, selected) {
  const [x, z] = c.at;
  const alongX = Math.abs(Math.abs(z) - HALF) < 0.05;  // on the north or south edge
  const a = alongX ? [x - c.width / 2, z] : [x, z - c.width / 2];
  const b = alongX ? [x + c.width / 2, z] : [x, z + c.width / 2];
  ctx.globalAlpha = alpha;
  ctx.lineCap = "round";
  line([a, b], (selected ? 7 : 5) * devicePixelRatio, selected ? "#fff" : "#ff9a2e");
  ctx.lineCap = "butt";
  ctx.globalAlpha = 1;
  if (alpha === 1) {
    const [sx, sz] = toScreen(x, z);
    ctx.fillStyle = "#ff9a2e";
    ctx.beginPath();
    ctx.arc(sx, sz, 4 * devicePixelRatio, 0, 7);
    ctx.fill();
    const inward = alongX ? [0, -Math.sign(z) * 1.6] : [-Math.sign(x) * 1.6, 0];
    label(`${c.name} ${c.width} m ${c.kind}`, x + inward[0], z + inward[1], "#ffc078", 11 * devicePixelRatio);
  }
}

function drawHandles(pts, color) {
  pts.forEach(([x, z], i) => {
    const [sx, sz] = toScreen(x, z);
    const picked = selPoint && itemPoints(selPoint) === pts && selPoint.p === i;
    ctx.fillStyle = picked ? "#fff" : color;
    ctx.strokeStyle = "#000";
    ctx.lineWidth = 1.5 * devicePixelRatio;
    ctx.beginPath();
    ctx.arc(sx, sz, (picked ? 7 : 5.5) * devicePixelRatio, 0, 7);
    ctx.fill();
    ctx.stroke();
  });
}

function walkWarnings() {
  // props that crowd the walk path: within 0.5 m of it, measured from their footprint's half-size
  const out = new Set();
  const walks = allWalks();
  if (!walks.length) return out;
  sec.props.forEach((p, i) => {
    const b = baseOf(p);
    const dist = Math.min(...walks.map((w) => distToLine(b.x, b.z, w)[0]));
    if (dist < Math.min(b.w, b.d) / 2 + 0.5) out.add(i);
  });
  return out;
}

function drawNeighbour(n) {
  if (!n.section) return;
  ctx.save();
  // only the strip just across the shared edge
  const m = 18;
  const [ox, oz] = n.offset;
  const box = { north: [-HALF - m, -HALF - m, TILE + 2 * m, m], south: [-HALF - m, HALF, TILE + 2 * m, m],
                east: [HALF, -HALF - m, m, TILE + 2 * m], west: [-HALF - m, -HALF - m, m, TILE + 2 * m] }[n.edge];
  const [sx, sz] = toScreen(box[0], box[1]);
  ctx.beginPath();
  ctx.rect(sx, sz, box[2] * view.k, box[3] * view.k);
  ctx.clip();
  const s = clone(n.section);
  const move = (p) => [p[0] + ox, p[1] + oz];
  s.surfaces.forEach((f) => (f.points = f.points.map(move)));
  (s.boundaries || []).forEach((b) => (b.points = b.points.map(move)));
  (s.streams || []).forEach((st) => (st.points = st.points.map(move)));
  ctx.fillStyle = "rgba(95,127,60,.35)";
  ctx.fillRect(sx, sz, box[2] * view.k, box[3] * view.k);
  drawStreams(s, 0.45);
  drawSurfaces(s, 0.45);
  drawBoundaries(s, 0.45);
  s.buildings.forEach((b) => drawBuilding({ ...b, at: move(b.at) }, 0.4, false));
  s.props.forEach((p) => drawProp({ ...p, x: p.x + ox, z: p.z + oz }, 0.4, false, false));
  s.connectors.forEach((c) => drawConnector({ ...c, at: move(c.at) }, 0.5, false));
  if (s.walk.length > 1) line(s.walk.map(move), 2 * devicePixelRatio, "rgba(255,255,255,.4)", [8, 6]);
  ctx.restore();
  const lp = { north: [0, -HALF - 3], south: [0, HALF + 3], east: [HALF + 3, 0], west: [-HALF - 3, 0] }[n.edge];
  label(n.name, lp[0], lp[1], "#cde", 13 * devicePixelRatio);
}

function draw() {
  if (!sec) return;
  const W = canvas.width, H = canvas.height;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.fillStyle = "#2e3826";
  ctx.fillRect(0, 0, W, H);
  const [tx, tz] = toScreen(-HALF, -HALF);
  ctx.fillStyle = "#4d6a30";
  ctx.fillRect(tx, tz, TILE * view.k, TILE * view.k);
  drawGround(tx, tz);

  neighbours.forEach(drawNeighbour);

  // grid: 1 m lines when close, 6 m lines always
  for (const [step, color] of [[1, "rgba(255,255,255,.06)"], [6, "rgba(255,255,255,.14)"]]) {
    if (step === 1 && view.k < 10) continue;
    ctx.beginPath();
    for (let v = -HALF; v <= HALF + 1e-6; v += step) {
      const [ax, az] = toScreen(v, -HALF), [bx, bz] = toScreen(v, HALF);
      ctx.moveTo(ax, az); ctx.lineTo(bx, bz);
      const [cx, cz] = toScreen(-HALF, v), [dx, dz] = toScreen(HALF, v);
      ctx.moveTo(cx, cz); ctx.lineTo(dx, dz);
    }
    ctx.strokeStyle = color;
    ctx.lineWidth = 1;
    ctx.stroke();
  }

  drawStreams(sec, 1, (i) => isSel("stream", i));
  drawSurfaces(sec, 1);
  drawBoundaries(sec, 1, (i) => isSel("boundary", i));
  const warn = walkWarnings();
  sec.buildings.forEach((b, i) => drawBuilding(b, 1, isSel("building", i)));
  propOrder().forEach((i) => drawProp(sec.props[i], 1, isSel("prop", i), warn.has(i)));
  if (sec.walk.length > 1) {
    line(sec.walk, (isSel("walk") ? 3 : 2) * devicePixelRatio, isSel("walk") ? "#fff" : "rgba(255,255,255,.75)", [10, 7]);
    drawArrow(sec.walk);
  }
  sec.walks.forEach((w, i) => {
    if (w.length < 2) return;
    line(w, (isSel("branch", i) ? 3 : 1.5) * devicePixelRatio, isSel("branch", i) ? "#fff" : "rgba(190,225,255,.7)", [5, 6]);
    drawArrow(w);
  });
  sec.connectors.forEach((c, i) => drawConnector(c, 1, isSel("connector", i)));
  drawHere();

  // tile edge and compass
  ctx.strokeStyle = "rgba(255,255,255,.7)";
  ctx.lineWidth = 2 * devicePixelRatio;
  ctx.strokeRect(tx, tz, TILE * view.k, TILE * view.k);
  label("N", 0, -HALF - 1.2, "#fff", 15 * devicePixelRatio);

  // labels for props on hover / selection / when close
  sec.props.forEach((p, i) => {
    if (view.k > 26 || isSel("prop", i) || (hover && hover.t === "prop" && hover.i === i)) {
      const [, d] = footprint(p);
      label(p.y > 0 ? `${p.id} ↑${p.y.toFixed(2)}` : p.id, p.x, p.z, isSel("prop", i) ? "#fff" : "#eee", 11 * devicePixelRatio, -(d / 2 + 0.5) * view.k);
    }
  });

  // point handles of selected lines
  sel.forEach((s) => {
    if (s.t === "surface") drawHandles(sec.surfaces[s.i].points, "#ffd75e");
    if (s.t === "boundary") drawHandles(sec.boundaries[s.i].points, "#b6f08a");
    if (s.t === "stream") drawHandles(sec.streams[s.i].points, "#8fd0ff");
    if (s.t === "walk") drawHandles(sec.walk, "#9fd8ff");
    if (s.t === "branch") drawHandles(sec.walks[s.i], "#c4e6ff");
  });

  if (drag && drag.kind === "box") {
    const [ax, az] = toScreen(drag.x0, drag.z0), [bx, bz] = toScreen(mouse.x, mouse.z);
    ctx.strokeStyle = "#fff";
    ctx.setLineDash([5, 4]);
    ctx.lineWidth = 1;
    ctx.strokeRect(ax, az, bx - ax, bz - az);
    ctx.setLineDash([]);
  }
  if (brushOn) {
    const [sx, sz] = toScreen(mouse.x, mouse.z);
    ctx.beginPath();
    ctx.arc(sx, sz, opt.radius * view.k, 0, 2 * Math.PI);
    ctx.setLineDash([6, 4]);
    ctx.lineWidth = 1.5 * devicePixelRatio;
    ctx.strokeStyle = mouse.erase ? "#ff6b6b" : "#fff";
    ctx.stroke();
    ctx.setLineDash([]);
  }
  if (armed && assets[armed]) {
    const p = { id: armed, x: snapV(mouse.x), z: snapV(mouse.z), turn: 0, scale: 1 };
    p.y = restHeight(p, sec.props.map((_, i) => i));
    drawProp(p, 0.6, true, false);
  }
}

function drawHere() {
  // "you are here": where the walker stood in the game, and which way it looked (yaw as a prop's turn: 0 south)
  if (!here) return;
  const [sx, sz] = toScreen(here.x, here.z);
  const r = Math.max(7 * devicePixelRatio, 0.9 * view.k);
  // a view cone the way it looked (screen angle: x east, z south, so a turn t points at angle 90 - t)
  const look = rad(90 - here.yaw), half = rad(35), reach = r * 4;
  ctx.beginPath();
  ctx.moveTo(sx, sz);
  ctx.arc(sx, sz, reach, look - half, look + half);
  ctx.closePath();
  const fade = ctx.createRadialGradient(sx, sz, r, sx, sz, reach);
  fade.addColorStop(0, "rgba(255,90,60,.75)");
  fade.addColorStop(1, "rgba(255,90,60,.1)");
  ctx.fillStyle = fade;
  ctx.fill();
  ctx.lineWidth = 1.5 * devicePixelRatio;
  ctx.strokeStyle = "rgba(255,255,255,.8)";
  ctx.stroke();
  ctx.beginPath();
  ctx.arc(sx, sz, r, 0, 2 * Math.PI);
  ctx.fillStyle = "#ff5a3c";
  ctx.fill();
  ctx.lineWidth = 2.5 * devicePixelRatio;
  ctx.strokeStyle = "#fff";
  ctx.stroke();
  label("you are here", here.x, here.z, "#fff", 13 * devicePixelRatio, -r - 10 * devicePixelRatio);
}

function centreOnHere(zoom) {
  if (!here) return;
  view.cx = here.x; view.cz = here.z;
  if (zoom) view.k = 2 * Math.min(canvas.width, canvas.height) / (TILE + 10);
  draw();
}

async function pollHere() {
  // also tells the server the page is open, so pressing E again in the game moves the mark instead of a new tab
  try {
    const r = await fetch("/api/here");
    const d = await r.json();
    if (d.here_seq !== hereSeq) {
      hereSeq = d.here_seq;
      here = d.here;
      centreOnHere(false);
      status("the game moved “you are here”", "ok");
    }
  } catch (err) { /* the editor has stopped (the game closed) */ }
}

function drawArrow(pts) {
  // a chevron at the middle of the walk path, pointing from its start to its end
  let total = 0;
  const lens = [];
  for (let i = 0; i + 1 < pts.length; i++) {
    const l = Math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]);
    lens.push(l); total += l;
  }
  let half = total / 2, i = 0;
  while (i < lens.length - 1 && half > lens[i]) { half -= lens[i]; i++; }
  const [ax, az] = pts[i], [bx, bz] = pts[i + 1];
  const t = lens[i] ? half / lens[i] : 0;
  const x = ax + (bx - ax) * t, z = az + (bz - az) * t;
  const turn = (Math.atan2(bx - ax, bz - az) * 180) / Math.PI;
  inFrame(x, z, turn, () => {
    ctx.strokeStyle = "#fff";
    ctx.lineWidth = 2.5 / view.k * devicePixelRatio;
    ctx.beginPath();
    ctx.moveTo(-0.7, -0.3); ctx.lineTo(0, 0.5); ctx.lineTo(0.7, -0.3);
    ctx.stroke();
  });
}

function isSel(t, i) {
  return sel.some((s) => s.t === t && (t === "walk" || s.i === i));
}

// ------------------------------------------------------------------------------------------ hit testing

function itemPoints(sp) {
  return linePoints(sp.owner, sp.i);
}

function hitPoint(x, z) {
  const r = 8 * devicePixelRatio / view.k;
  for (const s of sel) {
    if (!isLine(s.t)) continue;
    const pts = linePoints(s.t, s.i);
    for (let p = 0; p < pts.length; p++) {
      if (Math.hypot(pts[p][0] - x, pts[p][1] - z) <= r) return { owner: s.t, i: s.i, p };
    }
  }
  return null;
}

function hitItem(x, z) {
  const r = 6 * devicePixelRatio / view.k;
  for (let i = sec.connectors.length - 1; i >= 0; i--) {
    const c = sec.connectors[i];
    if (Math.hypot(c.at[0] - x, c.at[1] - z) <= Math.max(r, 0.8)) return { t: "connector", i };
  }
  const order = propOrder();
  for (let k = order.length - 1; k >= 0; k--) {
    const i = order[k], p = sec.props[i], b = baseOf(p);
    if (insideRotRect(x, z, b.x, b.z, Math.max(b.w, 2 * r), Math.max(b.d, 2 * r), p.turn)) return { t: "prop", i };
  }
  for (let k = order.length - 1; k >= 0; k--) {
    const i = order[k], p = sec.props[i];
    const [w, d] = footprint(p);
    if (insideRotRect(x, z, p.x, p.z, w, d, p.turn)) return { t: "prop", i };
  }
  for (let i = sec.buildings.length - 1; i >= 0; i--) {
    const b = sec.buildings[i];
    if (insideRotRect(x, z, b.at[0], b.at[1], b.size[0], b.size[2], b.turn)) return { t: "building", i };
  }
  if (sec.walk.length > 1 && distToLine(x, z, sec.walk)[0] <= Math.max(r, 0.4)) return { t: "walk" };
  for (let i = sec.walks.length - 1; i >= 0; i--) {
    if (sec.walks[i].length > 1 && distToLine(x, z, sec.walks[i])[0] <= Math.max(r, 0.4)) return { t: "branch", i };
  }
  for (let i = sec.boundaries.length - 1; i >= 0; i--) {
    const b = sec.boundaries[i];
    if (distToLine(x, z, b.points)[0] <= Math.max(r, (BOUNDARY_STYLE[b.kind] || [0, 0.5])[1] / 2)) return { t: "boundary", i };
  }
  for (let i = sec.streams.length - 1; i >= 0; i--) {
    if (distToLine(x, z, sec.streams[i].points)[0] <= Math.max(r, sec.streams[i].width / 2)) return { t: "stream", i };
  }
  for (let i = sec.surfaces.length - 1; i >= 0; i--) {
    const f = sec.surfaces[i];
    if (distToLine(x, z, f.points)[0] <= f.width / 2) return { t: "surface", i };
  }
  return null;
}

// ----------------------------------------------------------------------------------------- moving things

function snapV(v) {
  return fix(round(v, posStep()));
}
function snapEdge(x, z) {
  // line ends and connectors near the tile edge land exactly on it
  const e = 0.6;
  if (Math.abs(x - HALF) < e) x = HALF;
  if (Math.abs(x + HALF) < e) x = -HALF;
  if (Math.abs(z - HALF) < e) z = HALF;
  if (Math.abs(z + HALF) < e) z = -HALF;
  return [x, z];
}

function moveItem(s, orig, dx, dz) {
  if (s.t === "prop") {
    const p = sec.props[s.i];
    p.x = snapV(orig.x + dx); p.z = snapV(orig.z + dz);
  } else if (s.t === "building") {
    sec.buildings[s.i].at = [snapV(orig.at[0] + dx), snapV(orig.at[1] + dz)];
  } else if (s.t === "connector") {
    let [x, z] = [snapV(orig.at[0] + dx), snapV(orig.at[1] + dz)];
    // keep connectors on the nearest edge
    if (Math.abs(Math.abs(x) - HALF) < Math.abs(Math.abs(z) - HALF)) x = Math.sign(x || 1) * HALF;
    else z = Math.sign(z || 1) * HALF;
    sec.connectors[s.i].at = [Math.max(-HALF, Math.min(HALF, x)), Math.max(-HALF, Math.min(HALF, z))];
  } else if (isLine(s.t)) {
    const pts = orig.points || orig;
    const target = linePoints(s.t, s.i);
    pts.forEach((p, k) => (target[k] = [snapV(p[0] + dx), snapV(p[1] + dz)]));
  }
}

// the selected props plus whatever rests on them, with where they started
function carry() {
  const moving = sel.filter((s) => s.t === "prop").map((s) => s.i);
  const ride = riders(moving);
  const all = [...moving, ...ride];
  return { ride, rideOrig: ride.map((i) => clone(sec.props[i])), moving: all,
           origY: Object.fromEntries(all.map((i) => [i, sec.props[i].y || 0])) };
}
function moveRiders(c, dx, dz) {
  c.ride.forEach((i, k) => moveItem({ t: "prop", i }, c.rideOrig[k], dx, dz));
  if (c.moving.length) settle(c.moving, c.origY);
}

function turnSelection(deg) {
  if (!sel.length) return;
  checkpoint();
  for (const s of sel) {
    const o = itemOf(s);
    if (s.t === "prop" || s.t === "building") o.turn = normTurn(o.turn + deg);
  }
  changed();
}
function normTurn(t) {
  t = ((t + 180) % 360 + 360) % 360 - 180;
  return fix(Math.round(t * 10) / 10);
}

function nudge(dx, dz) {
  if (selPoint) {
    checkpoint();
    const pts = itemPoints(selPoint);
    pts[selPoint.p] = [snapV(pts[selPoint.p][0] + dx), snapV(pts[selPoint.p][1] + dz)];
    return changed();
  }
  if (!sel.length) return;
  checkpoint();
  const c = carry();
  sel.forEach((s) => moveItem(s, clone(itemOf(s)), dx, dz));
  moveRiders(c, dx, dz);
  changed();
}

function deleteSelection() {
  if (selPoint) {
    const pts = itemPoints(selPoint);
    if (pts.length > 2) {
      checkpoint();
      pts.splice(selPoint.p, 1);
      selPoint = null;
      changed();
    } else status("a line needs at least two points", "error");
    return;
  }
  if (!sel.length) return;
  checkpoint();
  for (const t of ["prop", "building", "connector", "surface", "boundary", "stream"]) {
    const idx = sel.filter((s) => s.t === t).map((s) => s.i).sort((a, b) => b - a);
    idx.forEach((i) => listOf(t).splice(i, 1));
  }
  if (isSel("walk")) sec.walk = [];
  sel.filter((s) => s.t === "branch").map((s) => s.i).sort((a, b) => b - a).forEach((i) => sec.walks.splice(i, 1));
  sel = [];
  changed();
}

function uniqueName(base, list, sep) {
  const names = new Set(list.map((o) => o.name));
  for (let n = 1; ; n++) {
    const name = n === 1 && !sep ? base : `${base}${sep || ""}${n}`;
    if (!names.has(name)) return name;
  }
}

function duplicateSelection() {
  const items = sel.filter((s) => ["prop", "building", "connector", "surface", "boundary", "stream"].includes(s.t));
  if (!items.length) return;
  checkpoint();
  const fresh = [];
  for (const s of items) {
    const o = clone(itemOf(s));
    const list = listOf(s.t);
    if (s.t === "prop") { o.x = snapV(o.x + 1); o.z = snapV(o.z + 1); o.turn = variedTurn(o.turn); }
    if (s.t === "building") { o.at = [o.at[0] + 2, o.at[1] + 2]; o.name = uniqueName(o.name.replace(/\d+$/, ""), list, ""); }
    if (s.t === "surface" || s.t === "boundary" || s.t === "stream") { o.points = o.points.map(([x, z]) => [x + 2, z + 2]); o.name = uniqueName(o.name.replace(/_\d+$/, ""), list, "_"); }
    if (s.t === "connector") { o.name = uniqueName(o.name.replace(/\d+$/, ""), list, ""); }
    list.push(o);
    fresh.push({ t: s.t, i: list.length - 1 });
  }
  const newProps = fresh.filter((f) => f.t === "prop").map((f) => f.i);
  settle(newProps, Object.fromEntries(newProps.map((i) => [i, sec.props[i].y])));
  sel = fresh;
  changed();
}

// ------------------------------------------------------------------------------- scatter brush, variation
// Settings shared by the brush, single placement, duplicate and "Vary": kept in the browser between visits.

const opt = Object.assign(
  { radius: 3, gap: 0.3, density: 4, turnVar: 20, sizeVar: 10, avoidRoads: true, avoidBuildings: true, avoidWalk: true },
  JSON.parse(localStorage.getItem("ag-editor-opt") || "{}"));
let brushOn = false;
let brushSet = [];   // the asset ids the brush scatters, picked in the palette while the brush is on

const rnd = (a, b) => a + Math.random() * (b - a);
function variedTurn(base) {
  return normTurn((base || 0) + (opt.turnVar >= 180 ? rnd(-180, 180) : rnd(-opt.turnVar, opt.turnVar)));
}
function variedScale() {
  return Math.round((1 + rnd(-opt.sizeVar, opt.sizeVar) / 100) * 100) / 100;
}
// a prop as circles: its base (trunk, legs) and, for spacing it from other props, halfway between its base
// and its whole box, so canopies may overlap a little but trunks don't crowd
function baseRadius(id, scale) {
  const a = assets[id];
  return a ? ((a.bw + a.bd) / 4) * scale : 0.5;
}
function radiusOf(id, scale) {
  const a = assets[id];
  return a ? (((a.w + a.d) / 4) * scale + baseRadius(id, scale)) / 2 : 0.5;
}
// would a prop at (x, z) crowd something the brush should keep clear of? r: its spacing radius, rb: its base
function blocked(x, z, r, rb) {
  if (Math.abs(x) > HALF - rb || Math.abs(z) > HALF - rb) return true;
  for (const p of sec.props) {
    if (Math.hypot(p.x - x, p.z - z) < r + radiusOf(p.id, p.scale || 1) + opt.gap) return true;
  }
  r = rb;
  if (opt.avoidBuildings) {
    for (const b of sec.buildings) {
      if (insideRotRect(x, z, b.at[0], b.at[1], b.size[0] + 2 * r + 0.4, b.size[2] + 2 * r + 0.4, b.turn)) return true;
    }
  }
  if (opt.avoidRoads) {
    for (const f of sec.surfaces) if (f.kind !== "grass" && distToLine(x, z, f.points)[0] < f.width / 2 + r) return true;
    for (const b of sec.boundaries) if (distToLine(x, z, b.points)[0] < (BOUNDARY_STYLE[b.kind] || [0, 0.5])[1] / 2 + r) return true;
    for (const st of sec.streams) if (distToLine(x, z, st.points)[0] < st.width / 2 + 1 + r) return true;
  }
  if (opt.avoidWalk && allWalks().some((w) => distToLine(x, z, w)[0] < r + 0.5)) return true;
  return false;
}
// one dab of the brush: `density` tries at random spots in the circle; the crowded ones are skipped
function stamp(cx, cz) {
  let added = 0;
  for (let n = 0; n < opt.density; n++) {
    const id = brushSet[Math.floor(Math.random() * brushSet.length)];
    const scale = variedScale();
    const r = radiusOf(id, scale), rb = baseRadius(id, scale);
    const ang = rnd(0, 2 * Math.PI), dist = opt.radius * Math.sqrt(Math.random());
    const x = fix(cx + Math.cos(ang) * dist), z = fix(cz + Math.sin(ang) * dist);
    if (blocked(x, z, r, rb)) continue;
    sec.props.push({ id, x, z, turn: variedTurn(0), scale, y: 0 });
    added++;
  }
  return added;
}
// remove the props in the circle: only the brush's assets when some are picked, otherwise any
function erase(cx, cz) {
  const only = new Set(brushSet);
  const before = sec.props.length;
  sec.props = sec.props.filter((p) => !(Math.hypot(p.x - cx, p.z - cz) <= opt.radius && (!only.size || only.has(p.id))));
  return before - sec.props.length;
}
function brushStep(x, z, force) {
  if (!force && Math.hypot(x - drag.lx, z - drag.lz) < opt.radius * 0.35) return;
  drag.lx = x; drag.lz = z;
  drag.n += drag.erase ? erase(x, z) : stamp(x, z);
  changed(true);
}
function setBrush(on) {
  brushOn = on;
  if (on) { armed = null; sel = []; selPoint = null; }
  $("brush").classList.toggle("on", on);
  canvas.style.cursor = on ? "crosshair" : "default";
  buildPalette();
  brushHint();
  changed();
}
function brushHint() {
  $("brush-hint").textContent = !brushOn
    ? "Turn and size variation also apply to props you place, duplicate or vary (V)."
    : brushSet.length
      ? `Scattering ${brushSet.join(", ")}. Drag (or hold) to scatter, Ctrl+drag to erase these. Click palette assets to add or remove them.`
      : "Click assets in the palette to load the brush (several mix). Ctrl+drag erases any prop.";
}
// new turn and size for the selected props (turn varies around its current value); piles on them follow
function varySelection() {
  if (!sel.some((s) => s.t === "prop")) { status("select some props to vary", "error"); return; }
  checkpoint();
  const c = carry();
  sel.filter((s) => s.t === "prop").forEach((s) => {
    const p = sec.props[s.i];
    p.turn = variedTurn(p.turn);
    p.scale = variedScale();
  });
  settle(c.moving, c.origY);
  changed();
}
function bindOptions() {
  for (const key of Object.keys(opt)) {
    const el = $("o-" + key);
    if (!el) continue;
    const out = el.parentElement.querySelector("output");
    const show = () => { if (out) out.textContent = el.value; };
    if (el.type === "checkbox") el.checked = opt[key];
    else { el.value = opt[key]; show(); }
    el.oninput = () => {
      opt[key] = el.type === "checkbox" ? el.checked : Number(el.value);
      show();
      localStorage.setItem("ag-editor-opt", JSON.stringify(opt));
      draw();
    };
  }
}

function placeAsset(id, x, z) {
  checkpoint();
  const p = { id, x: snapV(x), z: snapV(z), turn: variedTurn(0), scale: variedScale(), y: 0 };
  p.y = restHeight(p, sec.props.map((_, i) => i));
  sec.props.push(p);
  sel = [{ t: "prop", i: sec.props.length - 1 }];
  changed();
}

function add(kind) {
  checkpoint();
  const [cx, cz] = [snapV(view.cx), snapV(view.cz)];
  if (kind === "building") {
    sec.buildings.push({ name: uniqueName("House", sec.buildings, ""), at: [cx, cz], turn: 0, size: [8, 6, 8],
      style: "plaster", roofing: "auto", wall: "#d1c4a8", roof: "#733326", trim: "#40614d", roof_height: null, door_offset: null,
      chimney: false, shop_front: false, awning: null });
    sel = [{ t: "building", i: sec.buildings.length - 1 }];
  } else if (kind === "road" || kind === "path") {
    const road = kind === "road";
    sec.surfaces.push({ name: uniqueName(kind, sec.surfaces, "_"), kind: "dirt", width: road ? 6 : 2, ruts: road,
      points: [[cx - 6, cz], [cx + 6, cz]] });
    sel = [{ t: "surface", i: sec.surfaces.length - 1 }];
  } else if (kind === "boundary") {
    sec.boundaries.push({ name: uniqueName("hedge", sec.boundaries, "_"), kind: "hedge",
      points: [[cx - 8, cz], [cx + 8, cz]], gates: [] });
    sel = [{ t: "boundary", i: sec.boundaries.length - 1 }];
  } else if (kind === "stream") {
    sec.streams.push({ name: uniqueName("stream", sec.streams, "_"), width: 1.4, points: [[cx - 8, cz], [cx + 8, cz]] });
    sel = [{ t: "stream", i: sec.streams.length - 1 }];
  } else if (kind === "connector") {
    sec.connectors.push({ name: uniqueName("Edge", sec.connectors, ""), at: [0, -HALF], width: 6, kind: "road" });
    sel = [{ t: "connector", i: sec.connectors.length - 1 }];
  }
  changed();
}

// ------------------------------------------------------------------------------------------------ mouse

function eventWorld(e) {
  const r = canvas.getBoundingClientRect();
  return toWorld((e.clientX - r.left) * devicePixelRatio, (e.clientY - r.top) * devicePixelRatio);
}

canvas.addEventListener("contextmenu", (e) => e.preventDefault());

canvas.addEventListener("mousedown", (e) => {
  const [x, z] = eventWorld(e);
  if (e.button === 1 || e.button === 2) {
    drag = { kind: "pan", sx: e.clientX, sz: e.clientY, cx: view.cx, cz: view.cz };
    return;
  }
  if (e.button !== 0) return;
  if (brushOn) {
    const eraseMode = e.ctrlKey || e.metaKey || e.altKey;
    if (!eraseMode && !brushSet.length) { status("click assets in the palette to load the brush", "error"); return; }
    checkpoint();
    sel = []; selPoint = null;
    drag = { kind: "brush", erase: eraseMode, n: 0, lx: x, lz: z };
    brushStep(x, z, true);
    drag.timer = setInterval(() => drag && drag.kind === "brush" && brushStep(mouse.x, mouse.z, true), 150);
    return;
  }
  if (armed) {
    placeAsset(armed, x, z);
    if (!e.shiftKey) disarm();
    return;
  }
  const hp = hitPoint(x, z);
  if (hp) {
    selPoint = hp;
    checkpoint();
    drag = { kind: "point", moved: false };
    inspector();
    draw();
    return;
  }
  selPoint = null;
  const hit = hitItem(x, z);
  if (hit) {
    if (e.shiftKey) {
      if (isSel(hit.t, hit.i)) sel = sel.filter((s) => !(s.t === hit.t && (s.t === "walk" || s.i === hit.i)));
      else sel.push(hit);
    } else if (!isSel(hit.t, hit.i)) {
      sel = [hit];
    }
    checkpoint();
    drag = { kind: "move", x0: x, z0: z, moved: false, orig: sel.map((s) => clone(itemOf(s))), ...carry() };
  } else {
    if (!e.shiftKey) sel = [];
    drag = { kind: "box", x0: x, z0: z, add: e.shiftKey };
  }
  inspector();
  draw();
});

window.addEventListener("mousemove", (e) => {
  const r = canvas.getBoundingClientRect();
  const inside = e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
  [mouse.x, mouse.z] = eventWorld(e);
  mouse.erase = e.ctrlKey || e.metaKey || e.altKey;
  if (inside || drag) {
    const g = groundAt(mouse.x, mouse.z);
    $("cursor").textContent = `x ${mouse.x.toFixed(1)}  z ${mouse.z.toFixed(1)}` + (g === null ? "" : `  ground ${g.toFixed(1)} m`);
  }
  if (!drag) {
    if (!inside) return;
    if (brushOn) { canvas.style.cursor = "crosshair"; draw(); return; }
    const h = hitPoint(mouse.x, mouse.z) ? null : hitItem(mouse.x, mouse.z);
    const changedHover = JSON.stringify(h) !== JSON.stringify(hover);
    hover = h;
    canvas.style.cursor = armed ? "copy" : hitPoint(mouse.x, mouse.z) ? "pointer" : h ? "move" : "default";
    if (changedHover || armed) draw();
    return;
  }
  if (drag.kind === "pan") {
    view.cx = drag.cx - ((e.clientX - drag.sx) * devicePixelRatio) / view.k;
    view.cz = drag.cz - ((e.clientY - drag.sz) * devicePixelRatio) / view.k;
  } else if (drag.kind === "point") {
    drag.moved = true;
    let [x, z] = [snapV(mouse.x), snapV(mouse.z)];
    const pts = itemPoints(selPoint);
    if (selPoint.p === 0 || selPoint.p === pts.length - 1) [x, z] = snapEdge(x, z);
    pts[selPoint.p] = [fix(x), fix(z)];
    changed(true);
    return;
  } else if (drag.kind === "brush") {
    brushStep(mouse.x, mouse.z);
    return;
  } else if (drag.kind === "move") {
    const dx = mouse.x - drag.x0, dz = mouse.z - drag.z0;
    if (!drag.moved && Math.hypot(dx, dz) * view.k < 3) return;
    drag.moved = true;
    sel.forEach((s, k) => moveItem(s, drag.orig[k], dx, dz));
    moveRiders(drag, dx, dz);
    changed(true);
    return;
  }
  draw();
});

window.addEventListener("mouseup", () => {
  if (!drag) return;
  if (drag.kind === "brush") {
    clearInterval(drag.timer);
    if (!drag.n) undoStack.pop();
    else status(`${drag.erase ? "erased" : "scattered"} ${drag.n} prop(s)`, "ok");
    drag = null;
    changed();
    return;
  }
  if (drag.kind === "box") {
    const x0 = Math.min(drag.x0, mouse.x), x1 = Math.max(drag.x0, mouse.x);
    const z0 = Math.min(drag.z0, mouse.z), z1 = Math.max(drag.z0, mouse.z);
    if ((x1 - x0) * view.k > 4 || (z1 - z0) * view.k > 4) {
      const inBox = (x, z) => x >= x0 && x <= x1 && z >= z0 && z <= z1;
      sec.props.forEach((p, i) => inBox(p.x, p.z) && !isSel("prop", i) && sel.push({ t: "prop", i }));
      sec.buildings.forEach((b, i) => inBox(...b.at) && !isSel("building", i) && sel.push({ t: "building", i }));
    }
  }
  if ((drag.kind === "move" || drag.kind === "point") && !drag.moved) undoStack.pop();  // a click, not a change
  drag = null;
  inspector();
  changed();
});

canvas.addEventListener("dblclick", (e) => {
  const [x, z] = eventWorld(e);
  const hp = hitPoint(x, z);
  if (hp) {
    selPoint = hp;
    deleteSelection();
    return;
  }
  // insert a point into a selected line, on the segment nearest the click
  for (const s of sel) {
    if (!isLine(s.t)) continue;
    const pts = linePoints(s.t, s.i);
    const [d, seg] = distToLine(x, z, pts);
    const reach = s.t === "walk" ? 1 : s.t === "boundary" ? 1.2 : listOf(s.t)[s.i].width / 2 + 0.5;
    if (seg >= 0 && d <= reach) {
      checkpoint();
      pts.splice(seg + 1, 0, [snapV(x), snapV(z)]);
      selPoint = { owner: s.t, i: s.i, p: seg + 1 };
      changed();
      return;
    }
  }
});

canvas.addEventListener("wheel", (e) => {
  e.preventDefault();
  if (e.altKey && sel.length) {
    turnSelection(e.deltaY > 0 ? 5 : -5);
    return;
  }
  const [x, z] = eventWorld(e);
  const f = Math.exp(-e.deltaY * 0.0015);
  view.k = Math.max(2, Math.min(200, view.k * f));
  // keep the point under the cursor fixed
  const [x2, z2] = eventWorld(e);
  view.cx += x - x2;
  view.cz += z - z2;
  draw();
}, { passive: false });

// palette drag-and-drop
canvas.addEventListener("dragover", (e) => e.preventDefault());
canvas.addEventListener("drop", (e) => {
  e.preventDefault();
  const id = e.dataTransfer.getData("text/plain");
  if (!assets[id]) return;
  const [x, z] = eventWorld(e);
  placeAsset(id, x, z);
});

// --------------------------------------------------------------------------------------------- keyboard

window.addEventListener("keydown", (e) => {
  if (e.target.matches("input, select, textarea")) {
    if (e.key === "Enter" || e.key === "Escape") e.target.blur();
    return;
  }
  const ctrl = e.ctrlKey || e.metaKey;
  const k = e.key.toLowerCase();
  if (ctrl && k === "s") { e.preventDefault(); save(); return; }
  if (ctrl && k === "z") { e.preventDefault(); e.shiftKey ? redo() : undo(); return; }
  if (ctrl && k === "y") { e.preventDefault(); redo(); return; }
  if (ctrl && k === "d") { e.preventDefault(); duplicateSelection(); return; }
  if (ctrl && k === "a") { e.preventDefault(); sel = sec.props.map((_, i) => ({ t: "prop", i })); changed(); return; }
  if (ctrl) return;
  const step = e.shiftKey ? 1 : 0.1;
  switch (e.key) {
    case "Delete": case "Backspace": deleteSelection(); break;
    case "Escape": disarm(); if (brushOn) setBrush(false); sel = []; selPoint = null; changed(); break;
    case "[": opt.radius = Math.max(0.5, opt.radius - 0.5); bindOptions(); draw(); break;
    case "]": opt.radius = Math.min(12, opt.radius + 0.5); bindOptions(); draw(); break;
    case "ArrowLeft": nudge(-step, 0); break;
    case "ArrowRight": nudge(step, 0); break;
    case "ArrowUp": nudge(0, -step); break;
    case "ArrowDown": nudge(0, step); break;
    default:
      if (k === "r") turnSelection(e.shiftKey ? -15 : 15);
      else if (k === "f") frameTile();
      else if (k === "h" && here) centreOnHere(true);
      else if (k === "b") setBrush(!brushOn);
      else if (k === "v") varySelection();
      else if (k === "g") { snap = !snap; $("snap").checked = snap; }
      else return;
  }
  e.preventDefault();
});

// ---------------------------------------------------------------------------------------------- palette

function buildPalette() {
  const holder = $("assets");
  const q = $("filter").value.trim().toLowerCase();
  holder.innerHTML = "";
  const groups = {};
  Object.values(assets).forEach((a) => (groups[a.group || "other"] ||= []).push(a));
  for (const [g, list] of Object.entries(groups).sort()) {
    const shown = list.filter((a) => !q || a.id.includes(q));
    if (!shown.length) continue;
    const div = document.createElement("div");
    div.className = "group" + (q ? "" : " closed");
    const head = document.createElement("div");
    head.className = "gname";
    head.innerHTML = `<span style="color:${GROUP_COLOR[g] || "#ccc"}">■</span> ${g} <small>(${shown.length})</small>`;
    head.onclick = () => div.classList.toggle("closed");
    const items = document.createElement("div");
    items.className = "items";
    for (const a of shown) {
      const el = document.createElement("div");
      el.className = "asset" + ((brushOn ? brushSet.includes(a.id) : armed === a.id) ? " armed" : "");
      el.draggable = true;
      el.innerHTML = `<span>${a.id}</span><small>${a.w.toFixed(1)}×${a.d.toFixed(1)}</small>`;
      el.title = `${a.id}: ${a.w.toFixed(2)} m wide, ${a.d.toFixed(2)} m deep, ${a.h.toFixed(2)} m tall`;
      el.ondragstart = (e) => e.dataTransfer.setData("text/plain", a.id);
      el.onclick = () => {
        if (brushOn) {
          brushSet = brushSet.includes(a.id) ? brushSet.filter((i) => i !== a.id) : [...brushSet, a.id];
          brushHint();
        } else armed = armed === a.id ? null : a.id;
        buildPalette();
        draw();
      };
      items.appendChild(el);
    }
    div.append(head, items);
    holder.appendChild(div);
  }
}
function disarm() {
  if (armed) { armed = null; buildPalette(); }
}
$("filter").addEventListener("input", buildPalette);

// -------------------------------------------------------------------------------------------- inspector

function field(labelText, input) {
  const l = document.createElement("label");
  l.append(labelText, input);
  return l;
}
function numberInput(value, onChange, step) {
  const i = document.createElement("input");
  i.type = "number";
  i.step = step || "0.1";
  i.value = value ?? "";
  i.onchange = () => { checkpoint(); onChange(i.value === "" ? null : Number(i.value)); changed(); };
  return i;
}
function textInput(value, onChange) {
  const i = document.createElement("input");
  i.type = "text";
  i.value = value ?? "";
  i.onchange = () => { checkpoint(); onChange(i.value); changed(); };
  return i;
}
function selectInput(value, options, onChange) {
  const s = document.createElement("select");
  options.forEach((o) => s.add(new Option(o, o, false, o === value)));
  s.onchange = () => { checkpoint(); onChange(s.value); changed(); };
  return s;
}
function colorInput(value, onChange) {
  const i = document.createElement("input");
  i.type = "color";
  i.value = value || "#b3261f";
  i.onchange = () => { checkpoint(); onChange(i.value); changed(); };
  return i;
}
function checkInput(value, onChange) {
  const i = document.createElement("input");
  i.type = "checkbox";
  i.checked = !!value;
  i.onchange = () => { checkpoint(); onChange(i.checked); changed(); };
  return i;
}
function button(text, fn) {
  const b = document.createElement("button");
  b.textContent = text;
  b.onclick = fn;
  return b;
}

function inspector() {
  const box = $("inspector");
  box.innerHTML = "";
  const title = $("inspect-title");
  if (!sec || !sel.length) {
    title.textContent = "Selection";
    box.innerHTML = '<p class="hint">Click something on the map.</p>';
    return;
  }
  const buttons = document.createElement("div");
  buttons.className = "buttons";
  if (sel.length > 1) {
    title.textContent = `${sel.length} selected`;
    buttons.append(button("Turn 15°", () => turnSelection(15)), button("Vary", varySelection),
      button("Duplicate", duplicateSelection),
      button("Delete", deleteSelection));
    box.append(buttons);
    return;
  }
  const s = sel[0];
  const o = itemOf(s);
  if (s.t === "prop") {
    title.textContent = "Prop";
    const a = assets[o.id];
    // variants of the same family first (crate_01, crate_02 ...), then everything
    const family = o.id.replace(/_\d+$/, "");
    const ids = Object.keys(assets).sort((x, y) => (y.startsWith(family) - x.startsWith(family)) || x.localeCompare(y));
    if (!assets[o.id]) ids.unshift(o.id);
    box.append(
      field("asset", selectInput(o.id, ids, (v) => (o.id = v))),
      field("x", numberInput(o.x, (v) => (o.x = v ?? 0))),
      field("z", numberInput(o.z, (v) => (o.z = v ?? 0))),
      field("turn", numberInput(o.turn, (v) => (o.turn = normTurn(v ?? 0)), "5")),
      field("scale", numberInput(o.scale, (v) => (o.scale = v && v > 0 ? v : 1), "0.05")),
      field("height", numberInput(o.y || 0, (v) => (o.y = Math.max(0, v ?? 0)), "0.05")),
    );
    if (o.y > 0) buttons.append(button("Put on the ground", () => { checkpoint(); o.y = 0; changed(); }));
    if (a) {
      const p = document.createElement("p");
      p.className = "hint";
      p.textContent = `${a.group} · ${a.w.toFixed(2)} × ${a.d.toFixed(2)} m, ${a.h.toFixed(2)} m tall`;
      box.append(p);
    }
  } else if (s.t === "building") {
    title.textContent = "Building";
    box.append(
      field("name", textInput(o.name, (v) => (o.name = v))),
      field("x", numberInput(o.at[0], (v) => (o.at[0] = v ?? 0))),
      field("z", numberInput(o.at[1], (v) => (o.at[1] = v ?? 0))),
      field("turn", numberInput(o.turn, (v) => (o.turn = normTurn(v ?? 0)), "15")),
      field("width", numberInput(o.size[0], (v) => (o.size[0] = v || 1), "0.5")),
      field("wall height", numberInput(o.size[1], (v) => (o.size[1] = v || 1), "0.5")),
      field("depth", numberInput(o.size[2], (v) => (o.size[2] = v || 1), "0.5")),
      field("style", selectInput(o.style, ["plaster", "timber", "stone", "brick", "flint"], (v) => (o.style = v))),
      field("roofing", selectInput(o.roofing ?? "auto", ["auto", "slate", "tile", "stone_slate", "thatch"], (v) => (o.roofing = v))),
      field("wall", colorInput(o.wall, (v) => (o.wall = v))),
      field("roof", colorInput(o.roof, (v) => (o.roof = v))),
      field("trim", colorInput(o.trim, (v) => (o.trim = v))),
      field("roof height", numberInput(o.roof_height, (v) => (o.roof_height = v), "0.25")),
      field("door offset", numberInput(o.door_offset, (v) => (o.door_offset = v == null ? null : Math.max(-0.5, Math.min(0.5, v))), "0.05")),
      field("chimney", checkInput(o.chimney, (v) => (o.chimney = v))),
      field("shop front", checkInput(o.shop_front, (v) => (o.shop_front = v))),
      field("awning", colorInput(o.awning, (v) => (o.awning = v))),
    );
  } else if (s.t === "surface") {
    title.textContent = "Road / path";
    box.append(
      field("name", textInput(o.name, (v) => (o.name = v))),
      field("kind", selectInput(o.kind, ["dirt", "cobbles", "grass"], (v) => (o.kind = v))),
      field("width", numberInput(o.width, (v) => (o.width = v || 1), "0.5")),
      field("ruts", checkInput(o.ruts, (v) => (o.ruts = v))),
    );
    const p = document.createElement("p");
    p.className = "hint";
    p.textContent = `${o.points.length} points. Drag them; double-click the road to add one, a point to remove it.`;
    box.append(p);
    buttons.append(button("Walk along it", () => { checkpoint(); sec.walk = clone(o.points); changed(); }),
      button("Walk it too", () => { checkpoint(); sec.walks.push(clone(o.points)); changed(); }),
      button("Reverse", () => { checkpoint(); o.points.reverse(); changed(); }));
    const later = s.i < sec.surfaces.length - 1;
    if (later) buttons.append(button("Bring to top", () => {
      checkpoint(); sec.surfaces.push(sec.surfaces.splice(s.i, 1)[0]); sel = [{ t: "surface", i: sec.surfaces.length - 1 }]; changed();
    }));
  } else if (s.t === "boundary") {
    title.textContent = "Hedge / wall / fence";
    const len = lineLength(o.points);
    box.append(
      field("name", textInput(o.name, (v) => (o.name = v))),
      field("kind", selectInput(o.kind, ["hedge", "wall", "fence"], (v) => (o.kind = v))),
      field("gates m", textInput((o.gates || []).join(", "), (v) => {
        o.gates = v.split(/[ ,]+/).filter(Boolean).map(Number).filter((g) => isFinite(g)).map((g) => fix(g));
      })),
    );
    const p = document.createElement("p");
    p.className = "hint";
    p.textContent = `${o.points.length} points, ${len.toFixed(1)} m. Gates: metres along the line from its first point to ` +
      `each gate's middle (a gate is ${GATE_M} m wide). Drag the points; double-click the line to add one, a point to remove it.`;
    box.append(p);
    buttons.append(button("Gate in the middle", () => { checkpoint(); o.gates = [...(o.gates || []), fix(len / 2)].sort((a, b) => a - b); changed(); }),
      button("Reverse", () => { checkpoint(); o.points.reverse(); o.gates = (o.gates || []).map((g) => fix(len - g)).sort((a, b) => a - b); changed(); }));
  } else if (s.t === "stream") {
    title.textContent = "Stream";
    box.append(
      field("name", textInput(o.name, (v) => (o.name = v))),
      field("width", numberInput(o.width, (v) => (o.width = v || 1), "0.5")),
    );
    const p = document.createElement("p");
    p.className = "hint";
    p.textContent = `${o.points.length} points, ${lineLength(o.points).toFixed(1)} m. It flows from the first point to the ` +
      `last (the arrow), always downhill: \`ag world\` cuts its bed into the ground. To run on into the next section, end ` +
      `it on the tile edge and start a stream there in that section. Drag the points; double-click the line to add one, a point to remove it.`;
    box.append(p);
    buttons.append(button("Reverse", () => { checkpoint(); o.points.reverse(); changed(); }));
  } else if (s.t === "connector") {
    title.textContent = "Connector";
    box.append(
      field("name", textInput(o.name, (v) => (o.name = v))),
      field("x", numberInput(o.at[0], (v) => (o.at[0] = v ?? 0))),
      field("z", numberInput(o.at[1], (v) => (o.at[1] = v ?? 0))),
      field("width", numberInput(o.width, (v) => (o.width = v || 1), "0.5")),
      field("kind", textInput(o.kind, (v) => (o.kind = v))),
    );
  } else if (s.t === "walk") {
    title.textContent = "Walk path";
    const p = document.createElement("p");
    p.className = "hint";
    p.textContent = `${sec.walk.length} points. The walker strolls it from start to end; start and end it on connectors so it carries on into the next section. Keep props off it (red outlines).`;
    box.append(p);
    buttons.append(button("Reverse", () => { checkpoint(); sec.walk.reverse(); changed(); }));
  } else if (s.t === "branch") {
    title.textContent = "Branch walk";
    const p = document.createElement("p");
    p.className = "hint";
    p.textContent = `${o.length} points. Another way the walker may go: start and end it on a connector or on another ` +
      `walk path (where they meet or cross, it chooses the way it has walked least lately). Keep props off it.`;
    box.append(p);
    buttons.append(button("Reverse", () => { checkpoint(); o.reverse(); changed(); }));
  }
  if (s.t !== "walk" && s.t !== "branch") buttons.append(button("Duplicate", duplicateSelection));
  buttons.append(button("Delete", deleteSelection));
  box.append(buttons);
}

// ------------------------------------------------------------------------------------------- server I/O

function cleaned() {
  const s = clone(sec);
  s.props = s.props.map((p) => ({ ...p, x: fix(p.x), z: fix(p.z), turn: normTurn(p.turn), scale: fix(p.scale),
                                   y: fix(p.y || 0) }));
  return s;
}

async function post(url) {
  const res = await fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(cleaned()) });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || res.statusText);
  return data;
}

function showProblems(list) {
  const ul = $("problems");
  ul.innerHTML = "";
  const warn = walkWarnings();
  const all = [...list];
  if (warn.size) all.push(`${warn.size} prop(s) crowd the walk path (outlined red)`);
  if (!all.length) {
    ul.innerHTML = '<li class="ok">none</li>';
    return;
  }
  all.forEach((m) => { const li = document.createElement("li"); li.textContent = m; ul.appendChild(li); });
}

async function save() {
  try {
    const r = await post("/api/save");
    savedJSON = JSON.stringify(sec);
    showProblems(r.problems);
    if (r.ground) { setGround(r.ground); draw(); }
    status(`saved ${new Date().toLocaleTimeString()}`, "ok");
    changed(true);
  } catch (err) {
    status(`not saved: ${err.message}`, "error");
  }
}

async function walk() {
  try {
    const r = await post("/api/walk");
    savedJSON = JSON.stringify(sec);
    showProblems(r.problems);
    status("saved; opening in Godot…", "ok");
    changed(true);
  } catch (err) {
    status(`could not walk: ${err.message}`, "error");
  }
}

async function load() {
  const res = await fetch("/api/state");
  const data = await res.json();
  if (!res.ok) { status(data.error, "error"); return; }
  TILE = data.tile; HALF = TILE / 2;
  sec = data.section;
  sec.walks ??= [];
  sec.props.forEach((p) => { p.scale ??= 1; p.y ??= 0; });
  savedJSON = JSON.stringify(sec);
  assets = Object.fromEntries(data.assets.map((a) => [a.id, a]));
  neighbours = data.neighbours;
  setGround(data.ground);
  $("title").textContent = sec.name;
  $("file").textContent = data.file;
  $("walk").disabled = !data.can_walk;
  here = data.here; hereSeq = data.here_seq;
  if (data.from_game) {
    $("walk").hidden = true;
    setInterval(pollHere, 1500);
    pollHere();
  }
  buildPalette();
  resize();
  requestAnimationFrame(() => { resize(); here ? centreOnHere(true) : frameTile(); });
  changed();
  showProblems([]);
  if (data.from_game) status("opened from the game: save, and the game swaps this section in where you are", "ok");
}

$("save").onclick = save;
$("walk").onclick = walk;
$("undo").onclick = undo;
$("redo").onclick = redo;
$("snap").onchange = (e) => (snap = e.target.checked);
$("brush").onclick = () => setBrush(!brushOn);
$("vary").onclick = varySelection;
bindOptions();
brushHint();
document.querySelectorAll("[data-add]").forEach((b) => (b.onclick = () => add(b.dataset.add)));
window.addEventListener("resize", resize);
window.addEventListener("beforeunload", (e) => { if (sec && dirty()) e.preventDefault(); });
load();
