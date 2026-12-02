// The canvas animation loop. The renderer is kept out of Lustre's virtual DOM:
// Gleam computes the full curve of every path once (whenever the code or
// `shape_slider` changes) and pushes it here via `setDrawing`. A single
// requestAnimationFrame loop owns the clock and, each frame, reveals a growing
// prefix of the precomputed points straight to the 2D context. So per frame
// there is no geometry work and no vdom diffing — just canvas strokes — which
// is what lets many paths animate at high frames per second.
//
// Values cross the Gleam/JS boundary directly — no JSON: a Gleam record arrives
// as an object with named fields, and a Gleam list is iterable.


let canvas = null;
let ctx = null;
// { paths: [{ pts: Float64Array [x0,y0,...], thickness, color, start, end }] }
let drawing = null;
let rate = 1; // a multiple of normal speed; negative plays the drawing backward
let clock = 0; // the drawing's time, in tenths of a second, in [0, endClock]
let lastTs = 0;
let running = false;
let framesWithoutCanvas = 0;
// "draw" animates the program. "race", "sketch", and "bloom" take the canvas over.
let mode = "draw";
let pencilColor = "#f4f0ff";
let pencilWidth = 6;
let folds = 1;

const TENTHS_PER_SECOND = 10;
// How many frames (about 10 seconds' worth) to wait for the canvas to appear
// before reporting that it hasn't.
const MAX_FRAMES_WITHOUT_CANVAS = 600;

// Replace the drawing being animated. `pathList` is the List(RenderPath) built
// by render.gleam; each path's points are packed into a flat Float64Array so
// the per-frame draw loop touches only contiguous numbers.
export function setDrawing(pathList) {
  const paths = [];
  for (const p of pathList) {
    const flat = [];
    for (const q of p.points) flat.push(q.x, q.y);
    paths.push({
      pts: new Float64Array(flat),
      thickness: p.thickness,
      color: p.color,
      start: p.start,
      end: p.end,
    });
  }
  // Keep the current clock across drawing swaps: dragging the shape slider on an
  // already-finished drawing shows the new shape complete, rather than restarting.
  // `endClock` is the moment the last path finishes drawing, past which the frame
  // loop holds time still (see frame).
  drawing = { paths, endClock: drawingEndClock(paths) };
  if (!running) {
    running = true;
    lastTs = performance.now();
    requestAnimationFrame(frame);
  }
}

// The clock at which every path has fully drawn — the largest per-path finish
// time (u = 1). A path finishes at its `end` time, or right at `start` when it
// has no positive duration (end ≤ start, an instant path). An empty drawing
// has nothing to finish, so time runs on unbounded (Infinity).
function drawingEndClock(paths) {
  let end = Infinity;
  for (const p of paths) {
    const finish = Math.max(p.start, p.end);
    end = end === Infinity ? finish : Math.max(end, finish);
  }
  return end;
}

export function setSpeed(r) {
  rate = r;
}

// Jump the animation back to the start (empty canvas).
export function resetClock() {
  clock = 0;
}

function frame(ts) {
  // Cap dt so a backgrounded/paused tab can't jump the clock far ahead.
  const dt = Math.min((ts - lastTs) / 1000, 0.1);
  lastTs = ts;
  if (mode === "race") {
    stepRace(dt);
    paintWorld(paintRace);
  } else if (mode === "sketch") {
    stepSketch(dt);
    paintWorld(paintSketch);
  } else if (mode === "bloom") {
    stepBloom(dt);
    paintWorld(paintBloom);
  } else if (drawing) {
    // The clock runs forward, each path drawing in over its window and then
    // staying; there is no loop back to an empty canvas. It is bounded at both
    // ends: reverse rewinds only as far as the start (0), and forward stops the
    // instant the last path has fully drawn (endClock), so time never runs on past
    // a finished drawing.
    clock += dt * rate * TENTHS_PER_SECOND;
    clock = clamp(clock, 0, drawing.endClock);
    render();
  }
  requestAnimationFrame(frame);
}

// "draw", "race", or "sketch". Race and sketch start the frame loop even when
// no drawing has been pushed yet.
export function setPencil(color) {
  pencilColor = color || "#f4f0ff";
}

export function setFolds(n) {
  folds = n === 4 || n === 6 || n === 8 ? n : 1;
}

export function setBrush(width) {
  pencilWidth = width >= 12 ? 12 : width >= 6 ? 6 : 2;
}

export function clearPlay() {
  sketchStrokes = [];
  blooms = [];
  if (sketchPen) sketchPen.down = false;
}

// The strokes on the sketch page, as a draw program. An empty page is "".
// Mirrored copies are baked into the curves, and each stroke is timed after
// the one before it so saving the page plays it back as an animation.
export function sketchProgram() {
  const curves = [];
  const colors = [];
  for (const stroke of sketchStrokes) {
    if (!stroke.pts || stroke.pts.length < 4) continue;
    const sampled = samplePairs(stroke.pts, 48);
    const copies = stroke.copies === 4 || stroke.copies === 6 || stroke.copies === 8
      ? stroke.copies
      : 1;
    const color = stroke.color === "rainbow"
      ? rainbowHex(stroke.pts[0] + stroke.pts[1])
      : stroke.color;
    for (let k = 0; k < copies; k++) {
      const turned = rotatePairs(sampled, (k * Math.PI * 2) / copies);
      curves.push({ pts: turned, width: stroke.width || 2 });
      colors.push(color || "#f4f0ff");
    }
  }
  if (curves.length === 0) return "";
  const lines = curves.map((curve, i) => {
    const start = i * 6;
    const points = pairText(curve.pts);
    return `    Path(Curve([${points}]), ${start}, ${start + 8}, ${gleamInt(curve.width)}),`;
  });
  return (
    `// palette: ${colors.join(" ")}\n` +
    "fn draw(shape_slider: Int) -> List(Path) {\n" +
    "  [\n" +
    lines.join("\n") +
    "\n  ]\n}\n"
  );
}

function gleamInt(n) {
  const rounded = Math.round(n);
  return rounded < 0 ? `0 - ${-rounded}` : String(rounded);
}

function pairText(flat) {
  const parts = [];
  for (let i = 0; i + 1 < flat.length; i += 2) {
    parts.push(`Point(${gleamInt(flat[i])}, ${gleamInt(flat[i + 1])})`);
  }
  return parts.join(", ");
}

function samplePairs(flat, maxPts) {
  const n = Math.floor(flat.length / 2);
  if (n <= maxPts) return flat.slice(0, n * 2);
  const out = [];
  for (let i = 0; i < maxPts; i++) {
    const idx = Math.round((i * (n - 1)) / (maxPts - 1));
    out.push(flat[idx * 2], flat[idx * 2 + 1]);
  }
  return out;
}

function rotatePairs(flat, angle) {
  if (angle === 0) return flat;
  const c = Math.cos(angle);
  const s = Math.sin(angle);
  const out = [];
  for (let i = 0; i + 1 < flat.length; i += 2) {
    const x = flat[i];
    const y = flat[i + 1];
    out.push(x * c - y * s, x * s + y * c);
  }
  return out;
}

function rainbowHex(seed) {
  const stops = ["#ff5b6e", "#ffb020", "#ffe14a", "#3ddec0", "#6eb6ff", "#c084fc"];
  return stops[Math.abs(Math.round(seed)) % stops.length];
}

export function setActivity(name) {
  mode = name === "race" || name === "sketch" || name === "bloom" ? name : "draw";
  if (mode === "race") beginRace();
  if (mode === "sketch") beginSketch();
  if (mode === "bloom") beginBloom();
  ensureInput();
  if (mode !== "draw") findCanvas() && canvas.focus();
  if (!running) {
    running = true;
    lastTs = performance.now();
    requestAnimationFrame(frame);
  }
}

