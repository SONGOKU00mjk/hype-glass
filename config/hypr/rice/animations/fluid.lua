-- Animation preset: fluid (default; docs/DESIGN-LOCK.md §3).
hl.config({ animations = { enabled = true } })
hl.curve("fluid_ease", { type = "bezier", points = { {0.22, 0.9}, {0.24, 1.0} } })
hl.curve("fluid_spring", { type = "bezier", points = { {0.34, 1.32}, {0.4, 1.0} } })
hl.curve("fluid_spring_physics", { type = "spring", mass = 1, stiffness = 100, damping = 16 })

hl.animation({ leaf = "windows", enabled = true, speed = 2.2, spring = "fluid_spring_physics", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 1.4, bezier = "fluid_ease" })
hl.animation({ leaf = "layers", enabled = true, speed = 2.2, bezier = "fluid_ease", style = "fade" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.2, bezier = "fluid_ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.0, bezier = "fluid_ease", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 3.4, bezier = "fluid_ease" })
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 2.2, bezier = "fluid_ease" })