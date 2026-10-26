/* parallax motion: a small spatial animation system.

   Rules every preset follows:
   - geometry is read from live rectangles at the moment the transition runs, never cached
   - only transform and opacity are animated
   - every preset can be interrupted: w._fx.cancel() puts the window back in a clean state
   - reduced motion gets a plain fade or an instant change

   Presets
     Motion.launch(win, iconRect)                       window grows out of a dock icon into its own place
     Motion.minimize(win, iconRect, {genie, commit})    window is absorbed by its icon (genie or scale)
     Motion.restore(win, iconRect, {genie, uncommit})   window comes back out of its icon
     Motion.bounce(icon) / Motion.pulse(icon)           small spring feedback on a dock icon
     Motion.spring({stiffness, damping, mass})          damped spring sampled into a CSS linear() easing
*/
const Motion = (() => {
  const reducedMQ = matchMedia('(prefers-reduced-motion: reduce)');
  const ms = name => parseFloat(getComputedStyle(document.documentElement).getPropertyValue(name)) * 1000;
  const rectOf = el => { const r = el.getBoundingClientRect(); return { left: r.left, top: r.top, width: r.width, height: r.height }; };
  const layoutOf = el => ({ left: el.offsetLeft, top: el.offsetTop, width: el.offsetWidth, height: el.offsetHeight });   // ignores transforms
  const clamp01 = x => (x < 0 ? 0 : x > 1 ? 1 : x);
  const smooth = p => p * p * (3 - 2 * p);
  const EASE_OUT = 'cubic-bezier(.22, .8, .2, 1)';   // decelerates: things settle into place
  const EASE_IO = 'cubic-bezier(.4, 0, .2, 1)';

  /* apply a state change without any CSS transition */
  const instant = (el, fn) => { el.classList.add('instant'); fn(); el.offsetWidth; el.classList.remove('instant'); };

  /* damped spring, step response 0 -> 1, sampled at 60 fps into a CSS linear() easing */
  function spring({ stiffness = 300, damping = 26, mass = 1 } = {}) {
    const dt = 1 / 240; let x = 0, v = 0, still = 0; const pts = [0];
    for (let i = 1; i < 120; i++) {
      for (let j = 0; j < 4; j++) { v += ((-stiffness * (x - 1) - damping * v) / mass) * dt; x += v * dt; }
      pts.push(x);
      if (Math.abs(x - 1) < 0.0008 && Math.abs(v) < 0.002) { if (++still > 3) break; } else still = 0;
    }
    pts[pts.length - 1] = 1;
    return { easing: `linear(${pts.map(p => p.toFixed(4)).join(', ')})`, duration: Math.round(pts.length * 1000 / 60) };
  }
  const SPRING_SMALL = spring({ stiffness: 320, damping: 24 });   // light things: slight overshoot
  const supportsLinear = CSS.supports('transition-timing-function', 'linear(0, 1)');
  if (supportsLinear) document.documentElement.style.setProperty('--spring', SPRING_SMALL.easing);

  /* ---------- scale to / from a rectangle (FLIP on the real window) ---------- */
  function finishFx(w, anim, cleanup, after) {
    w._fx = { cancel() { try { anim.cancel(); } catch (e) {} cleanup(); w._fx = null; } };
    return anim.finished.then(() => { if (after) after(); }).catch(() => {}).finally(() => { if (w._fx) { try { anim.cancel(); } catch (e) {} cleanup(); w._fx = null; } });
  }
  function fade(w, from, to, after) {
    const a = w.animate([{ opacity: from }, { opacity: to }], { duration: 140, easing: 'linear', fill: 'forwards' });
    return finishFx(w, a, () => {}, after);
  }

  function launch(w, from) {
    if (reducedMQ.matches) return fade(w, 0, 1);
    const to = layoutOf(w);
    w.classList.add('instant'); w.style.transformOrigin = '0 0';
    const a = w.animate([
      { translate: `${from.left - to.left}px ${from.top - to.top}px`, scale: `${from.width / to.width} ${from.height / to.height}`, opacity: 0 },
      { opacity: 1, offset: 0.3 },
      { translate: '0px 0px', scale: '1 1', opacity: 1 },
    ], { duration: ms('--t-slow') + 40, easing: EASE_OUT });
    return finishFx(w, a, () => { w.style.transformOrigin = ''; w.classList.remove('instant'); });
  }

  function scaleOut(w, to, commit) {      // window contracts toward `to`
    const from = layoutOf(w);
    w.classList.add('instant'); w.style.transformOrigin = '0 0';
    const a = w.animate([
      { translate: '0px 0px', scale: '1 1', opacity: 1 },
      { opacity: 1, offset: 0.65 },
      { translate: `${to.left - from.left}px ${to.top - from.top}px`, scale: `${to.width / from.width} ${to.height / from.height}`, opacity: 0 },
    ], { duration: ms('--t-base') + 80, easing: EASE_IO, fill: 'forwards' });
    return finishFx(w, a, () => { w.style.transformOrigin = ''; w.classList.remove('instant'); }, () => { commit(); });
  }

  /* ---------- genie: the real window is cloned into horizontal strips, each moved along a curve ---------- */
  const N = 28;                                   // strips
  function sanitize(w) {
    const c = w.cloneNode(true);
    c.removeAttribute('id'); c.querySelectorAll('[id]').forEach(n => n.removeAttribute('id'));
    c.classList.remove('closed', 'mini', 'instant', 'enter', 'dragging', 'resizing', 'sizing');
    c.removeAttribute('style'); c.querySelectorAll('.rz').forEach(n => n.remove());
    return c;
  }
  function genie(w, icon, { reverse, commit }) {
    const R = layoutOf(w), bandH = R.height / N, elH = bandH + 0.75;
    const ix = icon.left + icon.width / 2, cx0 = R.left + R.width / 2, LAG = 0.38;
    const tpl = sanitize(w), layer = document.createElement('div'), strips = [];
    layer.className = 'genie-layer';
    for (let i = 0; i < N; i++) {
      const s = document.createElement('div'), c = tpl.cloneNode(true);
      s.className = 'genie-strip';
      s.style.cssText = `left:${R.left}px;top:${R.top + i * bandH}px;width:${R.width}px;height:${elH}px`;
      c.style.cssText = `position:absolute;left:0;top:${-i * bandH}px;width:${R.width}px;height:${R.height}px;margin:0`;
      s.appendChild(c); layer.appendChild(s); strips.push(s);
    }
    const y = new Float32Array(N + 1), cx = new Float32Array(N + 1), wd = new Float32Array(N + 1);
    function frame(tt) {                           // tt: 0 = window in place, 1 = absorbed into the icon
      for (let k = 0; k <= N; k++) {
        const u = k / N;                           // 0 = top edge, 1 = bottom edge
        const e = smooth(clamp01((tt - (1 - u) * LAG) / (1 - LAG)));   // the bottom is pulled in first, the top follows
        const y0 = R.top + u * R.height, yt = icon.top + icon.height * (0.15 + 0.7 * u);
        y[k] = y0 + (yt - y0) * e;
        cx[k] = cx0 + (ix - cx0) * Math.pow(e, 1.15);                  // the body bends toward the icon
        wd[k] = R.width + (icon.width * 0.8 - R.width) * Math.pow(e, 0.85);
      }
      for (let i = 0; i < N; i++) {
        /* each strip is a trapezoid: its top edge is as wide as boundary i, its bottom edge as wide as boundary i+1,
           so neighbouring strips meet exactly and the surface stays continuous (a perspective matrix does the taper) */
        const ht = Math.max(y[i + 1] - y[i], 0.01) + 0.6;
        const s0 = Math.max(wd[i], 1) / R.width, s1 = Math.max(wd[i + 1], 1) / R.width;
        const p = (s0 / s1 - 1) / elH, ay = ht * (1 + p * elH) / elH, k = (cx[i + 1] - cx[i]) * (1 + p * elH) / elH;
        strips[i].style.transform =
          `translate(${cx[i] - cx0}px,${y[i] - (R.top + i * bandH)}px) matrix3d(${s0},0,0,0,${k},${ay},0,${p},0,0,1,0,0,0,0,1)`;
      }
      layer.style.opacity = tt < 0.1 ? tt / 0.1 : 1;               // melts into the icon at the very end
    }
    let raf = 0, cancelled = false;
    const dur = ms('--t-slow') + 120;
    return new Promise(resolve => {
      const cleanup = () => { cancelAnimationFrame(raf); layer.remove(); w.style.visibility = ''; };
      w._fx = { cancel() { cancelled = true; cleanup(); w._fx = null; resolve(); } };
      frame(reverse ? 1 : 0);
      document.body.appendChild(layer);
      if (!reverse) w.style.visibility = 'hidden';                 // the clones stand in for the real window
      const t0 = performance.now();
      (function step(now) {
        if (cancelled) return;
        const t = clamp01((now - t0) / dur), te = t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
        frame(reverse ? 1 - te : te);
        if (t < 1) { raf = requestAnimationFrame(step); return; }
        commit(); cleanup(); w._fx = null; resolve();              // swap clones for the real window in the same task
      })(t0);
    });
  }

  /* ---------- presets used by the window manager ---------- */
  function minimize(w, icon, { genie: useGenie, commit }) {
    const to = rectOf(icon);
    if (reducedMQ.matches) { commit(); return Promise.resolve(); }
    return useGenie ? genie(w, to, { reverse: false, commit }) : scaleOut(w, to, commit);
  }
  function restore(w, icon, { genie: useGenie, uncommit }) {
    const from = rectOf(icon);
    if (reducedMQ.matches) { uncommit(); return fade(w, 0, 1); }
    if (useGenie) return genie(w, from, { reverse: true, commit: uncommit });
    uncommit(); return launch(w, from);
  }

  function bounce(el) {            // launch feedback on a dock icon: up fast, back with a restrained spring
    const t = el.querySelector('.tile'); if (!t || reducedMQ.matches) return;
    t.animate([{ translate: '0 0' }, { translate: '0 -22px', offset: 0.4, easing: EASE_OUT }, { translate: '0 0', easing: SPRING_SMALL.easing }], { duration: 760 });
  }
  function pulse(el) {             // an icon has just absorbed a window
    const t = el.querySelector('.tile'); if (!t || reducedMQ.matches) return;
    t.animate([{ scale: '1' }, { scale: '1.18', offset: 0.28, easing: EASE_OUT }, { scale: '1', easing: SPRING_SMALL.easing }], { duration: 620 });
  }

  return { spring, rectOf, layoutOf, instant, launch, minimize, restore, bounce, pulse, ms, reduced: () => reducedMQ.matches };
})();
