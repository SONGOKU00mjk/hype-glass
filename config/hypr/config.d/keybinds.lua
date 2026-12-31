-- Keybind map from plan.md §8 (Mod = Super). Ported from the niri binds where a
-- documented Hyprland dispatcher exists. Plugin-dependent Mod+O is added only
-- after the Phase 4 ScrollOverview gate passes. No bind callback blocks.
local mod = "SUPER"

-- Focus
hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
hl.bind(mod .. " + J", hl.dsp.focus({ direction = "down" }), { description = "Focus down" })
hl.bind(mod .. " + Left", hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
hl.bind(mod .. " + Right", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
hl.bind(mod .. " + Up", hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
hl.bind(mod .. " + Down", hl.dsp.focus({ direction = "down" }), { description = "Focus down" })

-- Move window
hl.bind(mod .. " + CTRL + H", hl.dsp.window.move({ direction = "left" }), { description = "Move window left" })
hl.bind(mod .. " + CTRL + L", hl.dsp.window.move({ direction = "right" }), { description = "Move window right" })
hl.bind(mod .. " + CTRL + K", hl.dsp.window.move({ direction = "up" }), { description = "Move window up" })
hl.bind(mod .. " + CTRL + J", hl.dsp.window.move({ direction = "down" }), { description = "Move window down" })
hl.bind(mod .. " + CTRL + Left", hl.dsp.window.move({ direction = "left" }), { description = "Move window left" })
hl.bind(mod .. " + CTRL + Right", hl.dsp.window.move({ direction = "right" }), { description = "Move window right" })
hl.bind(mod .. " + CTRL + Up", hl.dsp.window.move({ direction = "up" }), { description = "Move window up" })
hl.bind(mod .. " + CTRL + Down", hl.dsp.window.move({ direction = "down" }), { description = "Move window down" })

-- Workspaces (U / Page_Down = next, I / Page_Up = previous)
hl.bind(mod .. " + U", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind(mod .. " + I", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
hl.bind(mod .. " + Page_Down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind(mod .. " + Page_Up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
for i = 1, 9 do
  hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = tostring(i) }), { description = "Workspace " .. i })
  hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i) }), { description = "Move window to workspace " .. i })
end

-- Overview (ScrollOverview plugin, Phase 4 gate PASS). Bind unconditionally so
-- it is registered even while the declarative plugin load settles; the callback
-- checks the plugin at press time.
hl.bind(mod .. " + O", function()
  if hl.plugin.scrolloverview then
    -- overview() dispatches immediately inside a bind callback and returns nil;
    -- wrapping it in hl.dispatch() raises a Lua runtime-error notification.
    hl.plugin.scrolloverview.overview("toggle")
  end
end, { description = "Toggle overview" })

-- Applications
hl.bind(mod .. " + T", hl.dsp.exec_cmd("foot -c ~/.config/hypr/foot/foot.ini"), { description = "Terminal" })
hl.bind(mod .. " + A", hl.dsp.exec_cmd("foto --config ~/.config/hypr/foto/config.toml"), { description = "Launcher" })
hl.bind(mod .. " + D", hl.dsp.exec_cmd("clip=$(cliphist list | foto --config ~/.config/hypr/foto/config.toml --dmenu); [ -n \"$clip\" ] && printf '%s' \"$clip\" | cliphist decode | wl-copy"), { description = "Clipboard history" })
-- nautilus is not installed on this host; pcmanfm is the existing file manager.
hl.bind(mod .. " + E", hl.dsp.exec_cmd("pcmanfm"), { description = "File manager" })
hl.bind(mod .. " + B", hl.dsp.exec_cmd("firefox"), { description = "Browser" })
hl.bind(mod .. " + G", hl.dsp.exec_cmd("irori"), { description = "Irori" })

-- Window / layout
hl.bind(mod .. " + Q", hl.dsp.window.close(), { description = "Close window" })
hl.bind(mod .. " + R", hl.dsp.layout("colresize +conf"), { description = "Cycle column width preset" })
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }), { description = "Toggle full width" })
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }), { description = "Toggle fullscreen" })
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating" })
hl.bind(mod .. " + W", hl.dsp.group.toggle(), { description = "Toggle tabbed group" })
hl.bind(mod .. " + C", hl.dsp.layout("center"), { description = "Center column" })

-- Screenshots (grim + slurp, saved under ~/Pictures/Screenshots)
local shot_dir = "mkdir -p \"$HOME/Pictures/Screenshots\" && "
local shot_name = "\"$HOME/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png\""
hl.bind("Print", hl.dsp.exec_cmd(shot_dir .. "grim -g \"$(slurp)\" " .. shot_name), { description = "Screenshot region" })
hl.bind("CTRL + Print", hl.dsp.exec_cmd(shot_dir .. "grim " .. shot_name), { description = "Screenshot screen" })
local active_geom = "geom=$(hyprctl activewindow | awk '/^[[:space:]]*at:/{split($2,a,\",\"); x=a[1]; y=a[2]} /size:/{split($2,s,\",\"); w=s[1]; h=s[2]} END{print x\",\"y\" \"w\"x\"h}') && "
hl.bind("ALT + Print", hl.dsp.exec_cmd(active_geom .. shot_dir .. "grim -g \"$geom\" " .. shot_name), { description = "Screenshot window" })

-- Media / brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1+ -l 1.0"), { repeating = true, description = "Volume up" })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1-"), { repeating = true, description = "Volume down" })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { description = "Mute output" })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { description = "Mute microphone" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Play/pause" })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { description = "Stop playback" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { description = "Previous track" })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { description = "Next track" })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { repeating = true, description = "Brightness up" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { repeating = true, description = "Brightness down" })

-- Pickers / hub / gaming (scripts implemented in Phase 5)
hl.bind(mod .. " + SHIFT + T", hl.dsp.exec_cmd("~/.local/bin/hypr-rice menu theme"), { description = "Theme picker" })
hl.bind(mod .. " + SHIFT + A", hl.dsp.exec_cmd("~/.local/bin/hypr-rice menu animation"), { description = "Animation picker" })
hl.bind(mod .. " + SHIFT + X", hl.dsp.exec_cmd("~/.local/bin/hypr-rice menu glass"), { description = "Glass picker" })
hl.bind(mod .. " + SHIFT + space", hl.dsp.exec_cmd("~/.local/bin/hypr-rice menu hub"), { description = "Foto hub" })
hl.bind(mod .. " + SHIFT + G", hl.dsp.exec_cmd("~/.local/bin/hypr-rice game toggle"), { description = "Toggle game mode" })
hl.bind(mod .. " + SHIFT + slash", hl.dsp.exec_cmd("~/.local/bin/hypr-rice-menu cheatsheet"), { description = "Keybind cheat sheet" })

-- Monitors off: guided timer avoids the dpms-in-keybind warning.
hl.bind(mod .. " + SHIFT + P", function()
  hl.timer(function()
    hl.dispatch(hl.dsp.dpms({ action = "disable" }))
  end, { timeout = 500, type = "oneshot" })
end, { description = "Monitors off" })

-- Session: deliberate manual test only; kills the Hyprland session immediately.
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit(), { description = "Exit Hyprland" })