// Match the backing store to the element's CSS size (× device pixel ratio) so
// the drawing stays crisp; only touched when the size actually changes.
function ensureSize() {
  const dpr = window.devicePixelRatio || 1;
  const w = Math.round(canvas.clientWidth * dpr);
  const h = Math.round(canvas.clientHeight * dpr);
  if (w > 0 && h > 0 && (canvas.width !== w || canvas.height !== h)) {
    canvas.width = w;
    canvas.height = h;
  }
}

// Find the page's canvas, which Lustre can add to the page after the first drawing
// arrives. Returns whether it is there.
function findCanvas() {
  const el = document.getElementById("animation-canvas");
  if (!el) {
    framesWithoutCanvas += 1;
    if (framesWithoutCanvas === MAX_FRAMES_WITHOUT_CANVAS) {
      console.error('The page has no <canvas id="animation-canvas"> element to draw on.');
    }
    return false;
  }
  if (el !== canvas) {
    canvas = el;
    ctx = canvas.getContext("2d");
    bindPointer(el);
  }
  return true;
}

function render() {
  if (!findCanvas()) return;
  ensureSize();
  const w = canvas.width;
  const h = canvas.height;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, w, h);
  // Draw functions work in a 0..1000 world centred on the origin: scale it to
  // fill the canvas and translate (0, 0) to the middle, so positive coordinates
  // run toward the bottom-right corner.
  ctx.setTransform(w / 1000, 0, 0, h / 1000, w / 2, h / 2);
  ctx.lineCap = "round";
  ctx.lineJoin = "round";
  for (const p of drawing.paths) {
    // Each path is revealed by a parameter u ∈ [0, 1] that advances at a steady
    // rate. A path is complete once u reaches 1.
    const u = penU(p);
    // `u` clamps to 0 both before a path starts and at the very instant it
    // does, so it can't tell "not yet" from "just begun". Gate on the start
    // time instead, so a just-begun path is shown at rest at u = 0
    // rather than staying hidden until the clock advances.
    if (clock >= p.start) drawUpToU(p, u);
  }
}

// How much of a path is revealed now: its parameter u ∈ [0, 1], advancing
// linearly from its start time to its end time — 0 before it starts, 1 once
// done. A path with no positive duration (end ≤ start) appears complete the
// moment it starts.
function penU(p) {
  const duration = p.end - p.start;
  if (duration <= 0) return clock >= p.start ? 1 : 0;
  const u = (clock - p.start) / duration;
  return u < 0 ? 0 : u > 1 ? 1 : u;
}

function clamp(x, lo, hi) {
  return x < lo ? lo : x > hi ? hi : x;
}

// Stroke the first `u` fraction of a path's polyline, interpolating the final
// partial segment so the curve reveals smoothly rather than a vertex at a time.
function drawUpToU(p, u) {
  const pts = p.pts;
  const count = pts.length / 2;
  if (count < 2) return;
  const segs = count - 1;
  const f = u * segs;
  const k = Math.min(segs, Math.floor(f));
  ctx.beginPath();
  ctx.moveTo(pts[0], pts[1]);
  for (let i = 1; i <= k; i++) ctx.lineTo(pts[2 * i], pts[2 * i + 1]);
  const frac = f - k;
  if (k < segs && frac > 0) {
    const ax = pts[2 * k];
    const ay = pts[2 * k + 1];
    const bx = pts[2 * k + 2];
    const by = pts[2 * k + 3];
    ctx.lineTo(ax + (bx - ax) * frac, ay + (by - ay) * frac);
  }
  ctx.lineWidth = p.thickness;
  ctx.strokeStyle = p.color;
  ctx.stroke();
}

function drawRider(x, y, ang, color, lead) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(ang);
  ctx.fillStyle = color;
  ctx.beginPath();
  const nose = lead ? 16 : 12;
  const tail = lead ? 11 : 8;
  ctx.moveTo(nose, 0);
  ctx.lineTo(-tail, tail * 0.7);
  ctx.lineTo(-tail, -tail * 0.7);
  ctx.closePath();
  ctx.fill();
  ctx.restore();
}

