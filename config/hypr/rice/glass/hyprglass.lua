-- Glass engine: HyprGlass (gate PASS; pinned v1.3.0, upstream 11c0dd6a3f8c).
if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass
  -- Rice glass preset: frosted, refracting surface with a lit edge and specular
  -- sheen. Tint comes from the active palette at 66% alpha so the blurred
  -- background/refraction stays visible through glass surfaces.
  hg.preset("default", {
    blur_strength = 1.8,
    blur_iterations = 3,
    noise_strength = 0.0,
    refraction_strength = 1.4,
    refraction_flow = 0.6,
    refraction_spread = 1.0,
    chromatic_aberration = 0.25,
    fresnel_strength = 0.35,
    fresnel_tint = 0.15,
    specular_strength = 0.5,
    specular_angle = 0.0,
    bevel_strength = 0.4,
    bevel_size = 4.0,
    bevel_tint = 0.4,
    bevel_shadow = 0.25,
    glass_opacity = 1.0,
    edge_thickness = 0.03,
    lens_distortion = 0.2,
    dark = { tint_color = {{glass_tint_0x}}, brightness = 0.95, contrast = 1.0, saturation = 1.25, vibrancy = 0.15, adaptive_dim = 0.15 },
    light = { tint_color = {{glass_tint_0x}}, brightness = 1.05, contrast = 1.0, saturation = 1.1, vibrancy = 0.1, adaptive_boost = 0.2 },
  })
  hg.config({
    default_theme = "{{theme_mode}}",
    default_preset = "default",
    -- Window glass is a whitelist: only foot + floating windows are tagged on.
    enabled = false,
    tint_color = {{glass_tint_0x}},
    layers = { enabled = true, popups = { enabled = true } },
  })
  -- Layer whitelist: waybar capsules + foto popups; mako excluded.
  -- contour + mask_threshold keep glass on each drawn shape (capsules/popup),
  -- not on the low-alpha CSS drop-shadow, which otherwise paints rectangles.
  hg.layer("waybar", {
    preset = "default",
    mask_mode = "contour",
    mask_threshold = 0.08,
    mask_feather = 0.02,
    popups = { enabled = true, preset = "default" },
  })
  hg.layer("foto", {
    preset = "default",
    mask_mode = "contour",
    mask_threshold = 0.08,
    popups = { enabled = true, preset = "default" },
  })
  -- Window whitelist: foot (tiled glass exception) + floating windows only.
  hl.window_rule({ name = "rice-glass-foot", match = { class = "^foot$" }, tag = "+hyprglass_enabled" })
  hl.window_rule({ name = "rice-glass-kitty", match = { class = "^kitty$" }, tag = "+hyprglass_enabled" })
  hl.window_rule({ name = "rice-glass-float", match = { float = true }, tag = "+hyprglass_enabled" })
  -- Auto-off for covering fullscreen and games. A 1 (maximized/full-width) state
  -- is not covering fullscreen, so glass stays on for the Mod+F full-width view.
  hl.window_rule({ name = "rice-glass-fullscreen-off", match = { fullscreen_state_internal = 2 }, tag = "+hyprglass_disabled" })
  hl.window_rule({ name = "rice-glass-fullscreen-max-off", match = { fullscreen_state_internal = 3 }, tag = "+hyprglass_disabled" })
  hl.window_rule({ name = "rice-glass-game-content-off", match = { content = "game" }, tag = "+hyprglass_disabled" })
  hl.window_rule({ name = "rice-glass-game-class-off", match = { class = "^(steam_app_.*|.*\\.exe|lutris|net\\.lutris\\.Lutris|heroic|gamescope)$" }, tag = "+hyprglass_disabled" })
  if __hypr_rice_game_on then
    hg.config({ enabled = false, layers = { enabled = false, popups = { enabled = false } } })
    -- Per-namespace popup settings win over layers.popups; clear them too so
    -- every glass feature reports disabled during game mode.
    hg.layer("waybar", { popups = { enabled = false } })
    hg.layer("foto", { popups = { enabled = false } })
  end
end
