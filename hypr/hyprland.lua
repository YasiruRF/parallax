-- parallax: Hyprland 0.56 config. Values mirror preview/tokens.css; change them in both places.
-- Keys follow Windows (see the "keys" section). Title bars are the apps' own (GTK header bars with traffic lights on the left).
local P = os.getenv("PARALLAX_PREFIX") or (os.getenv("HOME") .. "/.local/parallax")
local terminal    = "x-terminal-emulator"
local fileManager = "nautilus"

-- 1.25 matches the GNOME session on this laptop (~/.config/monitors.xml): 1920x1080 panels, 1536x864 logical
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.25 })

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland:GNOME")   -- see bin/parallax-session
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GTK_THEME", "Parallax")

hl.on("hyprland.start", function()
    -- the genie plugin loads after the compositor is up
    hl.exec_cmd("hyprctl plugin load " .. P .. "/lib/hypr/libparallax-fx.so")
    -- one process draws wallpaper, bar, dock, popovers, launcher and the window switcher
    hl.exec_cmd("parallax-shell")
    -- polkit agent, keyring, and XDG autostart entries (Hyprland runs none by itself)
    hl.exec_cmd("parallax-autostart")
end)

hl.config({
    general = {
        gaps_in = 8, gaps_out = 14, border_size = 1,
        col = { active_border = "rgba(ffffff47)", inactive_border = "rgba(ffffff1f)" },
        layout = "dwindle", resize_on_border = true, extend_border_grab_area = 12, hover_icon_on_border = true,
    },
    decoration = {
        rounding = 18, rounding_power = 4,
        active_opacity = 1.0, inactive_opacity = 1.0,
        -- one modest shadow: large ranges are the most expensive thing per window on the iGPU
        shadow = { enabled = true, range = 22, render_power = 3, color = 0x66000000, color_inactive = 0x40000000, offset = "0 10" },
        -- blur only reaches the bar, dock and popover cards (layer rules below). Windows are opaque, so nothing else pays for it.
        blur = { enabled = true, size = 8, passes = 2, vibrancy = 0.2, noise = 0.0, new_optimizations = true, xray = true, popups = false },
    },
    animations = { enabled = true },
    misc = {
        force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true, background_color = 0xff0b0b0c,
        focus_on_activate = true,            -- apps asking for focus (opening a link, a second instance) come to the front
        animate_manual_resizes = false, animate_mouse_windowdragging = false,
        -- hyprland-guiutils (hyprland-dialog) is not built; without it Hyprland only skips its "app not responding" prompt
        disable_hyprland_guiutils_check = true,
        disable_xdg_env_checks = true,       -- XDG_CURRENT_DESKTOP is Hyprland:GNOME on purpose (bin/parallax-session)
    },
    render = { direct_scanout = 1 },         -- fullscreen games and video skip composition
    debug = { disable_logs = true },
    input = { kb_layout = "us", follow_mouse = 1, float_switch_override_focus = 0, touchpad = { natural_scroll = true } },
    dwindle = { preserve_split = true },
    binds = { allow_workspace_cycles = true },
})

-- motion: --ease decelerates, --ease-io leaves. fast .2s, base .4s, slow .6s (speed unit is 100ms)
hl.curve("ease",   { type = "bezier", points = { {0.22, 0.8}, {0.2, 1} } })
hl.curve("easeio", { type = "bezier", points = { {0.4, 0}, {0.2, 1} } })

-- the preview's window motion: open = fade + scale .96 over --t-base (.win.enter), close = fade + scale .94 over --t-base,
-- resize/move over --t-base, desktops slide over --t-slow; hover/focus colours over --t-fast
hl.animation({ leaf = "global",        enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4, bezier = "ease", style = "popin 96%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 4, bezier = "ease", style = "popin 94%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "fade",          enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "border",        enabled = true, speed = 2, bezier = "ease" })
hl.animation({ leaf = "layers",        enabled = true, speed = 4, bezier = "ease", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 6, bezier = "ease", style = "slide" })

-- every window floats and stacks like on Windows/macOS; clicking one brings it to the front
hl.window_rule({ name = "float-all", match = { class = ".*" }, float = true, center = true })

