// parallax-fx: genie minimise / restore and shake-to-find pointer for Hyprland.
//
// Control surface (from the shell and the title-bar buttons):
//   hyprctl parallax minimize <address|active>    animate the window into its dock icon, then hide it
//   hyprctl parallax restore  <address>           animate it back out and show it on the current desktop
//   hyprctl parallax icon <class> x y w h         the shell reports each dock icon's rectangle (global, logical px)
//   hyprctl parallax genie on|off                 genie mesh or plain scale
//   hyprctl parallax shake on|off                 shake-to-find pointer
//   hyprctl parallax busy on|off                  launch feedback: the pointer spins ("progress") until the app's first
//                                                 window opens, or for at most 10s (the shell and key binds send "on")
//
// The genie is the preview's algorithm (preview/motion.js): the window snapshot is cut into N strips; the bottom
// is pulled toward the icon first and the top follows, the body bends toward the icon column.
#define WLR_USE_UNSTABLE

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/view/Window.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/state/MonitorState.hpp>
#include <hyprland/src/pointer/cursor/CursorManager.hpp>
#include <hyprland/src/pointer/cursor/CursorShapeOverrideController.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/protocols/XDGShell.hpp>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <deque>
#include <sstream>
#include <unordered_map>

inline HANDLE PHANDLE = nullptr;

using Clock = std::chrono::steady_clock;

namespace {
    constexpr int    N        = 28;    // strips
    constexpr float  LAG      = 0.38F; // how far behind the top follows the bottom
    constexpr double DURATION = 0.72;  // seconds: slow (.6) + .12, like the preview

    bool             g_genie = true;
    bool             g_shake = true;

    struct SAnim {
        std::string                  addr;
        SP<Render::IFramebuffer>     snap;
        CBox                         bb;   // window bounding box, global logical
        CBox                         icon; // target, global logical
        PHLMONITORREF                mon;
        bool                         reverse = false;
        bool                         launch  = false; // a new window growing out of its dock icon (reverse genie, then reveal)
        PHLWINDOWREF                 window;
        Clock::time_point            t0      = Clock::now();
    };

    std::vector<SAnim>                                    g_anims;
    std::unordered_map<std::string, SP<Render::IFramebuffer>> g_snaps; // last snapshot per minimised window
    std::unordered_map<std::string, CBox>                 g_icons;     // by lowercase window class
    std::unordered_map<std::string, CBox>                 g_boxes;     // window rectangle at minimise time

