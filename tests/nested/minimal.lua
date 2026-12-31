-- Disposable nested-session safety probe (Phase 4).
hl.config({
  xwayland = { enabled = false },
  misc = { disable_hyprland_logo = true, disable_autoreload = true },
})
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })