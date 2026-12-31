-- Native blur is off globally (config.d/general.lua). These layer rules document
-- the glass boundary: waybar/foto glass comes only from the selected plugin in
-- Phase 4/5; mako stays solid. Namespaces are re-checked with hyprctl layers.
hl.layer_rule({ match = { namespace = "waybar" }, blur = false })
hl.layer_rule({ match = { namespace = "foto" }, blur = false })
hl.layer_rule({ match = { namespace = "notifications" }, blur = false })