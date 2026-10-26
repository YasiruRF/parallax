#!/usr/bin/env python3
"""Repeatable performance check for the browser preview.

  /usr/bin/python3 tools/perf.py [--url URL] [--json out.json] [--browser PATH]

Runs the same scripted interactions every time and reports, per scenario: frame time (p50 / p95 / worst),
frames over 20 ms, and Chrome's own counters (layouts, style recalcs, script and layout time).
Headless Chromium rasterises in software, so absolute numbers are pessimistic; compare runs against each other.
"""
import argparse, glob, json, os, statistics, sys
from playwright.sync_api import sync_playwright

ap = argparse.ArgumentParser()
ap.add_argument('--url', default='http://127.0.0.1:8000/preview/index.html?boot=0')
ap.add_argument('--json'); ap.add_argument('--browser'); ap.add_argument('--only', help='run only scenarios whose name contains this text')
a = ap.parse_args()
browser = a.browser or sorted(glob.glob(os.path.expanduser('~/.cache/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell')))[-1]

RECORD = "window.__f=[];window.__l=performance.now();window.__on=true;(function t(n){if(!window.__on)return;window.__f.push(n-window.__l);window.__l=n;requestAnimationFrame(t)})(performance.now());"
STOP = "window.__on=false; window.__f.slice(2)"

def counters(cdp):
    return {m['name']: m['value'] for m in cdp.send('Performance.getMetrics')['metrics']}

def scenario(pg, cdp, name, fn):
    if a.only and a.only not in name: return None
    pg.evaluate(RECORD); before = counters(cdp); fn(); pg.wait_for_timeout(120)
    frames = pg.evaluate(STOP); after = counters(cdp)
    d = lambda k: after[k] - before[k]
    fs = sorted(frames) or [0]
    return {'scenario': name, 'frames': len(frames), 'p50': round(statistics.median(fs), 1), 'p95': round(fs[int(len(fs) * .95) - 1] if len(fs) > 1 else fs[0], 1),
            'worst': round(fs[-1], 1), 'over20': sum(1 for f in frames if f > 20), 'layouts': int(d('LayoutCount')), 'recalcs': int(d('RecalcStyleCount')),
            'script_ms': round(d('ScriptDuration') * 1000), 'layout_ms': round(d('LayoutDuration') * 1000), 'style_ms': round(d('RecalcStyleDuration') * 1000), 'task_ms': round(d('TaskDuration') * 1000)}

with sync_playwright() as p:
    b = p.chromium.launch(executable_path=browser, args=['--no-sandbox']); ctx = b.new_context(viewport={'width': 1440, 'height': 820})
    pg = ctx.new_page(); cdp = ctx.new_cdp_session(pg); cdp.send('Performance.enable')
    resp = []; pg.on('response', lambda r: resp.append(r))
    pg.goto(a.url); pg.wait_for_timeout(2500)
    sizes = []
    for r in resp:
        try: sizes.append((r.url.split('/')[-1][:40], len(r.body())))
        except Exception: pass
    static = pg.evaluate("""()=>{const all=[...document.querySelectorAll('*')];
      const bf=all.filter(e=>{const s=getComputedStyle(e);return (s.backdropFilter&&s.backdropFilter!=='none')});
      return {nodes:all.length, backdrop_filter:bf.length, backdrop_visible:bf.filter(e=>{const s=getComputedStyle(e);return s.visibility!=='hidden'&&parseFloat(s.opacity)>0}).length,
              heap_mb:(performance.memory?performance.memory.usedJSHeapSize/1048576:0).toFixed(1), running_anims:document.getAnimations().length}}""")
    static['bytes'] = sum(s for _, s in sizes); static['requests'] = len(sizes)
    rows = []
    rows.append(scenario(pg, cdp, 'idle 3s', lambda: pg.wait_for_timeout(3000)))
    def dock():
        for x in list(range(420, 1020, 10)) + list(range(1020, 420, -10)): pg.mouse.move(x, 790)
        pg.mouse.move(700, 300)
    rows.append(scenario(pg, cdp, 'dock sweep', dock))
    def pops():
        for sel in ('[data-pop=pCC]', '#clock', '[data-pop=pBat]', '#todoBtn'):
            pg.click(sel); pg.wait_for_timeout(450)
        pg.keyboard.press('Escape'); pg.wait_for_timeout(400)
    rows.append(scenario(pg, cdp, 'popovers x4', pops))
    def genie():
        pg.click('#w1 .lights i:nth-child(2)'); pg.wait_for_timeout(1000); pg.click('#dock .app:nth-child(2)'); pg.wait_for_timeout(1000)
    rows.append(scenario(pg, cdp, 'genie out+in', genie))
    def mc():
        for _ in range(2): pg.keyboard.press('m'); pg.wait_for_timeout(1000); pg.keyboard.press('m'); pg.wait_for_timeout(1000)
    rows.append(scenario(pg, cdp, 'mission control x2', mc))
    def drag():
        pg.mouse.move(300, 90); pg.mouse.down()
        for i in range(60): pg.mouse.move(300 + i * 6, 90 + i * 3)
        pg.mouse.up()
    rows.append(scenario(pg, cdp, 'window drag', drag))
    def desks():
        pg.mouse.move(700, 600)
        for _ in range(5): pg.mouse.wheel(120, 0); pg.wait_for_timeout(16)
        pg.wait_for_timeout(1000)
    rows.append(scenario(pg, cdp, 'desktop swipe', desks))
    b.close()

print(f"static: {static['nodes']} DOM nodes | {static['bytes']/1024:.0f} KB over {static['requests']} requests | backdrop-filter: {static['backdrop_filter']} total, {static['backdrop_visible']} visible | JS heap {static['heap_mb']} MB | animations at idle: {static['running_anims']}")
print(f"{'scenario':20} {'frames':>6} {'p50':>6} {'p95':>6} {'worst':>6} {'>20ms':>5} {'layout':>6} {'style':>6} {'script':>7} {'lay ms':>6} {'sty ms':>6} {'task ms':>7}")
rows = [r for r in rows if r]
for r in rows:
    print(f"{r['scenario']:20} {r['frames']:6} {r['p50']:6} {r['p95']:6} {r['worst']:6} {r['over20']:5} {r['layouts']:6} {r['recalcs']:6} {r['script_ms']:7} {r['layout_ms']:6} {r['style_ms']:6} {r['task_ms']:7}")
if a.json: json.dump({'static': static, 'rows': rows}, open(a.json, 'w'), indent=1)
