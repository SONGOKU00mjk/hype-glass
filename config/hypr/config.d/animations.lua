-- Dynamic state (theme palette, animation preset, active glass config,
-- game-mode overrides) is rendered from rice/state/ into one atomic file.
-- This module loads that generated file; do not hand-edit rice/current/.
require("./rice/current/state")