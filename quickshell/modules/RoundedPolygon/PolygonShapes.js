.pragma library

// ══════════════════════════════════════════════════════════════════
//  PolygonShapes.js
//  ملحق مستقل لا يعدّل material-shapes.js إطلاقًا. يضيف مضلعات منتظمة
//  إضافية (سداسي حتى عشاري) باستخدام نفس كلاس RoundedPolygon المُصدَّر
//  من مكتبة material-shapes.js الأصلية، عبر .import قياسي.
// ══════════════════════════════════════════════════════════════════

.import "material-shapes.js" as MaterialShapes
.import "shapes/rounded-polygon.js" as RoundedPolygon
.import "shapes/corner-rounding.js" as CornerRounding
.import "geometry/offset.js" as Offset
.import "graphics/matrix.js" as Matrix

var _hexagon = null
var _heptagon = null
var _octagon = null
var _nonagon = null
var _decagon = null

var cornerRound10 = new CornerRounding.CornerRounding(0.1)

// ── زاوية دوران مخصّصة لكل مضلع = 180 / عدد الأضلاع، وهي القيمة الصحيحة
//    لجعل كل المضلعات بحافة مسطّحة من الأعلى (نفس توجيه hexagon)
//    بدل الالتفاف عكس عقارب الساعة الناتج عن استخدام 30 درجة ثابتة للجميع.
var rotateHexagon = new Matrix.Matrix();
rotateHexagon.rotateZ(180 / 6);   // 30
// heptagon فردي الأضلاع: لا يوجد تماثل أعلى/أسفل ممكن رياضيًا؛
// نستخدم توجيه "رأس للأعلى" (90 درجة) لتماثل يمين/يسار نظيف بصريًا
var rotateHeptagon = new Matrix.Matrix();
rotateHeptagon.rotateZ(90);
var rotateOctagon = new Matrix.Matrix();
rotateOctagon.rotateZ(180 / 8);   // 22.5
// nonagon فردي الأضلاع أيضًا: نفس منطق heptagon، رأس للأعلى بدل حافة مسطّحة
var rotateNonagon = new Matrix.Matrix();
rotateNonagon.rotateZ(90);
var rotateDecagon = new Matrix.Matrix();
rotateDecagon.rotateZ(180 / 10);  // 18

function getHexagon() {
    if (_hexagon !== null) return _hexagon;
    _hexagon = hexagon();
    return _hexagon;
}

function getHeptagon() {
    if (_heptagon !== null) return _heptagon;
    _heptagon = heptagon();
    return _heptagon;
}

function getOctagon() {
    if (_octagon !== null) return _octagon;
    _octagon = octagon();
    return _octagon;
}

function getNonagon() {
    if (_nonagon !== null) return _nonagon;
    _nonagon = nonagon();
    return _nonagon;
}

function getDecagon() {
    if (_decagon !== null) return _decagon;
    _decagon = decagon();
    return _decagon;
}

function hexagon() {
    return RoundedPolygon.RoundedPolygon.fromNumVertices(6, 1, 0.5, 0.5, cornerRound10)
        .transformed((x, y) => rotateHexagon.map(new Offset.Offset(x, y)))
        .normalized()
}

function heptagon() {
    return RoundedPolygon.RoundedPolygon.fromNumVertices(7, 1, 0.5, 0.5, cornerRound10)
        .transformed((x, y) => rotateHeptagon.map(new Offset.Offset(x, y)))
        .normalized()
}

function octagon() {
    return RoundedPolygon.RoundedPolygon.fromNumVertices(8, 1, 0.5, 0.5, cornerRound10)
        .transformed((x, y) => rotateOctagon.map(new Offset.Offset(x, y)))
        .normalized()
}

function nonagon() {
    return RoundedPolygon.RoundedPolygon.fromNumVertices(9, 1, 0.5, 0.5, cornerRound10)
        .transformed((x, y) => rotateNonagon.map(new Offset.Offset(x, y)))
        .normalized()
}

function decagon() {
    return RoundedPolygon.RoundedPolygon.fromNumVertices(10, 1, 0.5, 0.5, cornerRound10)
        .transformed((x, y) => rotateDecagon.map(new Offset.Offset(x, y)))
        .normalized()
}