    float clamp01(float x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
    float smooth(float p) { return p * p * (3 - 2 * p); }

    std::string addrOf(PHLWINDOW w) { return std::format("0x{:x}", rc<uintptr_t>(w.get())); }

    PHLWINDOW   findWindow(const std::string& addr) {
        if (addr == "active") {
            for (auto& w : Desktop::windowState()->windows())
                if (w == Desktop::focusState()->window()) return w;
            return nullptr;
        }
        // callers pass the address with or without a 0x prefix (Quickshell reports it bare)
        const std::string want = addr.rfind("0x", 0) == 0 ? addr : "0x" + addr;
        for (auto& w : Desktop::windowState()->windows())
            if (addrOf(w) == want) return w;
        return nullptr;
    }

    void dispatch(const std::string& luaExpr) { HyprlandAPI::invokeHyprctlCommand("dispatch", luaExpr); }

    std::string lower(std::string s) { std::transform(s.begin(), s.end(), s.begin(), ::tolower); return s; }

    CBox iconFor(PHLWINDOW w, PHLMONITOR mon) {
        const auto it = g_icons.find(lower(w->m_class));
        if (it != g_icons.end()) return it->second;
        // fallback: bottom centre of the monitor, where the dock sits
        return CBox{mon->m_position.x + mon->m_size.x / 2 - 26, mon->m_position.y + mon->m_size.y - 62, 52, 52};
    }

    // ---- the pass element that draws one animation frame ----
    class CGeniePass : public IPassElement {
      public:
        CGeniePass(const SAnim& a, float t) : m_a(a), m_t(t) {}
        std::vector<UP<IPassElement>> draw() override {
            const auto mon = m_a.mon.lock();
            if (!mon || !m_a.snap || !m_a.snap->isAllocated()) return {};

            const auto tex = m_a.snap->getTexture();
            if (!tex) return {};

            const float  scale = mon->m_scale;
            const CBox&  R     = m_a.bb;
            const CBox&  I     = m_a.icon;
            const double mw = mon->m_pixelSize.x, mh = mon->m_pixelSize.y;
            // window region inside the monitor-sized snapshot, in UV
            const double u0 = (R.x - mon->m_position.x) * scale / mw, u1 = (R.x + R.w - mon->m_position.x) * scale / mw;
            const double v0 = (R.y - mon->m_position.y) * scale / mh, v1 = (R.y + R.h - mon->m_position.y) * scale / mh;

            const float alpha = m_t < 0.1F ? m_t / 0.1F : 1.F;
            const float ix = I.x + I.w / 2, cx0 = R.x + R.w / 2;

            auto draw1 = [&](const CBox& g, double ua, double va, double ub, double vb) {
                CBox b = g;
                b.translate(-mon->m_position).scale(scale);
                Render::GL::g_pHyprOpenGL->renderTexture(tex, b,
                    {.a = alpha, .allowCustomUV = true, .primarySurfaceUVTopLeft = Vector2D(ua, va), .primarySurfaceUVBottomRight = Vector2D(ub, vb)});
            };

            if (!g_genie) {
                // plain scale: the window shrinks into the icon
                const float e = smooth(m_t);
                CBox        b = {R.x + (I.x - R.x) * e, R.y + (I.y - R.y) * e, R.w + (I.w - R.w) * e, R.h + (I.h - R.h) * e};
                draw1(b, u0, v0, u1, v1);
                return {};
            }

            float y[N + 1], cx[N + 1], wd[N + 1];
            for (int k = 0; k <= N; k++) {
                const float u  = (float)k / N; // 0 = top edge, 1 = bottom edge
                const float e  = smooth(clamp01((m_t - (1 - u) * LAG) / (1 - LAG))); // the bottom is pulled in first
                const float y0 = R.y + u * R.h, yt = I.y + I.h * (0.15F + 0.7F * u);
                y[k]  = y0 + (yt - y0) * e;
                cx[k] = cx0 + (ix - cx0) * std::pow(e, 1.15F);
                wd[k] = R.w + (I.w * 0.8F - R.w) * std::pow(e, 0.85F);
            }
            for (int i = 0; i < N; i++) {
                const float w = std::max(1.F, (wd[i] + wd[i + 1]) / 2), c = (cx[i] + cx[i + 1]) / 2;
                const float h = std::max(y[i + 1] - y[i], 0.01F) + 0.6F;
                draw1(CBox{c - w / 2, y[i], w, h}, u0, v0 + (v1 - v0) * i / N, u1, v0 + (v1 - v0) * (i + 1) / N);
            }
            return {};
        }
        bool                needsLiveBlur() override { return false; }
        bool                needsPrecomputeBlur() override { return false; }
        std::optional<CBox> boundingBox() override {
            const auto mon = m_a.mon.lock();
            if (!mon) return std::nullopt;
            CBox b = m_a.bb;
            b.expand(40);
            return b.translate(-mon->m_position).scale(mon->m_scale);
        }
        const char*      passName() override { return "CGeniePass"; }
        ePassElementType type() override { return EK_CUSTOM; }

      private:
        SAnim m_a;
        float m_t;
    };

    // renderTexture only paints inside the damage region, so every frame of an animation must damage its area
    void damageAnim(const SAnim& a) {
        CBox u = a.bb;
        u.expand(40);
        const double x0 = std::min(u.x, a.icon.x - 40), y0 = std::min(u.y, a.icon.y - 40);
        const double x1 = std::max(u.x + u.w, a.icon.x + a.icon.w + 40), y1 = std::max(u.y + u.h, a.icon.y + a.icon.h + 40);
        g_pHyprRenderer->damageBox(CBox{x0, y0, x1 - x0, y1 - y0});
    }

    void finish(const SAnim& a) {
        damageAnim(a);
        if (a.launch) {
            // reveal the real window where the animation ended
            if (const auto w = a.window.lock()) {
                w->alpha(Desktop::View::WINDOW_ALPHA_LAYOUT)->setValueAndWarp(1.F);
                g_pHyprRenderer->damageWindow(w);
            }
            return;
        }
        if (!a.reverse) return; // minimise: the window was already moved away
        // restore: bring the real window back to the desktop the user is looking at, then focus it
        const auto  mon = Desktop::focusState()->monitor();
        const auto  ws  = mon && mon->m_activeWorkspace ? std::to_string(mon->m_activeWorkspace->m_id) : std::string("1");
        dispatch("hl.dsp.window.move({ workspace = '" + ws + "', follow = false, window = 'address:" + a.addr + "' })");
        dispatch("hl.dsp.focus({ window = 'address:" + a.addr + "' })");
        g_snaps.erase(a.addr);
    }

    void onRenderStage(eRenderStage stage) {
        if (stage != RENDER_POST_WINDOWS || g_anims.empty()) return;
        const auto now = Clock::now();
        for (auto it = g_anims.begin(); it != g_anims.end();) {
            const auto mon = it->mon.lock();
            const auto cur = g_pHyprRenderer->m_renderData.pMonitor.lock();
            if (!mon) { it = g_anims.erase(it); continue; }
            const double p = std::clamp(std::chrono::duration<double>(now - it->t0).count() / DURATION, 0.0, 1.0);
            const double te = p < 0.5 ? 2 * p * p : 1 - std::pow(-2 * p + 2, 2) / 2; // ease in-out
            if (cur == mon)
                g_pHyprRenderer->m_renderPass.add(makeUnique<CGeniePass>(*it, (float)(it->reverse ? 1 - te : te)));
            mon->scheduleFrame(); // keep frames coming while animating
            if (p >= 1.0) {
                SAnim done = *it;
                it         = g_anims.erase(it);
                finish(done);
                continue;
            }
            ++it;
        }
    }

    void startAnim(PHLWINDOW w, bool reverse) {
        const auto mon = w->m_monitor.lock();
        if (!mon) return;
        SAnim a;
        a.addr    = addrOf(w);
        a.mon     = mon;
        a.reverse = reverse;
        a.icon    = iconFor(w, mon);
        if (reverse) {
            const auto it = g_snaps.find(a.addr);
            if (it == g_snaps.end()) return;
            a.snap = it->second;
        } else {
            a.snap = g_pHyprRenderer->makeSnapshotFB(w);
            if (a.snap) g_snaps[a.addr] = a.snap;
        }
        a.bb = w->getFullWindowBoundingBox();
        if (reverse) {
            // the remembered rectangle is where it will reappear
            const auto b = g_boxes.find(a.addr);
            if (b != g_boxes.end()) a.bb = b->second;
        } else
            g_boxes[a.addr] = a.bb;
        if (!a.snap) return;
        g_anims.push_back(a);
    }

    // ---- launch: a new window grows out of its dock icon ----
    struct SPending { PHLWINDOWREF win; Clock::time_point due; };
    std::vector<SPending> g_pending;

    void queueLaunch(PHLWINDOW w) {
        if (!w || (w->m_isX11 && w->isX11OverrideRedirect())) return;
        if (g_icons.find(lower(w->m_class)) == g_icons.end()) return; // only apps that have a dock icon
        g_pending.push_back({w, Clock::now() + std::chrono::milliseconds(70)}); // let the first frame land
    }

    void runPending() {
        const auto now = Clock::now();
        for (auto it = g_pending.begin(); it != g_pending.end();) {
            if (it->due > now) { ++it; continue; }
            const auto w = it->win.lock();
            it           = g_pending.erase(it);
            if (!w || !w->m_isMapped || w->isHidden()) continue;
            const auto mon = w->m_monitor.lock();
            if (!mon) continue;
            w->finishAnimation(); // jump to the final geometry
            w->alpha(Desktop::View::WINDOW_ALPHA_FADE)->setValueAndWarp(1.F); // the snapshot must show the finished window
            SAnim a;
            a.addr    = addrOf(w);
            a.window  = w;
            a.mon     = mon;
            a.reverse = true;
            a.launch  = true;
            a.icon    = iconFor(w, mon);
            a.snap    = g_pHyprRenderer->makeSnapshotFB(w);
            a.bb      = w->getFullWindowBoundingBox();
            if (!a.snap) continue;
            w->alpha(Desktop::View::WINDOW_ALPHA_LAYOUT)->setValueAndWarp(0.F); // hidden while the animation plays
            g_anims.push_back(a);
        }
    }

    // ---- shake to find the pointer ----
    struct SSample { double x, y; Clock::time_point t; };
    std::deque<SSample> g_samples;
    bool                g_enlarged = false;
    Clock::time_point   g_enlargeAt;
    int                 g_baseSize = 24;

    bool detectShake() {
        const auto now = Clock::now();
        while (!g_samples.empty() && now - g_samples.front().t > std::chrono::milliseconds(500)) g_samples.pop_front();
        for (int axis = 0; axis < 2; axis++) {
            int    rev = 0, dir = 0;
            double travel = 0, stroke = 0;
            for (size_t i = 1; i < g_samples.size(); i++) {
                const double d = axis == 0 ? g_samples[i].x - g_samples[i - 1].x : g_samples[i].y - g_samples[i - 1].y;
                travel += std::fabs(d);
                if (d == 0) continue;
                const int sgn = d > 0 ? 1 : -1;
                if (sgn == dir || !dir) { stroke += std::fabs(d); dir = sgn; }
                else if (stroke >= 40) { rev++; dir = sgn; stroke = std::fabs(d); }
                else { dir = sgn; stroke = std::fabs(d); }
            }
            if (rev >= 3 && travel >= 650) return true;
        }
        return false;
    }

    void setCursorSize(int size) {
        const char* theme = getenv("XCURSOR_THEME");
        Pointer::Cursor::mgr()->changeTheme(theme ? theme : "", size);
    }

    void onMouseMove(Vector2D pos, Event::SCallbackInfo&) {
        if (!g_shake) return;
        g_samples.push_back({pos.x, pos.y, Clock::now()});
        if (g_samples.size() > 90) g_samples.pop_front();
        if (g_enlarged) { g_enlargeAt = Clock::now(); return; }
        if (!detectShake()) return;
        g_enlarged = true;
        g_enlargeAt = Clock::now();
        g_samples.clear();
        setCursorSize(g_baseSize * 5);
    }

    // ---- launch feedback: the busy pointer ----
    // lowest override group, so resize edges and drags still show their own cursor while an app loads
    bool              g_busy = false;
    Clock::time_point g_busyUntil;
    void setBusy(bool on) {
        if (on) {
            g_busyUntil = Clock::now() + std::chrono::seconds(10);
            if (g_busy) return;
            g_busy = true;
            Pointer::Cursor::overrideController->setOverride("progress", Pointer::Cursor::CURSOR_OVERRIDE_UNKNOWN);
        } else if (g_busy) {
            g_busy = false;
            Pointer::Cursor::overrideController->unsetOverride(Pointer::Cursor::CURSOR_OVERRIDE_UNKNOWN);
        }
    }

    void runMinimizeRequests();
    void onTick() {
        if (g_busy && Clock::now() > g_busyUntil) setBusy(false);
        runPending();
        runMinimizeRequests();
        for (const auto& a : g_anims) damageAnim(a);
        if (g_enlarged && Clock::now() - g_enlargeAt > std::chrono::milliseconds(650)) {
            g_enlarged = false;
            setCursorSize(g_baseSize); // settles back
        }
    }

    std::string ctl(eHyprCtlOutputFormat, std::string args) {
        std::istringstream in(args);
        std::string        cmd, a;
        in >> cmd >> a;
        if (cmd == "minimize" || cmd == "restore") {
            const auto w = findWindow(a);
            if (!w) return "no such window";
            if (cmd == "minimize") {
                startAnim(w, false);
                dispatch("hl.dsp.window.move({ workspace = 'special:minimized', follow = false, window = 'address:" + addrOf(w) + "' })");
            } else
                startAnim(w, true);
            return "ok";
        }
        if (cmd == "icon") {
            double x, y, w, h;
            in >> x >> y >> w >> h;
            g_icons[lower(a)] = CBox{x, y, w, h};
            return "ok";
        }
        if (cmd == "genie") { g_genie = a != "off"; return "ok"; }
        if (cmd == "shake") { g_shake = a != "off"; return "ok"; }
        if (cmd == "busy") { setBusy(a != "off"); return "ok"; }
        return "usage: parallax minimize|restore <address> | icon <class> x y w h | genie on|off | shake on|off | busy on|off";
    }

    // The yellow traffic light in a GTK header bar sends xdg_toplevel.set_minimized, which Hyprland ignores.
    // Listen for it on every window and run the genie minimise (deferred to the next tick, outside the protocol callback).
    std::unordered_map<std::string, CHyprSignalListener> g_minReq;
    std::vector<PHLWINDOWREF>                             g_minPending;
    void watchMinimize(PHLWINDOW w) {
        if (!w || w->m_isX11 || !w->m_xdgSurface || !w->m_xdgSurface->m_toplevel) return;
        const auto    tl = w->m_xdgSurface->m_toplevel;
        PHLWINDOWREF  ref = w;
        g_minReq[addrOf(w)] = tl->m_events.stateChanged.listen([tl, ref] {
            if (tl->m_state.requestsMinimize.value_or(false)) g_minPending.push_back(ref);
        });
    }
    void runMinimizeRequests() {
        auto list = std::move(g_minPending);
        g_minPending.clear();
        for (auto& r : list) {
            const auto w = r.lock();
            if (!w || !w->m_isMapped || w->isHidden()) continue;
            startAnim(w, false);
            dispatch("hl.dsp.window.move({ workspace = 'special:minimized', follow = false, window = 'address:" + addrOf(w) + "' })");
        }
    }

    SP<SHyprCtlCommand> g_cmd;
    CHyprSignalListener g_stage, g_move, g_tick, g_open, g_close;
}

APICALL EXPORT std::string PLUGIN_API_VERSION() { return HYPRLAND_API_VERSION; }

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;
    if (std::string(__hyprland_api_get_hash()) != __hyprland_api_get_client_hash()) {
        HyprlandAPI::addNotification(PHANDLE, "[parallax-fx] version mismatch: rebuild the plugin against the running Hyprland", CHyprColor{1.0, 0.2, 0.2, 1.0}, 8000);
        throw std::runtime_error("[parallax-fx] version mismatch");
    }
    if (const char* s = getenv("HYPRCURSOR_SIZE")) g_baseSize = std::max(8, atoi(s));

