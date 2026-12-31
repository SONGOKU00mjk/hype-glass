-- Core desktop behavior locked in docs/DESIGN-LOCK.md.
-- Theme colors (borders, shadow, glow) are deliberately NOT set here; Phase 5
-- renders them from rice/state into rice/current/ so there is one state owner.
hl.config({
  general = {
    layout = "scrolling",
    gaps_in = 8,
    gaps_out = 16,
    border_size = 2,
    resize_on_border = true,
    allow_tearing = false,
  },
  decoration = {
    rounding = 14,
    active_opacity = 1.0,
    inactive_opacity = 1.0,
    fullscreen_opacity = 1.0,
    shadow = {
      enabled = true,
      range = 24,
      render_power = 3,
    },
    -- Native blur is off: exactly one glass plugin owns glass (DESIGN-LOCK §4).
    blur = { enabled = false },
    dim_inactive = false,
  },
  scrolling = {
    direction = "right",
    column_width = 0.5,
    focus_fit_method = 1,
    explicit_column_widths = "0.333, 0.5, 0.667, 1.0",
  },
  binds = {
    scroll_event_delay = 150,
  },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    -- Required by Phase 5: render atomically, then reload explicitly.
    disable_autoreload = true,
    vrr = 0,
    key_press_enables_dpms = true,
    mouse_move_enables_dpms = true,
    font_family = "JetBrainsMono Nerd Font",
  },
  animations = {
    enabled = true,
  },
})