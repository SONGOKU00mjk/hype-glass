-- Game mode: on — strip desktop effects; allow tearing/VRR for fullscreen.
hl.config({
  general = {
    allow_tearing = true,
    border_size = 0,
    gaps_in = 0,
    gaps_out = 0,
  },
  decoration = {
    rounding = 0,
    shadow = { enabled = false },
    blur = { enabled = false },
  },
  animations = { enabled = false },
  misc = { vrr = 3 },
})
hl.window_rule({
  name = "rice-game-mode-tearing",
  match = { class = ".*" },
  immediate = true,
  no_anim = true,
  no_blur = true,
  no_shadow = true,
  rounding = 0,
  border_size = 0,
  opacity = "1.0 override",
})
-- Game mode is a hard glass-off state. A global HyprGlass disable still lets
-- windows tagged by hyprglass_enabled whitelist rules draw glass, and HyprGlass
-- force-enables decoration.shadow.enabled while any window is glassed. Disable
-- every window explicitly so the plugin does not resurrect shadows.
hl.window_rule({
  name = "rice-game-mode-glass-off",
  match = { class = ".*" },
  tag = "+hyprglass_disabled",
})