// ── Race and sketch ───────────────────────────────────────────────────────────

const held = new Set();
let inputReady = false;
let racers = [];
let rider = 0;
let raceOver = false;
let raceResult = "";
let raceBanner = "";
let raceButton = null;
// Seconds left before anyone moves. The countdown marks the rider you control.
let raceStart = 0;
let sketchStrokes = [];
let sketchPen = null;
let sketchAim = null;

const ARENA = 450;
const RACE_SPEED = 155;
const RACE_TURN = 2.7;
const RACE_COLORS = [
  { name: "Pink", p: "#ff8fbf", c: "#ffd2ea", r: "#ff4d8a", trail: "#ff6fa8" },
  { name: "Blue", p: "#6eb6ff", c: "#d6ecff", r: "#2f7fe0", trail: "#3d98ff" },
  { name: "Green", p: "#5ddeaf", c: "#d4f7ea", r: "#1f9a72", trail: "#2fbf8f" },
  { name: "Gold", p: "#ffd36e", c: "#fff3cc", r: "#e0a020", trail: "#f0b429" },
];

function ensureInput() {
  if (inputReady) return;
  inputReady = true;
  window.addEventListener("keydown", (event) => {
    if (mode === "draw") return;
    if (typingTarget(event.target)) return;
    held.add(event.key.toLowerCase());
    if (event.key.startsWith("Arrow") || event.key === " ") event.preventDefault();
    if (mode === "race" && !raceOver && event.key >= "1" && event.key <= "4") {
      const i = Number(event.key) - 1;
      if (racers[i] && racers[i].alive) rider = i;
    }
    if ((mode === "sketch" || mode === "bloom") && event.key === " ") clearPlay();
  });
  window.addEventListener("keyup", (event) => {
    held.delete(event.key.toLowerCase());
  });
}

function typingTarget(target) {
  if (!target || !target.closest) return false;
  return Boolean(target.closest(".cm-content, input, textarea, select"));
}

function bindPointer(el) {
  el.addEventListener("pointerdown", (event) => pointer(event, "down"));
  el.addEventListener("pointermove", (event) => pointer(event, "move"));
  window.addEventListener("pointerup", (event) => pointer(event, "up"));
}

function pointer(event, kind) {
  if (!canvas) return;
  if (mode === "race") {
    if (raceOver && kind === "down" && hitPlayAgain(event)) beginRace();
    return;
  }
  if (mode !== "sketch" && mode !== "bloom") return;
  const at = canvasToWorld(event);
  if (mode === "bloom") {
    if (kind === "down") plantBloom(at);
    return;
  }
  sketchAim = at;
  if (!sketchPen) return;
  if (kind === "down") {
    sketchPen.down = true;
    const stroke = {
      pts: [sketchPen.x, sketchPen.y],
      color: pencilColor,
      width: pencilWidth,
      copies: folds,
    };
    sketchPen.stroke = stroke;
    sketchStrokes.push(stroke);
    canvas.setPointerCapture?.(event.pointerId);
  } else if (kind === "up") {
    sketchPen.down = false;
  }
}

function canvasToWorld(event) {
  const rect = canvas.getBoundingClientRect();
  return {
    x: ((event.clientX - rect.left) / rect.width) * 1000 - 500,
    y: ((event.clientY - rect.top) / rect.height) * 1000 - 500,
  };
}

function paintWorld(draw) {
  if (!findCanvas()) return;
  ensureSize();
  const w = canvas.width;
  const h = canvas.height;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, w, h);
  ctx.setTransform(w / 1000, 0, 0, h / 1000, w / 2, h / 2);
  ctx.lineCap = "round";
  ctx.lineJoin = "round";
  draw();
}

