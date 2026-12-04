/* PianoFlow Stage — light waterfall + restrained turbulence (Canvas 2D).
 * Bridge: Stage3D.{setNotes,setPosition,setHighlights,resize,playPreview,stopPreview}
 * No Flutter overlays on this WebView surface.
 */
(function () {
  'use strict';

  const START_MIDI = 21;
  const END_MIDI = 108;
  const WHITE_COUNT = 52;
  const LOOK_AHEAD = 3.25;
  /** Tiny pool — never a sand fountain. */
  const MAX_PARTICLES = 96;
  /** Few wisps per hit; low alpha drawn later. */
  const TURB_PER_HIT = 3;

  const COL_LH = { r: 224, g: 163, b: 90 }; // amber
  const COL_RH = { r: 80, g: 200, b: 255 }; // cyan
  const COL_HIT = { r: 120, g: 220, b: 255 };

  function post(obj) {
    try {
      const s = JSON.stringify(obj);
      if (window.chrome && chrome.webview && chrome.webview.postMessage) {
        chrome.webview.postMessage(s);
      }
    } catch (_) {}
  }

  const canvas = document.getElementById('c');
  const ctx = canvas.getContext('2d', { alpha: false });
  let W = 2;
  let H = 2;
  let dpr = 1;
  let keyBandH = 120;
  let hitY = 0;

  const whiteKeyIndex = [];
  (function buildWhiteMap() {
    let wi = 0;
    for (let m = START_MIDI; m <= END_MIDI; m++) {
      const pc = m % 12;
      const isBlack = pc === 1 || pc === 3 || pc === 6 || pc === 8 || pc === 10;
      if (!isBlack) whiteKeyIndex[m] = wi++;
    }
  })();

  function isBlackMidi(midi) {
    const pc = midi % 12;
    return pc === 1 || pc === 3 || pc === 6 || pc === 8 || pc === 10;
  }

  function midiToX(midi) {
    if (!isBlackMidi(midi)) {
      const wi = whiteKeyIndex[midi];
      return ((wi + 0.5) / WHITE_COUNT) * W;
    }
    return (midiToX(midi - 1) + midiToX(midi + 1)) * 0.5;
  }

  function midiToKeyW(midi) {
    const whiteW = W / WHITE_COUNT;
    return isBlackMidi(midi) ? whiteW * 0.55 : whiteW * 0.78;
  }

  function handColor(handLeft) {
    return handLeft ? COL_LH : COL_RH;
  }

  // ---- Notes ----
  let notesData = [];
  let positionBeats = 0;
  let lookAhead = LOOK_AHEAD;
  const waiting = new Set();
  const highlighted = new Set();
  const sounding = new Map(); // midi -> { until, left, x }

  // ---- Particles (ambient turbulence only) ----
  const particles = new Array(MAX_PARTICLES);
  for (let i = 0; i < MAX_PARTICLES; i++) {
    particles[i] = {
      alive: false,
      x: 0,
      y: 0,
      vx: 0,
      vy: 0,
      life: 0,
      maxLife: 1,
      size: 1,
      r: 80,
      g: 200,
      b: 255,
    };
  }
  let pCursor = 0;

  /**
   * Soft wisps near the strike line.
   * Canvas y grows downward — match waterfall (positive vy), never spray upward.
   */
  function spawnTurbulence(x, y, col, amount) {
    const n = amount | 0;
    for (let i = 0; i < n; i++) {
      const p = particles[pCursor];
      pCursor = (pCursor + 1) % MAX_PARTICLES;
      p.alive = true;
      p.x = x + (Math.random() - 0.5) * 12;
      // Spawn just above hit line; drift down with the falling notes.
      p.y = y - 2 - Math.random() * 10;
      p.vx = (Math.random() - 0.5) * 22;
      p.vy = 8 + Math.random() * 18; // positive = downward
      p.life = 0;
      p.maxLife = 0.55 + Math.random() * 0.55;
      p.size = 0.55 + Math.random() * 0.75;
      p.r = col.r;
      p.g = col.g;
      p.b = col.b;
    }
  }

  // Soft glow sprite (cached) — used sparingly for key highlights
  let glowCanvas = null;
  function ensureGlow() {
    if (glowCanvas) return glowCanvas;
    glowCanvas = document.createElement('canvas');
    glowCanvas.width = 64;
    glowCanvas.height = 64;
    const g = glowCanvas.getContext('2d');
    const grd = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    grd.addColorStop(0, 'rgba(255,255,255,0.85)');
    grd.addColorStop(0.35, 'rgba(255,255,255,0.28)');
    grd.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = grd;
    g.fillRect(0, 0, 64, 64);
    return glowCanvas;
  }

  function setNotes(list) {
    notesData = Array.isArray(list) ? list.slice() : [];
  }

  function setHighlights(payload) {
    highlighted.clear();
    waiting.clear();
    const h = (payload && payload.highlighted) || [];
    const w = (payload && payload.waiting) || [];
    for (let i = 0; i < h.length; i++) highlighted.add(h[i] | 0);
    for (let i = 0; i < w.length; i++) waiting.add(w[i] | 0);
  }

  let preview = null;
  function playPreview(opts) {
    preview = {
      bpm: (opts && opts.bpm) || 96,
      duration: Math.max(4, (opts && opts.duration) || 16),
      t0: performance.now(),
      baseBeats: 0,
    };
  }
  function stopPreview() {
    preview = null;
  }

  function resize(w, h) {
    W = Math.max(2, w | 0);
    H = Math.max(2, h | 0);
    dpr = Math.min(window.devicePixelRatio || 1, 1.75);
    canvas.width = Math.floor(W * dpr);
    canvas.height = Math.floor(H * dpr);
    canvas.style.width = W + 'px';
    canvas.style.height = H + 'px';
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    // White keys ~5.5:1 (H:W); band follows that, capped so waterfall keeps room.
    const whiteW = W / WHITE_COUNT;
    const targetWhiteH = whiteW * 5.5;
    keyBandH = Math.max(112, Math.min(H * 0.34, targetWhiteH + 10));
    hitY = H - keyBandH;
  }

  let lastNow = performance.now();
  let lastTurbKey = '';

  function syncSoundingAndTurbulence() {
    const active = new Set();
    for (let i = 0; i < notesData.length; i++) {
      const n = notesData[i];
      const start = n.start;
      const end = start + Math.max(0.08, n.duration || 0.25);
      if (positionBeats >= start - 0.02 && positionBeats <= end + 0.05) {
        const midi = n.midi | 0;
        active.add(midi);
        if (!sounding.has(midi)) {
          const left = n.hand === 'left';
          const col = handColor(left);
          const x = midiToX(midi);
          sounding.set(midi, { until: end, left: left, x: x });
          spawnTurbulence(x, hitY - 2, col, TURB_PER_HIT);
        } else {
          sounding.get(midi).until = Math.max(sounding.get(midi).until, end);
        }
      }
    }
    // Practice hits: same restrained wisps (not a burst fountain).
    const waitKey = [...waiting].sort((a, b) => a - b).join(',');
    if (waitKey && waitKey !== lastTurbKey) {
      const added = [];
      waiting.forEach((m) => {
        if (!sounding.has(m)) added.push(m);
      });
      for (let i = 0; i < added.length; i++) {
        const m = added[i];
        const x = midiToX(m);
        spawnTurbulence(x, hitY - 2, COL_HIT, TURB_PER_HIT);
        sounding.set(m, { until: positionBeats + 0.35, left: false, x: x });
      }
      lastTurbKey = waitKey;
    }
    if (!waitKey) lastTurbKey = '';

    sounding.forEach((v, midi) => {
      if (positionBeats > v.until + 0.08 && !active.has(midi) && !waiting.has(midi)) {
        sounding.delete(midi);
      }
    });
  }

  function drawKeyboard() {
    const whiteW = W / WHITE_COUNT;
    // Clear seams between whites; visible body width.
    const gap = Math.max(1.75, Math.min(3.2, whiteW * 0.08));
    const keyW = whiteW - gap;
    // Prefer ~5.5:1; fall back to band if short.
    const whiteH = Math.min(keyBandH - 8, whiteW * 5.6);
    const blackH = whiteH * 0.62; // ~60–65% of white length
    const blackW = keyW * 0.5; // ~half white width
    const top = hitY;

    // Key bed (dark tray)
    ctx.fillStyle = '#07090e';
    ctx.fillRect(0, top - 2, W, keyBandH + 2);

    // Thin glowing strike line on key tops (not a tall pillar)
    const strike = ctx.createLinearGradient(0, top - 5, 0, top + 3);
    strike.addColorStop(0, 'rgba(120,210,255,0)');
    strike.addColorStop(0.55, 'rgba(120,210,255,0.55)');
    strike.addColorStop(1, 'rgba(120,210,255,0.08)');
    ctx.fillStyle = strike;
    ctx.fillRect(0, top - 4, W, 6);
    ctx.fillStyle = 'rgba(200,235,255,0.55)';
    ctx.fillRect(0, top, W, 1.25);

    // White keys — dark top → light bottom
    let wi = 0;
    for (let m = START_MIDI; m <= END_MIDI; m++) {
      if (isBlackMidi(m)) continue;
      const x = wi * whiteW + gap * 0.5;
      const on = sounding.has(m) || waiting.has(m) || highlighted.has(m);
      const left = sounding.has(m) ? sounding.get(m).left : false;
      const c = on ? handColor(left) : null;
      const grd = ctx.createLinearGradient(0, top, 0, top + whiteH);
      if (on) {
        grd.addColorStop(0, 'rgb(' + Math.max(0, c.r - 40) + ',' + Math.max(0, c.g - 30) + ',' + Math.max(0, c.b - 20) + ')');
        grd.addColorStop(0.2, 'rgb(' + c.r + ',' + c.g + ',' + c.b + ')');
        grd.addColorStop(1, 'rgb(' + Math.min(255, c.r + 35) + ',' + Math.min(255, c.g + 35) + ',' + Math.min(255, c.b + 35) + ')');
      } else {
        grd.addColorStop(0, '#b8b4ac');
        grd.addColorStop(0.12, '#d8d4cc');
        grd.addColorStop(1, '#f2efe8');
      }
      ctx.fillStyle = grd;
      roundRect(ctx, x, top + 1, keyW, whiteH, 2.5);
      ctx.fill();
      // Seam / edge
      ctx.strokeStyle = 'rgba(0,0,0,0.42)';
      ctx.lineWidth = 1;
      ctx.stroke();
      if (on) {
        ctx.globalCompositeOperation = 'lighter';
        ctx.globalAlpha = 0.4;
        ctx.drawImage(ensureGlow(), x - keyW * 0.15, top - 10, keyW * 1.3, 20);
        ctx.globalAlpha = 1;
        ctx.globalCompositeOperation = 'source-over';
      }
      wi++;
    }

    // Black keys — half width, ~62% length, slightly raised
    for (let m = START_MIDI; m <= END_MIDI; m++) {
      if (!isBlackMidi(m)) continue;
      const cx = midiToX(m);
      const x = cx - blackW * 0.5;
      const bTop = top - 2; // slight float above white tops
      const on = sounding.has(m) || waiting.has(m) || highlighted.has(m);
      const left = sounding.has(m) ? sounding.get(m).left : false;
      const c = on ? handColor(left) : null;
      // Soft drop shadow for float
      ctx.fillStyle = 'rgba(0,0,0,0.45)';
      roundRect(ctx, x + 1.5, bTop + 3, blackW, blackH, 2);
      ctx.fill();
      const bg = ctx.createLinearGradient(0, bTop, 0, bTop + blackH);
      if (on) {
        bg.addColorStop(0, 'rgb(' + c.r + ',' + c.g + ',' + c.b + ')');
        bg.addColorStop(1, 'rgb(' + Math.max(0, c.r - 50) + ',' + Math.max(0, c.g - 40) + ',' + Math.max(0, c.b - 30) + ')');
      } else {
        bg.addColorStop(0, '#2a2a30');
        bg.addColorStop(0.2, '#141418');
        bg.addColorStop(1, '#0a0a0c');
      }
      ctx.fillStyle = bg;
      roundRect(ctx, x, bTop, blackW, blackH, 2);
      ctx.fill();
      // Thin top bevel
      ctx.fillStyle = on ? 'rgba(255,255,255,0.28)' : 'rgba(255,255,255,0.12)';
      ctx.fillRect(x + 1, bTop + 1, blackW - 2, 2);
      if (on) {
        ctx.globalCompositeOperation = 'lighter';
        ctx.globalAlpha = 0.45;
        ctx.drawImage(ensureGlow(), x - 4, bTop - 8, blackW + 8, 16);
        ctx.globalAlpha = 1;
        ctx.globalCompositeOperation = 'source-over';
      }
    }
  }

  function drawNotes(nowMs) {
    const span = hitY - 8;
    const tSec = nowMs * 0.001;
    for (let i = 0; i < notesData.length; i++) {
      const n = notesData[i];
      const t = (n.start - positionBeats) / lookAhead;
      if (t < -0.2 || t > 1.15) continue;
      const left = n.hand === 'left';
      const c = handColor(left);
      const x0 = midiToX(n.midi | 0);
      const kw = midiToKeyW(n.midi | 0);
      const y = t * span;
      const len = Math.max(10, Math.min(span * 0.55, (n.duration || 0.25) * (span / lookAhead)));
      const top = y - len;
      if (top > hitY || y < -20) continue;

      // Near hit line: tiny edge noise (not a particle spray).
      let edgeJitter = 0;
      if (y > hitY - 48 && y < hitY + 6) {
        const near = 1 - Math.abs(hitY - y) / 48;
        edgeJitter = Math.sin(tSec * 7.5 + n.midi * 0.37) * 1.2 * near;
      }
      const x = x0 + edgeJitter;

      // Soft outer halo (restrained)
      ctx.globalCompositeOperation = 'lighter';
      ctx.fillStyle =
        'rgba(' + c.r + ',' + c.g + ',' + c.b + ',0.10)';
      roundRect(ctx, x - kw * 0.48, top - 2, kw * 0.96, len + 4, 5);
      ctx.fill();

      ctx.globalCompositeOperation = 'source-over';
      ctx.fillStyle =
        'rgba(' + c.r + ',' + c.g + ',' + c.b + ',0.92)';
      roundRect(ctx, x - kw * 0.38, top, kw * 0.76, len, 5);
      ctx.fill();

      // Micro tip shimmer near strike (no big bloom)
      if (y > hitY - 56 && y < hitY + 8) {
        const a = (1 - Math.abs(hitY - y) / 56) * 0.22;
        ctx.globalCompositeOperation = 'lighter';
        ctx.globalAlpha = a;
        ctx.drawImage(ensureGlow(), x - 12, hitY - 18, 24, 22);
        ctx.globalAlpha = 1;
        ctx.globalCompositeOperation = 'source-over';
      }
    }
  }

  function roundRect(c, x, y, w, h, r) {
    const rr = Math.min(r, w * 0.5, h * 0.5);
    c.beginPath();
    c.moveTo(x + rr, y);
    c.arcTo(x + w, y, x + w, y + h, rr);
    c.arcTo(x + w, y + h, x, y + h, rr);
    c.arcTo(x, y + h, x, y, rr);
    c.arcTo(x, y, x + w, y, rr);
    c.closePath();
  }

  function drawParticles(dt) {
    ctx.globalCompositeOperation = 'lighter';
    for (let i = 0; i < MAX_PARTICLES; i++) {
      const p = particles[i];
      if (!p.alive) continue;
      p.life += dt;
      if (p.life >= p.maxLife) {
        p.alive = false;
        continue;
      }
      // Sideways sway + slow downward drift (waterfall direction). No upward bias.
      p.vx += (Math.random() - 0.5) * 24 * dt;
      p.vy += 4 * dt;
      p.vx *= 1 - 1.6 * dt;
      p.vy *= 1 - 0.55 * dt;
      if (p.vy < 2) p.vy = 2; // never reverse upward
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      const u = p.life / p.maxLife;
      const a = (1 - u) * (1 - u) * 0.22;
      const s = p.size * (0.9 + u * 0.25);
      ctx.fillStyle =
        'rgba(' + p.r + ',' + p.g + ',' + p.b + ',' + a + ')';
      ctx.beginPath();
      ctx.arc(p.x, p.y, s, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalCompositeOperation = 'source-over';
  }

  function frame(now) {
    requestAnimationFrame(frame);
    const dt = Math.min(0.05, (now - lastNow) / 1000);
    lastNow = now;

    if (preview) {
      const elapsed = (now - preview.t0) / 1000;
      positionBeats =
        (preview.baseBeats + elapsed * (preview.bpm / 60)) % preview.duration;
      waiting.clear();
      for (let i = 0; i < notesData.length; i++) {
        const n = notesData[i];
        if (Math.abs(n.start - positionBeats) < 0.28) waiting.add(n.midi | 0);
      }
    }

    syncSoundingAndTurbulence();

    ctx.globalCompositeOperation = 'source-over';
    ctx.fillStyle = '#03050a';
    ctx.fillRect(0, 0, W, H);

    // Subtle lane ticks
    ctx.strokeStyle = 'rgba(255,255,255,0.035)';
    ctx.lineWidth = 1;
    const whiteW = W / WHITE_COUNT;
    ctx.beginPath();
    for (let i = 0; i <= WHITE_COUNT; i += 4) {
      const x = i * whiteW;
      ctx.moveTo(x, 0);
      ctx.lineTo(x, hitY);
    }
    ctx.stroke();

    // No light pillars — bars + keys + light turb only
    drawNotes(now);
    drawParticles(dt);
    drawKeyboard();
  }

  window.Stage3D = {
    ready: false,
    setNotes: setNotes,
    setPosition: function (beats, look) {
      preview = null;
      positionBeats = +beats || 0;
      if (look) lookAhead = +look;
    },
    setHighlights: setHighlights,
    resize: resize,
    playPreview: playPreview,
    stopPreview: stopPreview,
  };

  function onResize() {
    resize(canvas.clientWidth || window.innerWidth, canvas.clientHeight || window.innerHeight);
  }
  window.addEventListener('resize', onResize);
  onResize();
  ensureGlow();
  requestAnimationFrame(frame);
  window.Stage3D.ready = true;
  post({ type: 'ready' });
})();