-- blur (CSS backdrop-filter) on the shell's glass: bar, dock, popovers, and the launcher's dim while it is open.
-- ignore_alpha 0.6 keeps the soft shadows around cards (alpha < .55) out of the blur, so only the glass itself pays for it.
-- Mission Control is a plain dim with no blur, as in the preview.
for _, ns in ipairs({ "parallax-bar", "parallax-dock", "parallax-pop" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.6 })
end
hl.layer_rule({ name = "blur-launcher", match = { namespace = "^parallax-launcher$" }, blur = true, ignore_alpha = 0.2 })
-- Mission Control's dim sits under the bar and dock, like the preview (#mc is z 5, bar 50, dock 40). Higher order = further back.
hl.layer_rule({ name = "order-mc", match = { namespace = "^parallax-mc$" }, order = 10 })
-- the shell animates its own surfaces exactly like the preview, so the compositor does not add a second animation
for _, ns in ipairs({ "parallax-bar", "parallax-dock", "parallax-pop", "parallax-launcher", "parallax-mc", "parallax-splash", "parallax-wallpaper" }) do
    hl.layer_rule({ name = "noanim-" .. ns, match = { namespace = "^" .. ns .. "$" }, no_anim = true })
end

-- ---------- keys: Ubuntu 24.04 (GNOME) defaults ----------
-- Shell actions go through Hyprland global shortcuts: instant, no process started per key press.
local function shell(name) return hl.dsp.global("quickshell:" .. name) end

-- Tapping Super alone opens the overview (Activities = Mission Control; type to search). Any Super combo, or a Super+drag,
-- marks the press as used, so letting go of Super then does nothing.
local superUsed = false
local superAt = nil
hl.bind("Super_L", function() superUsed = false; superAt = hl.get_cursor_pos() end, { non_consuming = true })
local function super(keys, action, opts)
    hl.bind("SUPER + " .. keys, function() superUsed = true; hl.dispatch(action) end, opts)
end
local function superFn(keys, fn, opts)
    hl.bind("SUPER + " .. keys, function() superUsed = true; fn() end, opts)
end
hl.bind("SUPER + Super_L", function()
    local p = hl.get_cursor_pos()
    local dragged = superAt and p and (math.abs(p.x - superAt.x) + math.abs(p.y - superAt.y)) > 6
    if not superUsed and not dragged then hl.dispatch(shell("taskview")) end
    superUsed = false
end, { release = true })

-- tiling as in GNOME: Super+Left/Right halves, Super+Up maximise, Super+Down restore. The size before snapping is kept per window.
local saved = {}
local function area(m)
    local s, r = m.scale or 1, m.reserved or {}
    local x, y = m.x + (r.left or 0), m.y + (r.top or 0)
    return x, y, m.width / s - (r.left or 0) - (r.right or 0), m.height / s - (r.top or 0) - (r.bottom or 0)
end
local function place(w, x, y, ww, hh)
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(ww), y = math.floor(hh), window = "address:" .. w.address }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y), window = "address:" .. w.address }))
end
local function snap(where)
    local w = hl.get_active_window()
    if not w or not w.monitor then return end
    if w.fullscreen ~= 0 then hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" })) end
    if not saved[w.address] then saved[w.address] = { w.at.x, w.at.y, w.size.x, w.size.y } end
    local g = 8
    local x, y, aw, ah = area(w.monitor)
    if where == "left" then place(w, x + g, y + g, aw / 2 - g * 1.5, ah - g * 2)
    else place(w, x + aw / 2 + g / 2, y + g, aw / 2 - g * 1.5, ah - g * 2) end
end
local function restoreOrMinimize()
    local w = hl.get_active_window()
    if not w then return end
    if w.fullscreen ~= 0 then hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" })); return end
    local s = saved[w.address]
    if s then saved[w.address] = nil; place(w, s[1], s[2], s[3], s[4]) end
end
local function maximize()
    local w = hl.get_active_window()
    if w and w.fullscreen == 0 then hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set" })) end
end

-- Hide all windows (Super+D, as on Ubuntu): park this desktop's windows on a hidden workspace; pressing it again brings them back
local parked = {}
local function showDesktop()
    local ws = hl.get_active_workspace()
    if not ws then return end
    if parked[ws.id] then
        for _, a in ipairs(parked[ws.id]) do hl.dispatch(hl.dsp.window.move({ workspace = ws.id, follow = false, window = "address:" .. a })) end
        parked[ws.id] = nil
        return
    end
    local list = {}
    for _, w in ipairs(hl.get_windows()) do
        if w.workspace and w.workspace.id == ws.id and w.mapped then table.insert(list, w.address) end
    end
    for _, a in ipairs(list) do hl.dispatch(hl.dsp.window.move({ workspace = "special:desktop", follow = false, window = "address:" .. a })) end
    if #list > 0 then parked[ws.id] = list end