function beginRace() {
  rider = 0;
  raceOver = false;
  raceResult = "";
  raceButton = null;
  raceStart = 3;
  raceBanner = "A/D or arrows turn. 1–4 switch rider. Last one wins.";
  const placed = [];
  racers = RACE_COLORS.map((color) => {
    let x = 0;
    let y = 0;
    for (let attempt = 0; attempt < 40; attempt++) {
      x = (Math.random() - 0.5) * 560;
      y = (Math.random() - 0.5) * 560;
      if (placed.every((spot) => Math.hypot(spot.x - x, spot.y - y) > 130)) break;
    }
    placed.push({ x, y });
    return {
      ...color,
      x,
      y,
      ang: Math.random() * Math.PI * 2,
      alive: true,
      trail: [],
    };
  });
}

function stepRace(dt) {
  if (!racers.length) beginRace();
  if (raceOver) return;
  if (raceStart > 0) {
    raceStart = Math.max(0, raceStart - dt);
    return;
  }
  for (const racer of racers) {
    if (!racer.alive) continue;
    const mine = racers[rider] === racer;
    if (mine) {
      if (held.has("arrowleft") || held.has("a")) racer.ang -= RACE_TURN * dt;
      if (held.has("arrowright") || held.has("d")) racer.ang += RACE_TURN * dt;
    } else {
      steerAi(racer, dt);
    }
    racer.x += Math.cos(racer.ang) * RACE_SPEED * dt;
    racer.y += Math.sin(racer.ang) * RACE_SPEED * dt;
    racer.trail.push(racer.x, racer.y);
    if (Math.abs(racer.x) > ARENA || Math.abs(racer.y) > ARENA || hitTrail(racer)) {
      racer.alive = false;
    }
  }
  const me = racers[rider];
  if (!me || !me.alive) {
    raceOver = true;
    raceResult = "lose";
    return;
  }
  if (racers.filter((racer) => racer.alive).length === 1) {
    raceOver = true;
    raceResult = "win";
  }
}

function steerAi(racer, dt) {
  const look = 150;
  const clear = (ang) => {
    for (let step = 1; step <= 6; step++) {
      const x = racer.x + Math.cos(ang) * look * (step / 6);
      const y = racer.y + Math.sin(ang) * look * (step / 6);
      if (
        Math.abs(x) > ARENA - 24 ||
        Math.abs(y) > ARENA - 24 ||
        trailNear(x, y, racer, 14)
      ) {
        return step;
      }
    }
    return 9;
  };
  let best = 0;
  let bestScore = -1;
  for (const delta of [0, -0.7, 0.7, -1.3, 1.3]) {
    const score = clear(racer.ang + delta);
    if (score > bestScore) {
      bestScore = score;
      best = delta;
    }
  }
  if (best < 0) racer.ang -= RACE_TURN * dt;
  else if (best > 0) racer.ang += RACE_TURN * dt;
}

function hitTrail(racer) {
  return trailNear(racer.x, racer.y, racer, 9);
}

function trailNear(x, y, self, gap) {
  for (const other of racers) {
    const pts = other.trail;
    const n = pts.length / 2;
    const last = other === self ? n - 12 : n;
    for (let i = 1; i < last; i++) {
      if (
        distToSeg(
          x,
          y,
          pts[(i - 1) * 2],
          pts[(i - 1) * 2 + 1],
          pts[i * 2],
          pts[i * 2 + 1],
        ) < gap
      ) {
        return true;
      }
    }
  }
  return false;
}

function distToSeg(px, py, ax, ay, bx, by) {
  const dx = bx - ax;
  const dy = by - ay;
  const len = dx * dx + dy * dy || 1;
  let t = ((px - ax) * dx + (py - ay) * dy) / len;
  t = t < 0 ? 0 : t > 1 ? 1 : t;
  return Math.hypot(px - (ax + dx * t), py - (ay + dy * t));
}

