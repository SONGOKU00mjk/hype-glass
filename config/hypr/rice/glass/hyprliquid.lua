-- Glass engine: HyprLiquid (gate PASS; pinned v0.3.0, upstream 16abd07344cd).
if hl.plugin.hyprliquid then
  hl.config({ plugin = { hyprliquid = { enabled = true } } })
  -- Layer glass: waybar capsules + foto; mako excluded. waybar has several
  -- separated rounded rectangles, so it needs a VDF map (mode 1, onchange).
  hl.layer_rule({
    name = "rice-liquid-waybar",
    match = { namespace = "waybar" },
    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:corner_radius"] = 18,
    ["hyprliquid:tint_color"] = "{{liquid_tint_rgba}}",
    ["hyprliquid:highlight_style"] = 4,
    ["hyprliquid:glass_dispersion"] = true,
    ["hyprliquid:vdf_map_mode"] = 1,
    ["hyprliquid:vdf_map_update_policy"] = "onchange",
  })
  hl.layer_rule({
    name = "rice-liquid-foto",
    match = { namespace = "foto" },
    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:corner_radius"] = 16,
    ["hyprliquid:tint_color"] = "{{liquid_tint_rgba}}",
    ["hyprliquid:highlight_style"] = 4,
    ["hyprliquid:glass_dispersion"] = true,
  })
  -- Window glass: foot + floating windows only; tiled apps stay opaque.
  hl.window_rule({
    name = "rice-liquid-foot",
    match = { class = "^foot$" },
    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:tint_color"] = "{{liquid_tint_rgba}}",
    ["hyprliquid:highlight_style"] = 4,
    ["hyprliquid:glass_dispersion"] = true,
  })
  hl.window_rule({
    name = "rice-liquid-kitty",
    match = { class = "^kitty$" },
    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:tint_color"] = "{{liquid_tint_rgba}}",
    ["hyprliquid:highlight_style"] = 4,
    ["hyprliquid:glass_dispersion"] = true,
  })
  hl.window_rule({
    name = "rice-liquid-float",
    match = { float = true },
    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:tint_color"] = "{{liquid_tint_rgba}}",
    ["hyprliquid:highlight_style"] = 4,
    ["hyprliquid:glass_dispersion"] = true,
  })
  -- Auto-off for covering fullscreen and games (later rules win). A maximized
  -- full-width window (fullscreen state 1) keeps glass.
  hl.window_rule({
    name = "rice-liquid-fullscreen-off",
    match = { fullscreen_state_internal = 2 },
    ["hyprliquid:effect"] = "none",
  })
  hl.window_rule({
    name = "rice-liquid-fullscreen-max-off",
    match = { fullscreen_state_internal = 3 },
    ["hyprliquid:effect"] = "none",
  })
  hl.window_rule({
    name = "rice-liquid-game-content-off",
    match = { content = "game" },
    ["hyprliquid:effect"] = "none",
  })
  hl.window_rule({
    name = "rice-liquid-game-class-off",
    match = { class = "^(steam_app_.*|.*\\.exe|lutris|net\\.lutris\\.Lutris|heroic|gamescope)$" },
    ["hyprliquid:effect"] = "none",
  })
  if __hypr_rice_game_on then
    hl.config({ plugin = { hyprliquid = { enabled = false } } })
  end
end
