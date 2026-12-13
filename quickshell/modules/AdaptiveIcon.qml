// AdaptiveIcon.qml
import QtQuick
import QtQuick.Effects
import qs.modules
import qs.modules.RoundedPolygon
//import "RoundedPolygon/material-shapes.js" as MaterialShapes
//import "RoundedPolygon/PolygonShapes.js" as PolygonShapes
import qs.services
import qs.components.desktop
import qs.themes 1.0

Item {
    id: root

    // ── خصائص الأيقونة الأساسية ──────────────────────────────
    property Item iconItem: null
    property real size: 64
    property bool showBackground: true
    property real iconScaleFactor: 0.72
    // M3 Expressive: تم تقليل القيمة الافتراضية من 3 إلى 2 لتوفير ~44% من حجم النسيج (texture)
    property real superSampleFactor: 2

    // ✅ تخفيف الدقة تلقائيًا لمدة قصيرة أثناء تبديل الشكل لتقليل حمل GPU اللحظي
    property bool _shapeSwitching: false
    Timer {
        id: _shapeSwitchCooldown
        interval: 400
        onTriggered: root._shapeSwitching = false
    }
    onMaskShapeChanged: {
        root._shapeSwitching = true
        _shapeSwitchCooldown.restart()
    }

    readonly property real _effectiveSuperSample:
        root.size < 40 ? 1.5 : (root._shapeSwitching ? 1.0 : root.superSampleFactor)

    // ── خصائص القناع والشكل (Mask & Shape) ───────────────────
    property string maskShape: SettingsManager.desktopIconShape
    property bool maskEnabled: SettingsManager.desktopIconMaskEnabled
    property string maskColorMode: SettingsManager.desktopIconMaskColorMode

    // ── نظام الألوان الديناميكي (M3 Expressive Colors) ───────
    property real _extractedHue: -1
    property real iconColorHue: -1

    readonly property real _effectiveHue: root.iconColorHue >= 0 ? root.iconColorHue : root._extractedHue
    readonly property bool hasIconHue: root._effectiveHue >= 0 && root._effectiveHue !== 999


    property color themeColor: Theme.m3_primaryContainer
    property color fallbackColor: Theme.m3_surfaceContainerHighest

    readonly property color resolvedBackgroundColor: {
        if (root.maskColorMode === "theme") return root.themeColor
        if (root.hasIconHue) return Qt.hsla(root._effectiveHue, 0.65, 0.85, 1.0)
        return root.fallbackColor
    }

    property color backgroundColor: root.resolvedBackgroundColor

    // ── خصائص التلوين (Icon Tint) ────────────────────────────
    property bool iconTintEnabled: SettingsManager.desktopIconTintEnabled
    property color iconTintColor: SettingsManager.desktopIconTintMode === "theme"
        ? Theme.m3_onPrimaryContainer
        : SettingsManager.desktopIconTintColor
    property real iconTintAmount: SettingsManager.desktopIconTintAmount

    readonly property bool hasIconItem: root.iconItem !== null && root.iconItem !== undefined

    width: size
    height: size

    readonly property int texW: Math.ceil(width * root._effectiveSuperSample * Screen.devicePixelRatio)
    readonly property int texH: Math.ceil(height * root._effectiveSuperSample * Screen.devicePixelRatio)
    readonly property size textureSize: Qt.size(texW, texH)

    // ✅ الكاش المحلي أُزيل بالكامل — أصبح المضلع يُقرأ من الكاش المشترك
    // في IconShapeRegistry، فلا حاجة لحساب أو تخزين مضلع خاص بكل نسخة
    readonly property var currentPolygon: IconShapeRegistry.getPolygon(root.maskShape)

    // ── إدارة حالة الأيقونة (Attach/Detach) ──────────────────
    property Item _previousIconItem: null

    function detachPreviousIconItem() {
        if (!root._previousIconItem) return
        root._previousIconItem.visible = true
        if (root._previousIconItem.layer !== undefined)
            root._previousIconItem.layer.enabled = false
        if (root._previousIconItem.statusChanged !== undefined && root._statusConnected) {
            try { root._previousIconItem.statusChanged.disconnect(root._onIconItemStatusChanged) } catch (e) {}
            root._statusConnected = false
        }
        root._previousIconItem = null
    }

    function attachIconItem() {
        if (!root.hasIconItem) {
            root.detachPreviousIconItem()
            return
        }

        const targetParent = root.maskEnabled ? iconHost : plainIconHost

        if (root.iconItem.parent !== targetParent)
            root.iconItem.parent = targetParent

        root.iconItem.anchors.centerIn = root.iconItem.parent

        if (root.maskEnabled) {
            root.iconItem.visible = false
            root.iconItem.layer.enabled = true
            root.iconItem.layer.smooth = true
            root.iconItem.layer.textureSize = textureSize
            root.iconItem.width  = Qt.binding(() => iconHost.width)
            root.iconItem.height = Qt.binding(() => iconHost.height)
        } else {
            root.iconItem.visible = !root.iconTintEnabled
            if (root.iconItem.layer !== undefined) {
                root.iconItem.layer.enabled = root.iconTintEnabled
                root.iconItem.layer.smooth = true
                root.iconItem.layer.textureSize = textureSize
            }

            root.iconItem.width  = Qt.binding(() => plainIconHost.width)
            root.iconItem.height = Qt.binding(() => plainIconHost.height)

            // ✅ لا تُعِد كتابة sourceSize إلا إذا تغيّرت القيمة فعليًا،
            // لتفادي إجبار مزوّد الصورة على إعادة التحميل (وبالتالي تفادي
            // تذبذب status الذي كان يُغذّي حلقة visible الخارجية).
            if (root.iconItem.sourceSize !== undefined &&
                (root.iconItem.sourceSize.width  !== root.texW ||
                root.iconItem.sourceSize.height !== root.texH)) {
                root.iconItem.sourceSize.width  = root.texW
                root.iconItem.sourceSize.height = root.texH
            }
        }

        if (root.iconItem.mipmap !== undefined) root.iconItem.mipmap = true
        if (root.iconItem.smooth !== undefined) root.iconItem.smooth = true

        root._previousIconItem = root.iconItem
    }

    Component.onCompleted: {
        root.attachIconItem()
        root._tryExtractHue()
    }
    onIconItemChanged: {
        root.attachIconItem()
        root._extractedHue = -1
        root._hueRetryCount = 0
        root._tryExtractHue()
    }
    onMaskEnabledChanged: root.attachIconItem()
    onIconTintEnabledChanged: root.attachIconItem()
    // داخل AdaptiveIcon.qml — أضف هذا بعد onIconTintEnabledChanged: root.attachIconItem()

    onVisibleChanged: {
        if (visible) {
            root.attachIconItem()
            Qt.callLater(function() {
                if (backgroundCanvas.visible) backgroundCanvas.requestPaint()
                if (maskCanvas)               maskCanvas.requestPaint()
            })
        }
    }

    // أضف Connections لمراقبة تغيّر مصدر الصورة نفسها (وليس فقط iconItem)
    Connections {
        target: root.hasIconItem ? root.iconItem : null
        function onSourceChanged() {
            Qt.callLater(function() {
                root.attachIconItem()
                if (backgroundCanvas.visible) backgroundCanvas.requestPaint()
                if (maskCanvas)               maskCanvas.requestPaint()
            })
        }
        function onStatusChanged() {
            if (root.hasIconItem && root.iconItem.status === Image.Ready) {
                Qt.callLater(function() {
                    if (maskCanvas) maskCanvas.requestPaint()
                })
            }
        }
    }

    // ── استخراج اللون بكسل بكسل (Hue Extraction) مع Cache عالمي ──
    property int _hueRetryCount: 0
    property bool _statusConnected: false
    readonly property bool _needsHueExtraction: root.iconColorHue < 0 && root.hasIconItem && root.maskColorMode === "icon"

    readonly property string _iconCacheKey: {
        if (!root.hasIconItem) return ""
        return root.iconItem.source !== undefined ? String(root.iconItem.source)
             : (root.iconItem.iconName !== undefined ? String(root.iconItem.iconName) : "")
    }

    function _tryExtractHue() {
        if (!root._needsHueExtraction || root.iconItem.status === undefined) return

        if (root._iconCacheKey !== "" && HueCache.has(root._iconCacheKey)) {
            root._extractedHue = HueCache.get(root._iconCacheKey)
            return
        }

        if (root.iconItem.status === Image.Ready) {
            if (_hueLoader.item) _hueLoader.item.requestPaint()
            _hueRetryTimer.restart()
        } else if (root.iconItem.statusChanged !== undefined && !root._statusConnected) {
            root.iconItem.statusChanged.connect(root._onIconItemStatusChanged)
            root._statusConnected = true
        }
    }

    function _onIconItemStatusChanged() {
        if (root.hasIconItem && root.iconItem.status === Image.Ready) {
            if (root._iconCacheKey !== "" && HueCache.has(root._iconCacheKey)) {
                root._extractedHue = HueCache.get(root._iconCacheKey)
            } else if (_hueLoader.item) {
                _hueLoader.item.requestPaint()
                _hueRetryTimer.restart()
            }
            if (root.iconItem.statusChanged !== undefined && root._statusConnected) {
                try { root.iconItem.statusChanged.disconnect(root._onIconItemStatusChanged) } catch (e) {}
                root._statusConnected = false
            }
        }
    }

    Timer {
        id: _hueRetryTimer
        interval: 100
        onTriggered: {
            if (root._extractedHue < 0 && root._hueRetryCount < 5 && root.hasIconItem
                && root.iconItem.status === Image.Ready && _hueLoader.item) {
                root._hueRetryCount++
                _hueLoader.item.requestPaint()
                restart()
            }
        }
    }

    Loader {
        id: _hueLoader
        active: root._needsHueExtraction && !(root._iconCacheKey !== "" && HueCache.has(root._iconCacheKey))
        asynchronous: true

        sourceComponent: Component {
            Canvas {
                x: -1000
                y: -1000
                width: 4; height: 4

                onPaint: {
                    if (!root.hasIconItem || root.iconItem.status !== Image.Ready) return
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    try {
                        ctx.drawImage(root.iconItem, 0, 0, width, height)
                        const data = ctx.getImageData(0, 0, width, height).data
                        let r = 0, g = 0, b = 0, count = 0
                        for (let i = 0; i < data.length; i += 4) {
                            if (data[i + 3] < 32) continue
                            r += data[i]; g += data[i + 1]; b += data[i + 2]
                            count++
                        }
                        if (count > 0) {
                            r /= count; g /= count; b /= count
                            const hue = Qt.rgba(r / 255, g / 255, b / 255, 1).hslHue
                            root._extractedHue = hue
                            if (root._iconCacheKey !== "") HueCache.set(root._iconCacheKey, hue)
                        }
                    } catch (e) {
                        root._extractedHue = -1
                    }
                }
            }
        }
        onLoaded: root._tryExtractHue()
    }

    // ── طبقة الخلفية (Background Layer) ───────────────────────
    ShapeCanvas {
        id: backgroundCanvas
        visible: root.showBackground && root.maskEnabled
        anchors.fill: parent
        color: root.backgroundColor
        polygonIsNormalized: true
        roundedPolygon: root.currentPolygon
        layer.enabled: visible
        layer.smooth: true
        layer.textureSize: textureSize

        // M3 Expressive Default Spatial: cubic-bezier(0.38, 1.21, 0.22, 1.00), 500ms
        Behavior on color {
            enabled: root.visible
            ColorAnimation {
                duration: 500
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.38, 1.21, 0.22, 1.00, 1, 1]
            }
        }
    }

    // ── حاوية القناع (Masked Icon Host) ───────────────────────
    Item {
        id: iconHost
        anchors.centerIn: parent
        width: parent.width * root.iconScaleFactor
        height: parent.height * root.iconScaleFactor

        ShapeCanvas {
            id: maskCanvas
            anchors.fill: iconHost
            visible: false
            color: "white"
            polygonIsNormalized: true
            roundedPolygon: root.currentPolygon
            layer.enabled: root.maskEnabled && root.hasIconItem
            layer.smooth: true
            layer.textureSize: textureSize
        }

        // يُنشأ MultiEffect فقط عند الحاجة الفعلية للقناع
        Loader {
            id: maskedEffectLoader
            anchors.fill: iconHost
            active: root.hasIconItem && root.maskEnabled

            sourceComponent: Component {
                MultiEffect {
                    anchors.fill: parent
                    source: root.hasIconItem ? root.iconItem : null
                    maskEnabled: true
                    maskSource: maskCanvas
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    maskInverted: false

                    colorization: root.iconTintEnabled ? root.iconTintAmount : 0.0
                    colorizationColor: root.iconTintColor

                    // M3 Expressive Default Effects: cubic-bezier(0.34, 0.80, 0.34, 1.00), 200ms
                    Behavior on colorization {
                        enabled: root.visible
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.34, 0.80, 0.34, 1.00, 1, 1]
                        }
                    }
                }
            }
        }
    }

    // ── حاوية الوضع العادي (Plain Icon Host) ──────────────────
    Item {
        id: plainIconHost
        visible: !root.maskEnabled && root.hasIconItem
        anchors.centerIn: parent
        width: parent.width * root.iconScaleFactor
        height: parent.height * root.iconScaleFactor

        // يُنشأ MultiEffect فقط عند الحاجة الفعلية للتلوين
        Loader {
            id: plainEffectLoader
            anchors.fill: plainIconHost
            active: root.hasIconItem && !root.maskEnabled && root.iconTintEnabled

            sourceComponent: Component {
                MultiEffect {
                    anchors.fill: parent
                    source: root.hasIconItem ? root.iconItem : null

                    colorization: root.iconTintEnabled ? root.iconTintAmount : 0.0
                    colorizationColor: root.iconTintColor

                    Behavior on colorization {
                        enabled: root.visible
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.34, 0.80, 0.34, 1.00, 1, 1]
                        }
                    }
                }
            }
        }
    }
}