end

super("A",           shell("start"))                            -- Show Applications (Launchpad)
super("S",           shell("quicksettings"))                    -- Quick Settings (Control Center)
super("V",           shell("notifications"))                    -- notification list + calendar
super("M",           shell("notifications"))
super("E",           hl.dsp.exec_cmd(fileManager))              -- Home folder
super("L",           hl.dsp.exec_cmd("parallax-lock"))          -- Lock screen
superFn("D",         showDesktop)                               -- Hide all normal windows
superFn("H",         function() local w = hl.get_active_window(); if w then hl.exec_cmd("hyprctl parallax minimize " .. w.address) end end)
superFn("Left",      function() snap("left") end)               -- View split on left / right
superFn("Right",     function() snap("right") end)
superFn("Up",        maximize)                                  -- Maximise
superFn("Down",      restoreOrMinimize)                         -- Restore
super("Tab",         shell("switchNext"))                       -- Switch applications
super("SHIFT + Tab", shell("switchPrev"))
hl.bind("SUPER + Super_L", shell("switchCommit"), { release = true, non_consuming = true })
super("SHIFT + Left",  hl.dsp.window.move({ monitor = "l" }))   -- Move window one monitor left / right
super("SHIFT + Right", hl.dsp.window.move({ monitor = "r" }))
super("Page_Up",       hl.dsp.focus({ workspace = "r-1" }))      -- Switch to workspace left / right
super("Page_Down",     hl.dsp.focus({ workspace = "r+1" }))
super("Home",          hl.dsp.focus({ workspace = 1 }))
super("End",           hl.dsp.focus({ workspace = 4 }))
super("SHIFT + Page_Up",   hl.dsp.window.move({ workspace = "r-1" }))   -- Move window one workspace left / right
super("SHIFT + Page_Down", hl.dsp.window.move({ workspace = "r+1" }))
for i = 1, 9 do super(tostring(i), shell("dock" .. i)) end      -- Super+N: the Nth app in the dock (Ubuntu Dock)
for i = 1, 4 do super("SHIFT + " .. i, hl.dsp.window.move({ workspace = i })) end

hl.bind("CTRL + ALT + Left",          hl.dsp.focus({ workspace = "r-1" }))
hl.bind("CTRL + ALT + Right",         hl.dsp.focus({ workspace = "r+1" }))
hl.bind("CTRL + ALT + SHIFT + Left",  hl.dsp.window.move({ workspace = "r-1" }))
hl.bind("CTRL + ALT + SHIFT + Right", hl.dsp.window.move({ workspace = "r+1" }))
hl.bind("ALT + F4",            hl.dsp.window.close())           -- Close window
hl.bind("ALT + F10",           hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind("ALT + F2",            shell("spotlight"))              -- Run a command
hl.bind("ALT + Tab",           shell("switchNext"))             -- Switch applications
hl.bind("ALT + SHIFT + Tab",   shell("switchPrev"))
hl.bind("ALT + Alt_L",         shell("switchCommit"), { release = true, non_consuming = true })
hl.bind("ALT + Escape",        shell("switchCancel"))
hl.bind("CTRL + ALT + Delete", shell("power"))                  -- Log out / power options
hl.bind("CTRL + ALT + T",      hl.dsp.exec_cmd(terminal))       -- Terminal
-- screenshots: Print = region to clipboard + ~/Pictures/Screenshots, Shift+Print = whole screen, Alt+Print = active window
hl.bind("Print",               hl.dsp.exec_cmd("parallax-shot region"))
hl.bind("SHIFT + Print",       hl.dsp.exec_cmd("parallax-shot screen"))
hl.bind("ALT + Print",         hl.dsp.exec_cmd("parallax-shot window"))
-- windows: Super + drag moves, Super + right-drag resizes (GNOME's mouse-button modifier)
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = { finish = function() hl.dispatch(shell("taskview")) end } })

hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                 { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                             { locked = true })
