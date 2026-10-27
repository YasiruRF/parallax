-- parallax: Hyprland 0.56 config. Values mirror preview/tokens.css; change them in both places.
local P = os.getenv("PARALLAX_PREFIX") or (os.getenv("HOME") .. "/.local/parallax")
local terminal    = "x-terminal-emulator"
local fileManager = "nautilus"
local browser     = "firefox"
local mod         = "SUPER" -- Super acts as Cmd

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GTK_THEME", "Parallax")

hl.on("hyprland.start", function()
    -- plugins load after the compositor is up; the reload then applies their config below.
    hl.exec_cmd("hyprctl plugin load " .. P .. "/lib/hypr/libhyprbars.so; hyprctl plugin load " .. P .. "/lib/hypr/libparallax-fx.so; hyprctl reload")
    -- one process draws wallpaper, bar, dock, popovers and launcher: no helper daemons, no sleep ordering
    hl.exec_cmd("parallax-shell")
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
        shadow = { enabled = true, range = 40, render_power = 3, color = 0x8c000000, offset = "0 24" },
        -- blur on windows' translucent layers and the bar/dock/menus only (see layer rules); never full-screen
        blur = { enabled = true, size = 10, passes = 2, vibrancy = 0.2, noise = 0.0 },
    },
    animations = { enabled = true },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true, background_color = 0xff0b0b0c },
    input = { kb_layout = "us", follow_mouse = 1, touchpad = { natural_scroll = true } },
    dwindle = { preserve_split = true },
})

-- motion: --ease decelerates, --ease-io leaves. fast .2s, base .4s, slow .6s (speed unit is 100ms)
hl.curve("ease",   { type = "bezier", points = { {0.22, 0.8}, {0.2, 1} } })
hl.curve("easeio", { type = "bezier", points = { {0.4, 0}, {0.2, 1} } })
hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("pop",    { type = "spring", mass = 1, stiffness = 320, dampening = 26 }) -- dock spring values

hl.animation({ leaf = "global",        enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4, spring = "pop", style = "popin 92%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2, bezier = "easeio", style = "popin 92%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "fade",          enabled = true, speed = 2, bezier = "ease" })
hl.animation({ leaf = "border",        enabled = true, speed = 2, bezier = "ease" })
hl.animation({ leaf = "layers",        enabled = true, speed = 4, bezier = "ease" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4, spring = "pop", style = "popin 97%" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2, bezier = "easeio", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 6, bezier = "ease", style = "slide" })

-- every window floats like on macOS; the shell's Mission Control tiles them for overview
hl.window_rule({ name = "float-all", match = { class = ".*" }, float = true, center = true })
hl.window_rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- blur only on the shell's surfaces
for _, ns in ipairs({ "parallax-bar", "parallax-dock", "parallax-pop", "parallax-launcher", "parallax-mc" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.2 })
end

-- keys (Super = Cmd; Ctrl stays for in-app shortcuts)
local function shell(cmd) return hl.dsp.exec_cmd("qs -c parallax ipc call " .. cmd) end
hl.bind(mod .. " + Return",        hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + E",             hl.dsp.exec_cmd(fileManager))
hl.bind(mod .. " + B",             hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + Q",             hl.dsp.window.close())
hl.bind(mod .. " + W",             hl.dsp.window.close())
hl.bind(mod .. " + F",             hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + SHIFT + Q",     shell("shell logout"))
hl.bind(mod .. " + CTRL + Q",      hl.dsp.exec_cmd("parallax-lock"))
hl.bind(mod .. " + space",         shell("launcher spotlight"))
hl.bind(mod .. " + L",             shell("launcher launchpad"))
hl.bind(mod .. " + M",             shell("mc toggle"))
hl.bind(mod .. " + up",            shell("mc toggle"))
hl.bind(mod .. " + H",             shell("genie minimize"))
hl.bind(mod .. " + SHIFT + G",     shell("genie toggleEffect"))
hl.bind(mod .. " + bracketleft",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + bracketright",  hl.dsp.focus({ workspace = "e+1" }))
hl.bind("CTRL + ALT + left",       hl.dsp.focus({ workspace = "e-1" }))
hl.bind("CTRL + ALT + right",      hl.dsp.focus({ workspace = "e+1" }))
-- Ctrl stays free for in-app shortcuts (browser tabs, editors), so desktops live on Super
for i = 1, 4 do
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = { finish = function() hl.exec_cmd("qs -c parallax ipc call mc toggle") end } })

hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                 { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                             { locked = true })

-- window title bars (hyprbars): 38px bar, traffic lights on the left, centred title. Only configured once the plugin is loaded.
if hl.plugin and hl.plugin.hyprbars then
    hl.config({
        plugin = { hyprbars = {
            bar_height = 38, bar_color = 0xff151517, col = { text = 0xffecece9 },
            bar_text_font = "Geist", bar_text_size = 13, bar_text_weight = "semibold", bar_text_align = "center",
            bar_buttons_alignment = "left", bar_padding = 14, bar_button_padding = 8,
            bar_part_of_window = true, bar_precedence_over_border = true,
            inactive_button_color = 0xff3a3a3d, icon_on_hover = true,
            on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
        } },
    })
    local dark = "rgba(00000099)"
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(ff5f57)", fg_color = dark, size = 12, icon = "×", action = "hyprctl dispatch 'hl.dsp.window.close()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(febc2e)", fg_color = dark, size = 12, icon = "−", action = "hyprctl parallax minimize active" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(28c840)", fg_color = dark, size = 12, icon = "+",
        action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']] })
end
