// PillBase.qml — Material 3 Expressive
import QtQuick
import QtQuick.Effects
import qs.themes 1.0

Item {
    id: base

    property bool hasContent: false
    property bool hovered: false
    property bool pinnedExpanded: false
    property bool alerting: false
    property bool isDragging: false
    property int  collapseDelay: 4000

    property real compactWidthOverride: 220
    property real compactHeightOverride: 50
    property size expandedSize: Qt.size(260, 168)
    property bool contentPaddingEnabled: false
    property real horizontalPadding: 16
    property Component compactView: null
    property Component expandedView: null

    signal rightClicked()
    signal touchLongPressed()
    property bool _longFired: false

    readonly property string currentState: {
        if (base.alerting || base.pinnedExpanded) return "expanded"
        if (base.hasContent) return "compact"
        return "idle"
    }
    readonly property bool isExpanded: currentState === "expanded"

    // ── أهداف الحجم (للقراءة من الخارج) ──
    readonly property real targetWidth: base.hasContent
        ? (isExpanded ? base.expandedSize.width : base.compactWidthOverride) : 0
    readonly property real targetHeight: base.hasContent
        ? (isExpanded ? base.expandedSize.height : base.compactHeightOverride) : 0

    // ── منحنيات M3 Expressive ──
    readonly property var mSpatialFast:    [0.42, 1.67, 0.21, 0.90, 1, 1]
    readonly property var mSpatialDefault: [0.38, 1.21, 0.22, 1.00, 1, 1]
    readonly property var mEffectsFast:    [0.31, 0.94, 0.34, 1.00, 1, 1]
    readonly property var mEffectsDefault: [0.34, 0.80, 0.34, 1.00, 1, 1]
    // توسع: مرن بتجاوز خفيف — طي: emphasized-accelerate بلا ارتداد
    readonly property var mExpand:   [0.34, 1.30, 0.30, 1.00, 1, 1]
    readonly property var mCollapse: [0.30, 0.00, 0.80, 0.15, 1, 1]

    // مقاييس قديمة (للتوافق مع المشتقات)
    readonly property real spatialSpring: 3.4
    readonly property real spatialDamping: 0.36
    readonly property real effectsDamping: 0.9

    // ════════════════════════════════════════════════════════
    // محرّك الحركة
    // ════════════════════════════════════════════════════════

    // ظهور الحبة عند وصول أول محتوى / اختفائها عند زواله
    property real appear: base.hasContent ? 1 : 0
    Behavior on appear {
        NumberAnimation {
            duration: base.hasContent ? 320 : 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: base.hasContent ? base.mSpatialDefault : base.mEffectsDefault
        }
    }
    readonly property real compactIn: Math.max(0, Math.min(1, appear))

    // تقدّم التوسع: 0 مضغوطة ← 1 موسّعة (قد يتجاوز 1 قليلاً عند التوسع)
    property real progress: (base.hasContent && base.isExpanded) ? 1 : 0
    Behavior on progress {
        NumberAnimation {
            duration: base.isExpanded ? 460 : 280
            easing.type: Easing.BezierSpline
            easing.bezierCurve: base.isExpanded ? base.mExpand : base.mCollapse
        }
    }

    // نسخة مقصوصة 0..1 تستخدمها المحتويات والظل
    readonly property real expandT: (base.hasContent || base.appear > 0.001)
        ? Math.max(0, Math.min(1, base.progress)) : 0
    readonly property bool animating: base.progress > 0.001 && base.progress < 0.999

    // ── قيم مُنعَّمة: أي تغيّر في الأحجام المطلوبة (تبديل نشاط/عدد عناصر) ينساب بدل القفز ──
    property real _cw: base.compactWidthOverride
    property real _ch: base.compactHeightOverride
    property real _ew: base.expandedSize.width
    property real _eh: base.expandedSize.height

    Behavior on _cw {
        NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: base.mSpatialDefault }
    }
    Behavior on _ch {
        NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: base.mSpatialDefault }
    }
    Behavior on _ew {
        NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: base.mSpatialDefault }
    }
    Behavior on _eh {
        NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: base.mSpatialDefault }
    }

    // فرق موقّع: يسمح للموسّع بأن يكون أصغر من المضغوط في أي بُعد
    readonly property real _dW: base._ew - base._cw
    readonly property real _dH: base._eh - base._ch

    // ── الشكل: كبسولة كاملة ↔ زوايا كبيرة، متدرّج مع التقدّم ──
    readonly property real restRadius: {
        const capsule = base._ch / 2
        const rounded = Math.min(36, base._eh / 2)
        return capsule + (rounded - capsule) * base.expandT
    }

    // معامل الضغط (حركة قصيرة منفصلة عن التوسع)
    property real pressK: tap.pressed ? (base.isExpanded ? 0.8 : 0.68) : 1.0
    Behavior on pressK {
        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
    }
    readonly property real targetRadius: Math.min(base.height / 2, restRadius * pressK)

    // ── الحجم يُشتق من التقدّم ──
    width:  base.appear * (base._cw + base._dW * Math.max(0, base.progress))
    height: base.appear * (base._ch + base._dH * Math.max(0, base.progress))
    visible: width > 1 && height > 1

    opacity: Math.max(0, Math.min(1, (width - 6) / 18))
    Behavior on opacity {
        NumberAnimation {
            duration: 150
            easing.type: Easing.BezierSpline
            easing.bezierCurve: base.mEffectsFast
        }
    }

    scale: tap.pressed ? 0.97 : 1.0
    Behavior on scale { SpringAnimation { spring: 6; damping: 0.45; mass: 0.4; epsilon: 0.001 } }

    function rubberBand(x, dim) {
        const c = 0.55
        const sign = x < 0 ? -1 : 1
        const ax = Math.abs(x)
        return sign * (1 - 1 / ((ax * c / dim) + 1)) * dim
    }

    onIsDraggingChanged: {
        if (isDragging) collapseTimer.stop()
        else if (pinnedExpanded && !hovered) collapseTimer.restart()
    }

    HoverHandler {
        target: base
        enabled: base.hasContent
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: {
            base.hovered = hovered
            if (hovered) {
                if (base.pinnedExpanded) collapseTimer.stop()
            } else if (base.pinnedExpanded && !base.isDragging) {
                collapseTimer.restart()
            }
        }
    }

    // ── لمسة خفيفة / نقر أيسر: توسيع أو طي ──
    // اللمس المطوّل (longPressed) لا يُصدر tapped، فلا يتعارض مع تبديل الوضع.
    TapHandler {
        id: tap
        acceptedButtons: Qt.LeftButton
        enabled: base.hasContent
        gesturePolicy: TapHandler.DragThreshold
        longPressThreshold: 0.5   // بالثواني

        onPressedChanged: if (pressed) base._longFired = false

        onLongPressed: {
            console.log("[pill] longPressed expanded=" + base.isExpanded + " hovered=" + base.hovered)
            if (base.isExpanded) return
            base._longFired = true
            base.touchLongPressed()
        }

        onTapped: {
            if (base._longFired) { base._longFired = false; return }
            base.pinnedExpanded = !base.pinnedExpanded
            if (base.pinnedExpanded) collapseTimer.restart()
            else collapseTimer.stop()
        }
    }

    // ── النقر الأيمن: للفأرة/اللوحة فقط (اللمس لا يُطلقه) ──
    TapHandler {
        id: rightTap
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        acceptedButtons: Qt.RightButton
        enabled: base.hasContent
        gesturePolicy: TapHandler.DragThreshold
        onTapped: base.rightClicked()
    }

    Timer {
        id: collapseTimer
        interval: base.collapseDelay
        onTriggered: if (!base.hovered && !base.isDragging) base.pinnedExpanded = false
    }

    Rectangle {
        id: pillShape
        anchors.fill: parent
        radius: base.targetRadius
        color: base.isExpanded
            ? (Theme.m3_surfaceContainerLow ?? Theme.m3_surfaceContainerLowest)
            : (Theme.m3_surfaceContainerLowest ?? "#0d0d10")
        border.width: 1
        border.color: base.alerting
            ? Qt.alpha(Theme.m3_primary, 0.55)
            : Qt.alpha(Theme.m3_outlineVariant ?? Theme.m3_outline, base.isExpanded ? 0.28 : 0.16)
        clip: true

        Behavior on color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: base.mEffectsDefault
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: base.mEffectsDefault
            }
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.alpha("black", 0.38 + 0.12 * base.expandT)
            shadowBlur: 0.6 + 0.3 * base.expandT
            shadowVerticalOffset: 3 + 3 * base.expandT
        }

        // State layer (M3): hover 8% / pressed 12%
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theme.m3_onSurface
            opacity: tap.pressed ? 0.12 : (base.hovered && !base.isExpanded ? 0.08 : 0)
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: base.mEffectsFast
                }
            }
        }

        // وميض علوي ناعم
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha("white", 0.04) }
                GradientStop { position: 0.30; color: "transparent" }
            }
        }

        // ── المضغوط: يخرج بسرعة (أول 30%) ويعود في آخر الطي ──
        Loader {
            id: compactLoader
            readonly property real fade: 1 - Math.max(0, Math.min(1, base.expandT / 0.3))

            active: base.hasContent && base.compactView !== null && base.expandT < 0.999
            sourceComponent: base.compactView
            visible: opacity > 0.01

            width: Math.max(0, base.compactWidthOverride
                   - (base.contentPaddingEnabled ? base.horizontalPadding * 2 : 0))
            height: base.compactHeightOverride
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter

            opacity: fade * base.compactIn
            scale: (0.94 + 0.06 * fade) * (0.96 + 0.04 * base.compactIn)
            transform: Translate { y: -base.expandT * 6 }
            enabled: base.expandT < 0.5
        }

        // ── الموسّع: يظهر مبكراً؛ التدرج الدقيق (رأس ثم محتوى) داخل expandedView ──
        Loader {
            id: expandedLoader
            readonly property real fade: Math.max(0, Math.min(1, (base.expandT - 0.08) / 0.2))

            // لا يُدمَّر أثناء الطي ما دام التقدّم لم يصل للصفر
            active: base.hasContent && base.expandedView !== null
                    && (base.isExpanded || base.expandT > 0.02)
            sourceComponent: base.expandedView
            visible: opacity > 0.01

            // حجم ثابت: لا إعادة تخطيط أثناء النمو أو الانكماش (تقصّه pillShape)
            width: Math.max(0, base.expandedSize.width
                   - (base.contentPaddingEnabled ? base.horizontalPadding * 2 : 0))
            height: base.expandedSize.height
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            transformOrigin: Item.Top

            opacity: fade
            scale: 0.96 + 0.04 * fade
            transform: Translate { y: -(1 - base.expandT) * 10 }
            enabled: base.expandT > 0.5
        }
    }
}