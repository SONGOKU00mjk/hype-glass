-- Animation preset: showoff (docs/DESIGN-LOCK.md §3).
hl.config({ animations = { enabled = true } })
hl.curve("showoff_ease", { type = "bezier", points = { {0.3, 1.1}, {0.3, 1.0} } })
hl.curve("showoff_spring", { type = "bezier", points = { {0.3, 1.85}, {0.38, 1.0} } })
hl.curve("showoff_spring_physics", { type = "spring", mass = 1, stiffness = 70, damping = 8 })

hl.animation({ leaf = "windows", enabled = true, speed = 3.8, spring = "showoff_spring_physics", style = "popin 80%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.2, bezier = "showoff_ease" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.8, bezier = "showoff_ease", style = "fade" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.8, bezier = "showoff_ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4.8, bezier = "showoff_ease", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 5.6, bezier = "showoff_ease" })
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 3.8, bezier = "showoff_ease" })