-- Automatic game/video window rules from plan.md §9. These apply regardless of
-- the manual game-mode toggle; manual mode additionally strips desktop effects
-- and hides bars via the state renderer (Phase 5) and surface hooks (Phase 6/7).
hl.config({
  general = { allow_tearing = true },
  misc = { vrr = 3 }, -- fullscreen VRR only for game/video content
})
local game_rules = {
  { name = "rice-game-content", match = { content = "game" } },
  { name = "rice-game-steam", match = { class = "^steam_app_.*" } },
  { name = "rice-game-wine-class", match = { class = ".*\\.exe$" } },
  { name = "rice-game-wine-title", match = { title = ".*\\.exe$" } },
  { name = "rice-game-launchers", match = { class = "^(lutris|net\\.lutris\\.Lutris|heroic|gamescope)$" } },
  { name = "rice-game-mpv-vrr", match = { class = "^mpv-vrr$" } },
}
for _, rule in ipairs(game_rules) do
  hl.window_rule({
    name = rule.name,
    match = rule.match,
    immediate = true,
    no_anim = true,
    no_blur = true,
    no_shadow = true,
    rounding = 0,
    border_size = 0,
    opacity = "1.0 override",
  })
end
