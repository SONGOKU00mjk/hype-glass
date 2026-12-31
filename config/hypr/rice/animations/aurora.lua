-- Animation preset: aurora — silky slidefade workspaces, soft spring windows.
hl.config({ animations = { enabled = true } })
hl.curve("aurora_ease", { type = "bezier", points = { {0.16, 0.84}, {0.24, 1.0} } })
hl.curve("aurora_glide", { type = "bezier", points = { {0.32, 0.72}, {0.0, 1.0} } })
hl.curve("aurora_spring", { type = "spring", mass = 1, stiffness = 160, damping = 14 })

hl.animation({ leaf = "windows", enabled = true, speed = 2.6, spring = "aurora_spring", style = "popin 88%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 1.8, bezier = "aurora_ease" })
hl.animation({ leaf = "layers", enabled = true, speed = 2.2, bezier = "aurora_ease", style = "slide top" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.0, bezier = "aurora_ease" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2, bezier = "aurora_glide", style = "slidefade 20%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.2, bezier = "aurora_glide", style = "slidefadevert 20%" })
hl.animation({ leaf = "border", enabled = true, speed = 4.0, bezier = "aurora_ease" })
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 2.6, bezier = "aurora_ease" })