function paintRace() {
  ctx.strokeStyle = "#2a2a44";
  ctx.lineWidth = 4;
  ctx.strokeRect(-ARENA, -ARENA, ARENA * 2, ARENA * 2);
  for (const racer of racers) {
    const pts = racer.trail;
    if (pts.length >= 4) {
      ctx.beginPath();
      ctx.moveTo(pts[0], pts[1]);
      for (let i = 2; i < pts.length; i += 2) ctx.lineTo(pts[i], pts[i + 1]);
      ctx.lineWidth = 8;
      ctx.strokeStyle = racer.p;
      ctx.stroke();
    }
  }
  racers.forEach((racer, i) => {
    if (!racer.alive) return;
    drawRider(racer.x, racer.y, racer.ang, racer.p, i === rider);
  });
  if (raceOver) paintEndMenu();
  else if (raceStart > 0) paintCountdown();
  else hud(raceBanner);
}

function paintCountdown() {
  const me = racers[rider];
  if (me) {
    ctx.save();
    ctx.translate(me.x, me.y);
    ctx.strokeStyle = "#ffffff";
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.arc(0, 0, 34, 0, Math.PI * 2);
    ctx.stroke();
    ctx.strokeStyle = me.p;
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(0, 0, 28, 0, Math.PI * 2);
    ctx.stroke();
    ctx.restore();
  }
  ctx.save();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  const w = canvas.width;
  const h = canvas.height;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  const name = me ? me.name : "Pink";
  ctx.font = "bold 28px ui-sans-serif, system-ui, sans-serif";
  ctx.fillStyle = me ? me.p : "#f4f0ff";
  ctx.fillText("You are " + name, w / 2, h / 2 - 78);
  ctx.font = "bold 84px ui-sans-serif, system-ui, sans-serif";
  ctx.fillStyle = "#f4f0ff";
  ctx.fillText(String(Math.ceil(raceStart)), w / 2, h / 2 + 8);
  ctx.restore();
}

function paintEndMenu() {
  ctx.save();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  const w = canvas.width;
  const h = canvas.height;
  ctx.fillStyle = "rgba(6, 6, 16, 0.62)";
  ctx.fillRect(0, 0, w, h);
  const title = raceResult === "win" ? "You Win" : "You Lose";
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.font = "bold 56px ui-sans-serif, system-ui, sans-serif";
  ctx.fillStyle = raceResult === "win" ? "#7dffa8" : "#ff8b8b";
  ctx.fillText(title, w / 2, h / 2 - 48);
  const bw = 196;
  const bh = 46;
  const bx = w / 2 - bw / 2;
  const by = h / 2 + 16;
  raceButton = { x: bx, y: by, w: bw, h: bh };
  ctx.fillStyle = "#24324f";
  ctx.strokeStyle = "#89ddff";
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.roundRect(bx, by, bw, bh, 8);
  ctx.fill();
  ctx.stroke();
  ctx.font = "18px ui-sans-serif, system-ui, sans-serif";
  ctx.fillStyle = "#f4f0ff";
  ctx.fillText("Play again", w / 2, by + bh / 2);
  ctx.restore();
}

function hitPlayAgain(event) {
  if (!raceButton) return false;
  const rect = canvas.getBoundingClientRect();
  const x = ((event.clientX - rect.left) / rect.width) * canvas.width;
  const y = ((event.clientY - rect.top) / rect.height) * canvas.height;
  return (
    x >= raceButton.x &&
    x <= raceButton.x + raceButton.w &&
    y >= raceButton.y &&
    y <= raceButton.y + raceButton.h
  );
}

function beginSketch() {
  sketchStrokes = [];
  sketchPen = { x: 0, y: 0, ang: 0, down: false, stroke: null };
  sketchAim = null;
}

function stepSketch(dt) {
  if (!sketchPen || !sketchAim) return;
  const dx = sketchAim.x - sketchPen.x;
  const dy = sketchAim.y - sketchPen.y;
  const dist = Math.hypot(dx, dy);
  if (dist < 0.5) return;
  sketchPen.ang = Math.atan2(dy, dx);
  const step = Math.min(dist, 240 * dt);
  sketchPen.x += (dx / dist) * step;
  sketchPen.y += (dy / dist) * step;
  if (sketchPen.down && sketchPen.stroke) {
    sketchPen.stroke.pts.push(sketchPen.x, sketchPen.y);
  }
}

