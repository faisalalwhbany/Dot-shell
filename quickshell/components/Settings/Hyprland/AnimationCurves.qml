//AnimationCurves.qml
// نفس ملفك الأصلي + إضافة وحيدة: دالة updateCurve للتعديل على منحنى موجود
// (بدون حذف أي شيء من منطقك الحالي — فقط أضف الدالة الجديدة في نفس المكان
//  الذي توجد فيه removeCurve، أو استبدل الملف بالكامل بهذا الإصدار)

pragma Singleton
import QtQuick
import qs.Config

QtObject {
    id: root

    // ── منحنيات مبنية داخل Hyprland نفسه (لا تحتاج تعريف bezier) ──────
    readonly property var builtinCurves: ["default", "linear"]

    // ── Material 3 Expressive (رسمية) ─────────────────────────────────
    readonly property var m3ExpressiveCurves: [
        { name: "m3eFastSpatial",    type: "bezier", x1: 0.42, y1: 1.67, x2: 0.21, y2: 0.90 },
        { name: "m3eDefaultSpatial", type: "bezier", x1: 0.38, y1: 1.21, x2: 0.22, y2: 1.00 },
        { name: "m3eSlowSpatial",    type: "bezier", x1: 0.39, y1: 1.29, x2: 0.35, y2: 0.98 },
        { name: "m3eFastEffects",    type: "bezier", x1: 0.31, y1: 0.94, x2: 0.34, y2: 1.00 },
        { name: "m3eDefaultEffects", type: "bezier", x1: 0.34, y1: 0.80, x2: 0.34, y2: 1.00 },
        { name: "m3eSlowEffects",    type: "bezier", x1: 0.34, y1: 0.88, x2: 0.34, y2: 1.00 }
    ]

    // ── نوابض Spring حقيقية ────────────────────────────────────────────
    readonly property var springPresets: [
        { name: "gentleSpring",  type: "spring", mass: 1, stiffness: 120, dampening: 20 },
        { name: "snappySpring",  type: "spring", mass: 1, stiffness: 260, dampening: 22 },
        { name: "bouncySpring",  type: "spring", mass: 1, stiffness: 300, dampening: 10 },
        { name: "stiffSpring",   type: "spring", mass: 1, stiffness: 500, dampening: 40 }
    ]

    // ── مجموعات منحنيات Bezier الجاهزة، مقسّمة حسب الفئة ───────────────
    readonly property var curvePresetGroups: [
        { title: "Material 3 Expressive (رسمي)", items: root.m3ExpressiveCurves },
        { title: "Spring — نوابض حقيقية", items: root.springPresets },
        {
            title: "أساسي",
            items: [
                { name: "linear",        type: "bezier", x1: 0,    y1: 0,    x2: 1,    y2: 1    },
                { name: "almostLinear",  type: "bezier", x1: 0.5,  y1: 0.5,  x2: 0.75, y2: 1.0  },
                { name: "quick",         type: "bezier", x1: 0.15, y1: 0,    x2: 0.1,  y2: 1    },
                { name: "myBezier",      type: "bezier", x1: 0.05, y1: 0.9,  x2: 0.1,  y2: 1.05 }
            ]
        },
        {
            title: "تسارع وتباطؤ (Easing)",
            items: [
                { name: "easeOutQuint",    type: "bezier", x1: 0.23, y1: 1,    x2: 0.32, y2: 1    },
                { name: "easeInOutCubic",  type: "bezier", x1: 0.65, y1: 0.05, x2: 0.36, y2: 1    },
                { name: "easeInOutExpo",   type: "bezier", x1: 0.87, y1: 0,    x2: 0.13, y2: 1    },
                { name: "easeOutExpo",     type: "bezier", x1: 0.16, y1: 1,    x2: 0.3,  y2: 1    },
                { name: "easeInOutCirc",   type: "bezier", x1: 0.85, y1: 0,    x2: 0.15, y2: 1    },
                { name: "easeOutCirc",     type: "bezier", x1: 0,    y1: 0.55, x2: 0.45, y2: 1    }
            ]
        },
        {
            title: "ارتداد وفقاعة (Bounce)",
            items: [
                { name: "overshot",     type: "bezier", x1: 0.05, y1: 0.9,  x2: 0.1,   y2: 1.1  },
                { name: "crazyshot",    type: "bezier", x1: 0.1,  y1: 1.5,  x2: 0.76,  y2: 0.92 },
                { name: "basicBounce",  type: "bezier", x1: 0.68, y1: -0.55,x2: 0.265, y2: 1.55 }
            ]
        },
        {
            title: "ناعم جداً (Smooth)",
            items: [
                { name: "hyprnostretch", type: "bezier", x1: 0.05, y1: 0.9,  x2: 0.1,  y2: 1.0   },
                { name: "smoothOut",     type: "bezier", x1: 0.36, y1: 0,    x2: 0.66, y2: -0.56 },
                { name: "smoothIn",      type: "bezier", x1: 0.25, y1: 1,    x2: 0.5,  y2: 1     },
                { name: "realsmooth",    type: "bezier", x1: 0.28, y1: 0.29, x2: 0.69, y2: 1.08  }
            ]
        },
        {
            title: "Material Design (كلاسيكي)",
            items: [
                { name: "md2",          type: "bezier", x1: 0.4,  y1: 0,    x2: 0.2,  y2: 1    },
                { name: "md3_standard", type: "bezier", x1: 0.2,  y1: 0,    x2: 0,    y2: 1    },
                { name: "md3_accel",    type: "bezier", x1: 0.3,  y1: 0,    x2: 0.8,  y2: 0.15 },
                { name: "softAcDecel",  type: "bezier", x1: 0.26, y1: 0.26, x2: 0.15, y2: 1    }
            ]
        },
        {
            title: "قوائم ونوافذ منبثقة (Menu)",
            items: [
                { name: "menu_decel", type: "bezier", x1: 0.1,  y1: 1,    x2: 0,  y2: 1    },
                { name: "menu_accel", type: "bezier", x1: 0.38, y1: 0.04, x2: 1,  y2: 0.07 }
            ]
        }
    ]

    // ── حالة المستخدم القابلة للحفظ (منحنياته المضافة يدوياً/من القوالب) ─
    property var bezierCurves: []

    // ── تحميل/حفظ من HyprlandConfig ────────────────────────────────────
    function loadCurves() {
        var loaded = []
        try { loaded = JSON.parse(HyprlandConfig.hyprBezierCurvesJson) } catch (e) { loaded = [] }
        var fixed = false
        for (var i = 0; i < loaded.length; i++) {
            if (!loaded[i].type) { loaded[i] = Object.assign({}, loaded[i], { type: "bezier" }); fixed = true }
        }
        root.bezierCurves = loaded
        if (fixed) root.saveCurves()
    }

    function saveCurves() {
        HyprlandConfig.hyprBezierCurvesJson = JSON.stringify(root.bezierCurves)
    }

    // ── استعلامات مساعدة ────────────────────────────────────────────────
    function allCurvePresets() {
        var flat = []
        for (var i = 0; i < root.curvePresetGroups.length; i++)
            flat = flat.concat(root.curvePresetGroups[i].items)
        return flat
    }

    function allCurveNames() {
        var names = root.builtinCurves.slice()
        for (var i = 0; i < root.bezierCurves.length; i++)
            names.push(root.bezierCurves[i].name)
        return names
    }

    function curveTypeOf(name) {
        if (name === "default" || name === "linear") return "bezier"
        for (var i = 0; i < root.bezierCurves.length; i++)
            if (root.bezierCurves[i].name === name) return root.bezierCurves[i].type || "bezier"
        return "bezier"
    }

    // نقاط Bezier (x1,y1,x2,y2,1,1) لأجل easing.bezierCurve في المعاينة
    function resolveCurvePoints(name) {
        if (name === "default") return [0.05, 0.9, 0.1, 1.05, 1, 1]
        if (name === "linear") return [0, 0, 1, 1, 1, 1]
        var all = root.allCurvePresets()
        for (var i = 0; i < all.length; i++)
            if (all[i].name === name && all[i].type !== "spring")
                return [all[i].x1, all[i].y1, all[i].x2, all[i].y2, 1, 1]
        for (var j = 0; j < root.bezierCurves.length; j++)
            if (root.bezierCurves[j].name === name && root.bezierCurves[j].type !== "spring")
                return [root.bezierCurves[j].x1, root.bezierCurves[j].y1, root.bezierCurves[j].x2, root.bezierCurves[j].y2, 1, 1]
        return [0.3, 1.3, 0.3, 1.0, 1, 1]
    }

    // ── تطبيق فعلي على Hyprland عبر hyprctl (controller.hypr) ────────────
    function applyCurve(controller, curve) {
        if (curve.type === "spring") {
            controller.hypr("bezier", curve.name + ",spring," + curve.mass + "," + curve.stiffness + "," + curve.dampening)
        } else {
            controller.hypr("bezier", curve.name + ",bezier," + curve.x1 + "," + curve.y1 + "," + curve.x2 + "," + curve.y2)
        }
    }

    function applyAllCurves(controller) {
        for (var i = 0; i < root.bezierCurves.length; i++)
            root.applyCurve(controller, root.bezierCurves[i])
    }

    function addCurveIfMissing(controller, preset) {
        if (root.bezierCurves.some(function(c) { return c.name === preset.name })) return
        var arr = root.bezierCurves.slice()
        arr.push(preset)
        root.bezierCurves = arr
        root.saveCurves()
        root.applyCurve(controller, preset)
    }

    // ★ جديد: تعديل منحنى موجود في مكانه (يحافظ على ترتيبه في القائمة)
    // يُستخدم من BezierCurveEditor.qml عند سحب نقاط التحكم أو حفظ التعديلات.
    function updateCurve(controller, index, patch) {
        if (index < 0 || index >= root.bezierCurves.length) return
        var arr = root.bezierCurves.slice()
        var merged = Object.assign({}, arr[index], patch)
        arr[index] = merged
        root.bezierCurves = arr
        root.saveCurves()
        if (controller) root.applyCurve(controller, merged)
    }

    // ★ جديد: البحث عن فهرس منحنى بالاسم (مفيد لفتح المحرر من أي مكان)
    function indexOfCurve(name) {
        for (var i = 0; i < root.bezierCurves.length; i++)
            if (root.bezierCurves[i].name === name) return i
        return -1
    }

    function removeCurve(index) {
        if (index < 0 || index >= root.bezierCurves.length) return
        var arr = root.bezierCurves.slice()
        arr.splice(index, 1)
        root.bezierCurves = arr
        root.saveCurves()
    }

    Component.onCompleted: root.loadCurves()
}