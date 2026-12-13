-- ============================================================
-- Hyprland Animation Config — Material Design 3 Expressive Motion
-- Curves: M3 Expressive spec | Speeds: slower than the original file
-- Source: https://m3.material.io/styles/motion/overview/specs
-- ============================================================

hl.config({
    animations = {
        enabled = true,
    },
})

-- ------------------------------------------------------------
-- SPATIAL curves (position/size changes) -> visible overshoot
-- these are what actually make motion feel "Expressive"
-- ------------------------------------------------------------
hl.curve("m3ExpressiveFastSpatial",    { type = "bezier", points = { { 0.42, 1.67 }, { 0.21, 0.90 } } })
hl.curve("m3ExpressiveSpatial",        { type = "bezier", points = { { 0.38, 1.21 }, { 0.22, 1.00 } } })
hl.curve("m3ExpressiveSlowSpatial",    { type = "bezier", points = { { 0.39, 1.29 }, { 0.35, 0.98 } } })

-- Standard spatial: tiny overshoot, used for continuous/interactive
-- motion (dragging) where a strong bounce every frame would feel off
hl.curve("m3StandardSpatial",          { type = "bezier", points = { { 0.27, 1.06 }, { 0.18, 1.00 } } })

-- ------------------------------------------------------------
-- EFFECTS curves (opacity/dim/blur) -> no overshoot
-- ------------------------------------------------------------
hl.curve("m3EffectsFast",    { type = "bezier", points = { { 0.31, 0.94 }, { 0.34, 1.00 } } })
hl.curve("m3Effects",        { type = "bezier", points = { { 0.34, 0.80 }, { 0.34, 1.00 } } })
hl.curve("m3EffectsSlow",    { type = "bezier", points = { { 0.34, 0.88 }, { 0.34, 1.00 } } })

-- Kept for the special-workspace slide-fade combo animation
hl.curve("specialWorkSwitch", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })

-- ============================================================
-- Animation configs (speeds increased -> slower / more relaxed motion)
-- ============================================================

hl.animation({ leaf = "layersIn",  enabled = true, speed = 7, bezier = "m3ExpressiveSpatial", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 6, bezier = "m3EffectsFast",        style = "slide" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 7, bezier = "m3Effects" })

hl.animation({ leaf = "windowsIn",  enabled = true, speed = 7,   bezier = "m3ExpressiveSpatial" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 4.5, bezier = "m3EffectsFast" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 8, bezier = "m3StandardSpatial" })

hl.animation({ leaf = "workspaces", enabled = true, speed = 7, bezier = "m3ExpressiveSpatial" })

hl.animation({
    leaf    = "specialWorkspace",
    enabled = true,
    speed   = 6,
    bezier  = "specialWorkSwitch",
    style   = "slidefadevert 15%"
})

hl.animation({ leaf = "fade",    enabled = true, speed = 8, bezier = "m3Effects" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 8, bezier = "m3Effects" })
hl.animation({ leaf = "border",  enabled = true, speed = 8, bezier = "m3Effects" })