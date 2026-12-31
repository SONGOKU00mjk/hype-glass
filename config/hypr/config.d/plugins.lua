-- Plugin loading for the plugin gate decisions (Phase 4 PASS): ScrollOverview +
-- exactly one active glass plugin chosen from rice/state/glass. Plugin .so files
-- are built from pinned upstream sources outside this repo's config tree; paths
-- default to ~/.local/lib/hypr-rice/ and can be overridden with HYPR_RICE_*_SO.
local function config_dir()
  local dir = os.getenv("HYPR_RICE_CONFIG_DIR")
  if dir and dir ~= "" then return dir end
  return (os.getenv("HOME") or "") .. "/.config/hypr"
end

local function file_exists(path)
  if not path or path == "" then return false end
  local f = io.open(path, "rb")
  if not f then return false end
  f:close()
  return true
end

local function read_state(name)
  local f = io.open(config_dir() .. "/rice/state/" .. name, "r")
  if not f then return nil end
  local value = f:read("*l")
  f:close()
  if not value then return nil end
  value = value:gsub("^%s+", ""):gsub("%s+$", "")
  if value == "" then return nil end
  return value
end

local function plugin_path(env_name, default_name)
  local override = os.getenv(env_name)
  if override and override ~= "" then return override end
  return (os.getenv("HOME") or "") .. "/.local/lib/hypr-rice/" .. default_name
end

-- hl.plugin.load() is a declarative config entry: it must be called on every
-- config load (even if the plugin is already loaded), otherwise Hyprland sees
-- the declared plugin list change and reloads the config in a loop.
local function load_plugin(name, env_name, default_name)
  local path = plugin_path(env_name, default_name)
  if not file_exists(path) then
    print("[hypr-rice] plugin not found (" .. name .. "): " .. path)
    return false
  end
  hl.plugin.load(path)
  return true
end

-- Isolated nested tests keep one plugin loaded at a time via
-- HYPR_RICE_ENABLE_SCROLLOVERVIEW=0; production loads ScrollOverview.
local scroll_loaded = false
if os.getenv("HYPR_RICE_ENABLE_SCROLLOVERVIEW") ~= "0" then
  scroll_loaded = load_plugin("scrolloverview", "HYPR_RICE_SCROLLOVERVIEW_SO", "scrolloverview.so")
end

-- Overview look/behavior: keep the overview readable and quiet (no blur, no
-- cross-monitor drag adoption warning), with spaced workspace cards and soft
-- shadows. The plugin must already be loaded before these options are set.
if scroll_loaded and hl.plugin.scrolloverview then
  hl.config({
    plugin = {
      scrolloverview = {
        gesture_distance = 300,
        scale = 0.5,
        workspace_gap = 96,
        layout = "vertical",
        wallpaper = 2,
        wallpaper_layer = "auto",
        blur = false,
        cross_monitor_drag = false,
        shadow = { enabled = true, range = 50 },
      },
    },
  })
end

local glass = read_state("glass") or "off"
if glass == "hyprglass" then
  load_plugin("hyprglass", "HYPR_RICE_HYPRGLASS_SO", "hyprglass.so")
elseif glass == "hyprliquid" then
  load_plugin("hyprliquid", "HYPR_RICE_HYPRLIQUID_SO", "libhyprliquid.so")
end
