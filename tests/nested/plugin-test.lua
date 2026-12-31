-- Disposable nested plugin-test config (Phase 4). Loads the exact repo
-- config.d modules except startup, plus at most one plugin selected by env.
local root = os.getenv("HYPR_RICE_TEST_ROOT")
local so = os.getenv("HYPR_RICE_PLUGIN_SO")
if not root or root == "" then
  error("HYPR_RICE_TEST_ROOT is required")
end
hl.config({
  xwayland = { enabled = false },
  misc = {
    disable_hyprland_logo = true,
    disable_autoreload = true,
    background_color = "0x4a3aa8",
  },
})
local modules = {
  "monitors", "env", "general", "input", "cursor", "animations",
  "keybinds", "window-rules", "layer-rules",
}
for _, name in ipairs(modules) do
  require(root .. "/config/hypr/config.d/" .. name)
end
-- Test-only rule: keep the smoke-test terminal floating with a distinct app-id.
hl.window_rule({
  name = "test-foot-float",
  match = { class = "hypr-rice-test" },
  float = true,
})
if so and so ~= "" then
  hl.plugin.load(so)
end
if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass
  hg.config({
    default_theme = "dark",
    default_preset = "clear",
    enabled = true,
    skip_opaque_windows = false,
    layers = { enabled = true },
  })
  hg.layer("waybar", { preset = "subtle" })
  hg.layer("foto", { preset = "subtle" })
end
if hl.plugin.hyprliquid then
  hl.config({ plugin = { hyprliquid = { enabled = true } } })
  hl.window_rule({
    name = "test-foot-liquid",
    match = { class = "hypr-rice-test" },
    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:rounding_lua"] = 24,
  })
  hl.layer_rule({
    name = "test-waybar-liquid",
    match = { namespace = "waybar" },
    ["hyprliquid:effect"] = "liquid_glass",
  })
end
if hl.plugin.scrolloverview then
  hl.config({ plugin = { scrolloverview = {
    gesture_distance = 300,
    scale = 0.5,
    workspace_gap = 100,
    layout = "vertical",
    wallpaper = 2,
    wallpaper_layer = "auto",
    blur = false,
    shadow = { enabled = true, range = 50 },
    cross_monitor_drag = false,
  } } })
end