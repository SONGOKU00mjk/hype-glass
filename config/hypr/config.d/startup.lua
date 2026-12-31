-- Startup uses explicit config paths from plan.md. HYPR_RICE_NO_STARTUP=1 is a
-- documented test seam so a disposable nested session cannot launch bars, mako,
-- cliphist watchers, or wallpapers over the user's active niri session.
if os.getenv("HYPR_RICE_NO_STARTUP") == "1" then
  return
end
hl.on("hyprland.start", function()
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  hl.exec_cmd("waybar -c ~/.config/hypr/waybar/config.jsonc -s ~/.config/hypr/waybar/style.css")
  hl.exec_cmd("mako -c ~/.config/hypr/mako/config")
  hl.exec_cmd("~/.local/bin/hypr-rice wallpaper restore")
end)