.pragma library

// ══════════════════════════════════════════════════════════════════
//  IconShapes.js (Material 3 Edition)
//  مكتبة مستقلة لتوليد نقاط أشكال القناع بتصميم يتوافق مع M3.
// ══════════════════════════════════════════════════════════════════

function polygonPoints(cx, cy, radius, sides, rotationDeg) {
    const pts = []
    for (let i = 0; i < sides; ++i) {
        const angle = (Math.PI / 180) * (rotationDeg + i * (360 / sides))
        pts.push(Qt.point(cx + radius * Math.cos(angle), cy + radius * Math.sin(angle)))
    }
    pts.push(pts[0])
    return pts
}

function circlePoints(cx, cy, radius) {
    return polygonPoints(cx, cy, radius, 60, 0) // زيادة النقاط لنعومة أكبر في M3
}

function ovalPoints(cx, cy, radius) {
    const pts = []
    const rx = radius, ry = radius * 0.72
    for (let i = 0; i <= 60; ++i) {
        const angle = (Math.PI * 2 * i) / 60
        pts.push(Qt.point(cx + rx * Math.cos(angle), cy + ry * Math.sin(angle)))
    }
    return pts
}

// ── شكل السكواركل الأساسي لـ Material 3 (Superellipse) ──
function squirclePoints(cx, cy, radius) {
    const pts = []
    const n = 4.0 // معامل الانحناء الخاص بـ M3 (كلما زاد أصبح أقرب للمربع)
    const steps = 64
    for (let i = 0; i <= steps; ++i) {
        const t = (Math.PI * 2 * i) / steps
        const cosT = Math.cos(t)
        const sinT = Math.sin(t)
        const x = radius * Math.pow(Math.abs(cosT), 2 / n) * Math.sign(cosT)
        const y = radius * Math.pow(Math.abs(sinT), 2 / n) * Math.sign(sinT)
        pts.push(Qt.point(cx + x, cy + y))
    }
    return pts
}

// ── نجوم بتصميم M3 (زوايا ناعمة بدلاً من الحواف الحادة) ──
function starPoints(cx, cy, radius, points, innerRatio, rotationOffset, smoothing = 0.2) {
    const pts = []
    const steps = points * 10 // نحتاج نقاط أكثر لرسم المنحنيات بسلاسة
    for (let i = 0; i <= steps; ++i) {
        const t = (Math.PI * 2 * i) / steps
        // دمج بين شكل النجمة الحاد ومنحنى جيبي لنعومة M3
        const wave = Math.cos(points * t)
        const sharpR = radius * (1 + innerRatio + (1 - innerRatio) * wave) / 2
        const smoothR = radius * (1 - (1 - innerRatio) * 0.5 + (1 - innerRatio) * 0.5 * wave)
        const r = sharpR * (1 - smoothing) + smoothR * smoothing
        
        const angle = t + (Math.PI / 180) * (rotationOffset - 90)
        pts.push(Qt.point(cx + r * Math.cos(angle), cy + r * Math.sin(angle)))
    }
    return pts
}

// ── أشكال الزهور والشمس في M3 (منحنيات عضوية أكثر نعومة) ──
function cookiePoints(cx, cy, radius, bumps, depth, rotationOffset) {
    const pts = []
    const segs = bumps * 12
    for (let i = 0; i <= segs; ++i) {
        const t = (i / segs) * Math.PI * 2
        // استخدام دالة الجيب التمام بشكل أنعم يتوافق مع Material You
        const r = radius * (1 - depth + depth * Math.pow(Math.cos(bumps * t / 2), 2))
        const angle = t + Math.PI / 180 * rotationOffset
        pts.push(Qt.point(cx + r * Math.cos(angle), cy + r * Math.sin(angle)))
    }
    return pts
}

