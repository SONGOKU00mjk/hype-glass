-- Phase 3 minimal window rules. Glass/gaming rules are finished in Phase 4/5
-- after the plugin gate, using the verified plugin configuration keys.
-- Firefox Picture-in-Picture floats (ported from the niri rice).
hl.window_rule({
  name = "firefox-pip-float",
  match = { class = "^firefox$", title = "^Picture-in-Picture$" },
  float = true,
})