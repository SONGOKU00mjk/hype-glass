-- Monitor layout from plan.md: DP-1 at 1920x1080@180Hz, with a safe fallback
-- for any other output (including the nested test session's Wayland output).
hl.monitor({
  output = "DP-1",
  mode = "1920x1080@180",
  position = "0x0",
  scale = 1,
  -- Follow misc.vrr (gaming.lua sets fullscreen-only VRR); 0 would override
  -- the global setting and disable VRR even for games.
  vrr = -1,
})
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
