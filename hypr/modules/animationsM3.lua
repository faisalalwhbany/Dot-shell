-- ================================================================
-- HYPRLAND 0.55+ ANIMATIONS — Material 3 Expressive Style
-- فيصل الوهباني — M3 Expressive Motion Physics
-- ================================================================

hl.config({
    animations = {
        enabled = true,
    },
})


-- ================================================================
-- CURVES — منحنيات الحركة
-- ================================================================

-- M3 Standard Easing — للحركات المتوازنة (دخول وخروج)
-- cubic: (0.2, 0, 0, 1) — انطلاق سريع، توقف ناعم جداً
hl.curve("m3_standard",  { type = "bezier", points = { {0.2,  0},   {0,    1}    } })

-- M3 Decel (Emphasized Decelerate) — للعناصر القادمة إلى الشاشة
-- توقف لطيف مع تسارع مبدئي ملحوظ، يشعر بالوزن والثقة
hl.curve("m3_decel",     { type = "bezier", points = { {0.05, 0.7}, {0.1,  1}    } })

-- M3 Accel (Emphasized Accelerate) — للعناصر المغادرة
-- انطلاق حاد وسريع للخروج، يشعر بالحسم
hl.curve("m3_accel",     { type = "bezier", points = { {0.3,  0},   {0.8,  0.15} } })

-- M3 Spring (via Bezier approximation) — لحركات النوافذ التفاعلية
-- overshoot خفيف يضفي "حيوية" على الحركة
hl.curve("m3_spring",    { type = "bezier", points = { {0.05, 0.9}, {0.1,  1.05} } })

-- M3 Spring Strong — لمساحات العمل، bounce أوضح
hl.curve("m3_spring_ws", { type = "bezier", points = { {0.1,  1.1}, {0.15, 1.05} } })

-- Linear — للبوردر والزوايا المتحركة فقط
hl.curve("liner",        { type = "bezier", points = { {1,    1},   {1,    1}    } })


-- ================================================================
-- WINDOW ANIMATIONS — أنيميشن النوافذ
-- ================================================================

-- النافذة العامة (قاعدة الإرث)
hl.animation({ leaf = "windows",     enabled = true, speed = 5,  bezier = "m3_spring",    style = "slide"  })

-- دخول النافذة — m3_decel: انطلاق ثم توقف ناعم كأنها تستقر في مكانها
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 5,  bezier = "m3_decel",     style = "popin 85%" })

-- خروج النافذة — m3_accel: مغادرة سريعة وحاسمة
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 4,  bezier = "m3_accel",     style = "popin 85%" })

-- تحريك النافذة (سحب/تغيير حجم) — spring للإحساس بالاستجابة الفيزيائية
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5,  bezier = "m3_spring",    style = "slide"  })


-- ================================================================
-- LAYERS — طبقات الـ overlay والقوائم
-- ================================================================

-- دخول الـ layers (مثل روابط quickshell) — decel ناعم
hl.animation({ leaf = "layersIn",    enabled = true, speed = 4,  bezier = "m3_decel",     style = "popin 80%" })

-- خروج الـ layers — accel للمغادرة السريعة
hl.animation({ leaf = "layersOut",   enabled = true, speed = 3,  bezier = "m3_accel",     style = "fade"   })


-- ================================================================
-- FADE ANIMATIONS — تلاشي
-- ================================================================

-- الـ fade العام — standard لأنه يستخدم في الانتقالات الهادئة
hl.animation({ leaf = "fade",        enabled = true, speed = 8,  bezier = "m3_standard"               })

-- تلاشي النافذة عند الفتح
hl.animation({ leaf = "fadeIn",      enabled = true, speed = 7,  bezier = "m3_decel"                  })

-- تلاشي النافذة عند الإغلاق
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 6,  bezier = "m3_accel"                  })

-- تلاشي الـ layers
hl.animation({ leaf = "fadeLayers",  enabled = true, speed = 6,  bezier = "m3_standard"               })


-- ================================================================
-- BORDER ANIMATIONS — البوردر
-- ================================================================

-- تغيير لون البوردر — linear كما هو، لأنه مجرد انتقال لوني
hl.animation({ leaf = "border",      enabled = true, speed = 2,  bezier = "liner"                     })

-- زاوية التدرج — loop بسرعة معتدلة (once أو loop حسب التفضيل)
-- تحذير: loop يستهلك GPU باستمرار
hl.animation({ leaf = "borderangle", enabled = true, speed = 20, bezier = "liner",        style = "once"   })


-- ================================================================
-- WORKSPACE ANIMATIONS — مساحات العمل
-- ================================================================

-- الانتقال بين مساحات العمل — spring_ws للإحساس بالزخم والطاقة
hl.animation({ leaf = "workspaces",  enabled = true, speed = 6,  bezier = "m3_spring_ws", style = "slide"  })

-- دخول مساحة العمل
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 6,  bezier = "m3_decel",   style = "slide"  })

-- خروج مساحة العمل
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 5,  bezier = "m3_accel",   style = "slide"  })


-- ================================================================
-- SPECIAL WORKSPACE (Scratchpad) — مساحة العمل الخاصة
-- ================================================================

hl.animation({ leaf = "specialWorkspace",    enabled = true, speed = 5, bezier = "m3_spring",  style = "slide"  })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 5, bezier = "m3_decel",   style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4, bezier = "m3_accel",   style = "slidevert" })