-- Animation preset: minimal (docs/DESIGN-LOCK.md §3).
hl.config({ animations = { enabled = true } })
hl.curve("minimal_ease", { type = "bezier", points = { {0.2, 0.75}, {0.25, 1.0} } })
hl.curve("minimal_spring", { type = "bezier", points = { {0.2, 0.8}, {0.3, 1.0} } })

hl.animation({ leaf = "windows", enabled = true, speed = 1.2, bezier = "minimal_spring", style = "popin 95%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 0.8, bezier = "minimal_ease" })
hl.animation({ leaf = "layers", enabled = true, speed = 1.2, bezier = "minimal_ease", style = "fade" })
hl.animation({ leaf = "fade", enabled = true, speed = 1.2, bezier = "minimal_ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.6, bezier = "minimal_ease", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 1.8, bezier = "minimal_ease" })
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 1.2, bezier = "minimal_ease" })