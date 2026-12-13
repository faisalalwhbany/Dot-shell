// qs/modules/IconShapeRegistry.qml
pragma Singleton
import QtQuick
import "RoundedPolygon/material-shapes.js" as MaterialShapes
import "RoundedPolygon/PolygonShapes.js" as PolygonShapes

QtObject {
    readonly property var shapeGetters: ({
        circle: MaterialShapes.getCircle,
        square: MaterialShapes.getSquare,
        slanted: MaterialShapes.getSlanted,
        arch: MaterialShapes.getArch,
        fan: MaterialShapes.getFan,
        arrow: MaterialShapes.getArrow,
        semiCircle: MaterialShapes.getSemiCircle,
        oval: MaterialShapes.getOval,
        pill: MaterialShapes.getPill,
        triangle: MaterialShapes.getTriangle,
        diamond: MaterialShapes.getDiamond,
        hexagon: PolygonShapes.getHexagon,
        heptagon: PolygonShapes.getHeptagon,
        octagon: PolygonShapes.getOctagon,
        nonagon: PolygonShapes.getNonagon,
        decagon: PolygonShapes.getDecagon,
        clamShell: MaterialShapes.getClamShell,
        pentagon: MaterialShapes.getPentagon,
        gem: MaterialShapes.getGem,
        sunny: MaterialShapes.getSunny,
        verySunny: MaterialShapes.getVerySunny,
        cookie4Sided: MaterialShapes.getCookie4Sided,
        cookie6Sided: MaterialShapes.getCookie6Sided,
        cookie7Sided: MaterialShapes.getCookie7Sided,
        cookie9Sided: MaterialShapes.getCookie9Sided,
        cookie12Sided: MaterialShapes.getCookie12Sided,
        ghostish: MaterialShapes.getGhostish,
        clover4Leaf: MaterialShapes.getClover4Leaf,
        clover8Leaf: MaterialShapes.getClover8Leaf,
        burst: MaterialShapes.getBurst,
        softBurst: MaterialShapes.getSoftBurst,
        boom: MaterialShapes.getBoom,
        softBoom: MaterialShapes.getSoftBoom,
        flower: MaterialShapes.getFlower,
        puffy: MaterialShapes.getPuffy,
        puffyDiamond: MaterialShapes.getPuffyDiamond,
        pixelCircle: MaterialShapes.getPixelCircle,
        pixelTriangle: MaterialShapes.getPixelTriangle,
        bun: MaterialShapes.getBun,
        heart: MaterialShapes.getHeart
    })

    // ✅ كاش واحد مشترك بين كل نسخ AdaptiveIcon في النظام كله
    // (سطح المكتب، الدوك، اللانشر، مدير المهام) بدل كاش محلي لكل نسخة
    property var _sharedPolygonCache: ({})

    function getPolygon(shapeName) {
        const cached = _sharedPolygonCache[shapeName]
        if (cached) return cached

        const getter = shapeGetters[shapeName] || shapeGetters["circle"]
        const poly = getter()
        _sharedPolygonCache[shapeName] = poly
        return poly
    }

    // اختياري: لتفريغ الكاش يدويًا إن احتجت تحديث الأشكال بعد تعديل ملفات JS
    function clearCache() {
        _sharedPolygonCache = ({})
    }
}