    g_cmd   = HyprlandAPI::registerHyprCtlCommand(PHANDLE, SHyprCtlCommand{"parallax", true, ctl});
    g_stage = Event::bus()->m_events.render.stage.listen([](eRenderStage s) { onRenderStage(s); });
    g_move  = Event::bus()->m_events.input.mouse.move.listen([](Vector2D p, Event::SCallbackInfo& i) { onMouseMove(p, i); });
    g_tick  = Event::bus()->m_events.tick.listen([] { onTick(); });
    g_open  = Event::bus()->m_events.window.openLate.listen([](PHLWINDOW w) { setBusy(false); queueLaunch(w); watchMinimize(w); });
    g_close = Event::bus()->m_events.window.close.listen([](PHLWINDOW w) { // free the snapshot of a window closed while minimised
        const auto a = addrOf(w);
        g_snaps.erase(a);
        g_boxes.erase(a);
        g_minReq.erase(a);
    });
    return {"parallax-fx", "Genie minimise and shake-to-find for parallax", "parallax", "0.1"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_pHyprRenderer->m_renderPass.removeAllOfType("CGeniePass");
    for (auto& a : g_anims)
        if (const auto w = a.window.lock()) w->alpha(Desktop::View::WINDOW_ALPHA_LAYOUT)->setValueAndWarp(1.F);
    g_anims.clear();
    g_snaps.clear();
    g_minReq.clear();
    if (g_enlarged) setCursorSize(g_baseSize);
    setBusy(false);
}