function paintSketch() {
  for (const stroke of sketchStrokes) paintMirrored(stroke);
  if (sketchPen) {
    drawRider(sketchPen.x, sketchPen.y, sketchPen.ang, ink(pencilColor, sketchPen.x), true);
  }
  hud("Drag to draw. Pick a colour. Space clears.");
}

function paintMirrored(stroke) {
  const pts = stroke.pts;
  if (!pts || pts.length < 4) return;
  const copies = stroke.copies || 1;
  for (let k = 0; k < copies; k++) {
    ctx.save();
    ctx.rotate((k * Math.PI * 2) / copies);
    ctx.beginPath();
    ctx.moveTo(pts[0], pts[1]);
    for (let i = 2; i < pts.length; i += 2) ctx.lineTo(pts[i], pts[i + 1]);
    ctx.lineWidth = stroke.width;
    ctx.strokeStyle = strokeInk(stroke);
    ctx.stroke();
    ctx.restore();
  }
}

let blooms = [];

function beginBloom() {
  blooms = [];
}

function plantBloom(at) {
  blooms.push({
    x: at.x,
    y: at.y,
    color: pencilColor,
    t: 0,
    copies: folds,
  });
}

function stepBloom(dt) {
  for (const bloom of blooms) bloom.t = Math.min(1, bloom.t + dt * 1.6);
}

function paintBloom() {
  for (const bloom of blooms) {
    const copies = bloom.copies || 1;
    for (let k = 0; k < copies; k++) {
      ctx.save();
      ctx.rotate((k * Math.PI * 2) / copies);
      paintFlower(bloom);
      ctx.restore();
    }
  }
  hud("Click to grow a flower in the pencil colour. Space clears.");
}

function paintFlower(bloom) {
  const grow = bloom.t < 1 ? 1 - Math.pow(1 - bloom.t, 3) : 1;
  const petals = 8;
  const len = 78 * grow;
  const color = ink(bloom.color, bloom.x + bloom.y);
  ctx.strokeStyle = color;
  ctx.fillStyle = color;
  ctx.lineWidth = 3;
  for (let i = 0; i < petals; i++) {
    const ang = (i / petals) * Math.PI * 2;
    const tipX = bloom.x + Math.cos(ang) * len;
    const tipY = bloom.y + Math.sin(ang) * len;
    const bend = ang + 0.7;
    ctx.beginPath();
    ctx.moveTo(bloom.x, bloom.y);
    ctx.quadraticCurveTo(
      bloom.x + Math.cos(bend) * len * 0.55,
      bloom.y + Math.sin(bend) * len * 0.55,
      tipX,
      tipY,
    );
    ctx.stroke();
  }
  ctx.beginPath();
  ctx.arc(bloom.x, bloom.y, 5 * grow, 0, Math.PI * 2);
  ctx.fill();
}

function strokeInk(stroke) {
  if (stroke.color !== "rainbow") return stroke.color;
  const pts = stroke.pts;
  const grad = ctx.createLinearGradient(
    pts[0],
    pts[1],
    pts[pts.length - 2],
    pts[pts.length - 1],
  );
  const stops = ["#ff5b6e", "#ffb020", "#ffe14a", "#3ddec0", "#6eb6ff", "#c084fc"];
  for (let i = 0; i < stops.length; i++) {
    grad.addColorStop(i / (stops.length - 1), stops[i]);
  }
  return grad;
}

function ink(color, seed) {
  if (color !== "rainbow") return color;
  const hue = Math.abs(Math.round(seed)) % 360;
  return `hsl(${hue} 82% 64%)`;
}

function hud(text) {
  ctx.save();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.font = "14px ui-sans-serif, system-ui, sans-serif";
  ctx.fillStyle = "rgba(10, 10, 20, 0.72)";
  const width = ctx.measureText(text).width + 20;
  ctx.fillRect(12, 12, width, 26);
  ctx.fillStyle = "#d4c5a0";
  ctx.fillText(text, 22, 30);
  ctx.restore();
}

