/* shake to find the pointer.

   A quick back-and-forth movement briefly enlarges the pointer, then it settles back (like macOS).
   A web page cannot scale the real cursor, so while the effect is active a stand-in arrow is drawn at the pointer
   and the real one is hidden; on the real desktop this belongs to the compositor.

   Detection is conservative so ordinary movement never triggers it:
   - at least 3 direction reversals along one axis, each stroke at least 40 px, within 500 ms
   - at least 650 px of travel in that window
   - ignored while any mouse button is held (dragging windows, sliders)
   Cost: one throttled pass over <= ~60 samples per pointer event; the spring loop runs only while the pointer is enlarged. */
const Pointer = (() => {
  const KEY = 'parallax.shake';
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  let enabled = true;
  try { const v = localStorage.getItem(KEY); if (v !== null) enabled = v === '1'; } catch (e) {}

  const el = document.createElement('div');
  el.id = 'locator'; el.setAttribute('aria-hidden', 'true');
  el.innerHTML = '<svg viewBox="0 0 20 28" width="20" height="28"><path d="M2 2v20.5l5.2-4.6 3.4 7.8 3.4-1.5-3.4-7.7 6.6-.4z" fill="#fff" stroke="#0B0B0C" stroke-width="1.5" stroke-linejoin="round"/></svg>';
  document.body.appendChild(el);

  const WINDOW = 500, MIN_STROKE = 40, MIN_REVERSALS = 3, MIN_TRAVEL = 650, MAX_SCALE = 5;
  const K = 240, C = 21;                          // spring: lively, a little overshoot on the way up
  let samples = [], x = 0, y = 0, s = 1, v = 0, target = 1, raf = 0, last = 0, shaking = false, quietSince = 0, lastCheck = 0;

  function detect(now) {
    while (samples.length && now - samples[0].t > WINDOW) samples.shift();
    let best = null;
    for (const axis of ['x', 'y']) {
      let rev = 0, travel = 0, dir = 0, stroke = 0;
      for (let i = 1; i < samples.length; i++) {
        const d = samples[i][axis] - samples[i - 1][axis]; travel += Math.abs(d);
        if (!d) continue; const sgn = Math.sign(d);
        if (sgn === dir || !dir) { stroke += Math.abs(d); dir = sgn; }
        else if (stroke >= MIN_STROKE) { rev++; dir = sgn; stroke = Math.abs(d); }   // a long enough stroke ended: count a reversal
        else { dir = sgn; stroke = Math.abs(d); }                                     // jitter: restart the stroke
      }
      if (rev >= MIN_REVERSALS && travel >= MIN_TRAVEL && (!best || travel > best.travel)) best = { rev, travel };
    }
    return best;
  }

  function frame(now) {
    const dt = Math.min((now - last) / 1000, 0.032); last = now;
    if (now - quietSince > 350) target = 1;                               // no shake for a moment (even with a still pointer): shrink
    v += (-K * (s - target) - C * v) * dt; s += v * dt;
    if (target === 1 && now - quietSince > 350 && Math.abs(s - 1) < 0.02 && Math.abs(v) < 0.05) { stop(); return; }
    el.style.scale = Math.max(s, 0.6);
    raf = requestAnimationFrame(frame);
  }
  function start() {
    if (shaking) return; shaking = true;
    document.documentElement.classList.add('locating'); el.style.translate = `${x}px ${y}px`; el.style.scale = 1; el.classList.add('on');
    last = performance.now(); raf = requestAnimationFrame(frame);
  }
  function stop() {
    cancelAnimationFrame(raf); raf = 0; shaking = false; s = 1; v = 0; target = 1;
    el.classList.remove('on'); document.documentElement.classList.remove('locating'); samples = [];
  }

  addEventListener('pointermove', e => {
    if (!enabled || reduced.matches) return;
    x = e.clientX; y = e.clientY;
    if (shaking) el.style.translate = `${x}px ${y}px`;                      // follows the pointer with no lag
    if (e.buttons) { samples = []; return; }                                // dragging something: never a shake
    const now = performance.now(), p = samples[samples.length - 1];
    if (p && Math.abs(e.clientX - p.x) + Math.abs(e.clientY - p.y) < 2) return;
    samples.push({ t: now, x: e.clientX, y: e.clientY });
    if (now - lastCheck < 40) return; lastCheck = now;                      // throttle the analysis
    const hit = detect(now);
    if (hit) { quietSince = now; target = 1 + (MAX_SCALE - 1) * Math.min(1, (hit.travel - 400) / 1800); start(); }
    else if (shaking && now - quietSince > 350) target = 1;                 // calm again: shrink back
  }, { passive: true });

  function set(on) { enabled = on; if (!on) stop(); try { localStorage.setItem(KEY, on ? '1' : '0'); } catch (e) {} }
  const sw = document.querySelector('[data-sw=shake]'); if (sw) sw.classList.toggle('on', enabled);
  return { set, get enabled() { return enabled; } };
})();