function clusterPoints(cx, cy, radius, lobeCount, sharpness) {
    const pts = []
    const segs = lobeCount * 12
    for (let i = 0; i <= segs; ++i) {
        const t = (i / segs) * Math.PI * 2
        const r = radius * (0.60 + 0.40 * Math.pow(Math.abs(Math.cos(lobeCount * t / 2)), sharpness))
        pts.push(Qt.point(cx + r * Math.cos(t), cy + r * Math.sin(t)))
    }
    return pts
}

function heartPoints(cx, cy, radius) {
    const pts = []
    const segs = 60
    for (let i = 0; i <= segs; ++i) {
        const t = (i / segs) * Math.PI * 2
        const x = 16 * Math.pow(Math.sin(t), 3)
        const y = -(13 * Math.cos(t) - 5 * Math.cos(2 * t) - 2 * Math.cos(3 * t) - Math.cos(4 * t))
        pts.push(Qt.point(cx + (x / 16) * radius, cy + (y / 16) * radius))
    }
    return pts
}

// ── الخرائط والمصفوفات ──

var polygonSidesMap = {
    "triangle": 3,
    "pentagon": 5,
    "hexagon": 6,
    "heptagon": 7,
    "octagon": 8,
    "nonagon": 9,
    "decagon": 10
}

// ملاحظة: تم إزالة squircle من هنا إذا كنت تريد استخدام الشكل الرياضي الدقيق لـ M3 المُضاف بالأعلى.
// إذا كنت تريد إبقاءه كـ Rectangle، اتركه كما كان واستخدم اسم "m3Squircle" في الدالة السفلية.
var rectShapes = ["square", "pill"] 

// ── الدالة المُوحَّدة ──

function shapePoints(shapeName, cx, cy, radius, rotationOffset) {
    switch (shapeName) {
        case "circle": return circlePoints(cx, cy, radius)
        case "squircle": return squirclePoints(cx, cy, radius) // الشكل الجديد الخاص بـ M3
        case "oval": return ovalPoints(cx, cy, radius)
        case "triangle": return polygonPoints(cx, cy, radius, 3, -90)
        case "pentagon": return polygonPoints(cx, cy, radius, 5, -90)
        case "hexagon": return polygonPoints(cx, cy, radius, 6, rotationOffset)
        case "heptagon": return polygonPoints(cx, cy, radius, 7, rotationOffset)
        case "octagon": return polygonPoints(cx, cy, radius, 8, rotationOffset)
        case "nonagon": return polygonPoints(cx, cy, radius, 9, rotationOffset)
        case "decagon": return polygonPoints(cx, cy, radius, 10, rotationOffset)
        
        // أشكال M3 مُحسنة:
        case "sunny": return starPoints(cx, cy, radius, 12, 0.78, rotationOffset, 0.4)
        case "burst": return starPoints(cx, cy, radius, 12, 0.65, rotationOffset, 0.3)
        case "boom": return starPoints(cx, cy, radius, 16, 0.50, rotationOffset, 0.2)
        
        case "cookie4": return cookiePoints(cx, cy, radius, 4, 0.22, rotationOffset)
        case "cookie6": return cookiePoints(cx, cy, radius, 6, 0.18, rotationOffset)
        case "cookie7": return cookiePoints(cx, cy, radius, 7, 0.16, rotationOffset)
        case "cookie9": return cookiePoints(cx, cy, radius, 9, 0.14, rotationOffset)
        case "cookie12": return cookiePoints(cx, cy, radius, 12, 0.1, rotationOffset)
        
        case "clover4": return clusterPoints(cx, cy, radius, 4, 2.5) // نعومة أكثر لـ M3
        case "clover8": return clusterPoints(cx, cy, radius, 8, 2.5)
        case "flower": return clusterPoints(cx, cy, radius, 8, 4.0)
        case "puffy": return clusterPoints(cx, cy, radius, 10, 2.0)
        case "puffyDiamond": return clusterPoints(cx, cy, radius, 4, 1.4)
        
        case "heart": return heartPoints(cx, cy, radius)
        default: return polygonPoints(cx, cy, radius, 6, rotationOffset)
    }
}