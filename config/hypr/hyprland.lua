-- Hypr Glass Rice — Hyprland 0.57.2 Lua entry point.
-- Repo-only until explicit deployment approval. Parse-test with:
--   Hyprland --config "$PWD/config/hypr/hyprland.lua" --verify-config
-- Modules are required deterministically; each is its own Lua scope.
require("./config.d/monitors")
require("./config.d/env")
require("./config.d/general")
require("./config.d/input")
require("./config.d/cursor")
require("./config.d/plugins")
require("./config.d/animations")
require("./config.d/keybinds")
require("./config.d/window-rules")
require("./config.d/layer-rules")
require("./config.d/gaming")
require("./config.d/startup")