// StatusBarDynamicIcon.qml
import QtQuick
import qs.themes 1.0
import qs.modules
import qs.services

Item {
    id: di

    property string glyph: ""
    property string kind: "generic"       // "generic" | "battery" | "volume" | "brightness" | "wifi"
    property int    level: 100            // 0..100
    property bool   charging: false
    property bool   muted: false
    property bool   filled: true
    property color  tint: Theme.m3_primary
    property int    iconSize: 16
    property int    iconWeight: 500
    property string iconPackId: "material"

    readonly property bool isMetricKind:  di.kind === "battery" || di.kind === "volume" || di.kind === "brightness"
    readonly property bool isLevelKind:   isMetricKind || di.kind === "wifi"

    readonly property bool useIosBattery: di.iconPackId === "ios"         && di.kind === "battery"
    readonly property bool useRings:      di.iconPackId === "rings"       && di.isMetricKind
    readonly property bool useBars:       di.iconPackId === "bars"        && di.isLevelKind
    readonly property bool useDots:       di.iconPackId === "dots"        && di.isLevelKind
    readonly property bool useCapsuleBar: di.iconPackId === "capsule_bar" && di.isMetricKind
    readonly property bool useSegments:   di.iconPackId === "segments"    && di.isLevelKind
    readonly property bool useGauge:      di.iconPackId === "gauge"       && di.isMetricKind
    readonly property bool useNerd:       di.iconPackId === "nerd"
    readonly property bool useMaterial:   !useIosBattery && !useRings && !useBars && !useDots
                                       && !useCapsuleBar && !useSegments && !useGauge && !useNerd

    implicitWidth:  useIosBattery ? 22
                  : useCapsuleBar ? 24
                  : useSegments   ? 24
                  : useDots       ? 22
                  : useGauge      ? 20
                  : iconSize + 2
    implicitHeight: iconSize + 2

    // 1) Material Symbols
    MaterialSymbol {
        visible: di.useMaterial
        anchors.centerIn: parent
        icon: di.glyph
        size: di.iconSize
        filled: di.filled
        iconWeight: di.iconWeight
        animateChange: true
        color: di.tint
        Behavior on color { ColorAnimation { duration: 180 } }
    }

    // 2) Nerd Font
    Text {
        visible: di.useNerd
        anchors.centerIn: parent
        text: StatusBarIconStyles.nerdGlyph(di.glyph)
        font.pixelSize: di.iconSize
        color: di.tint
        Behavior on color { ColorAnimation { duration: 180 } }
    }

    // 3) بطارية أفقية بنمط iOS
    Row {
        visible: di.useIosBattery
        anchors.centerIn: parent
        spacing: 1.5

        Rectangle {
            width: 18; height: 10; radius: 3
            color: "transparent"
            border.width: 1.2
            border.color: di.tint

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 2
                width: Math.max(2, Math.round((parent.width - 4) * Math.max(0, Math.min(100, di.level)) / 100))
                height: parent.height - 4
                radius: 1.5
                color: di.tint
                Behavior on width { NumberAnimation { duration: 200 } }
            }

            MaterialSymbol {
                visible: di.charging
                anchors.centerIn: parent
                icon: "bolt"
                size: 9
                filled: true
                color: Theme.m3_surface
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1.8; height: 4.5; radius: 1
            color: di.tint
        }
    }

    // 4) حلقات تقدم دائرية (Rings)
    Item {
        visible: di.useRings
        anchors.centerIn: parent
        width: di.iconSize + 2
        height: di.iconSize + 2

        Canvas {
            id: ringCanvas
            anchors.fill: parent
            property int pct: di.level
            property color col: di.tint
            onPctChanged: requestPaint()
            onColChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const cx = width / 2, cy = height / 2
                const r = (Math.min(width, height) / 2) - 1.6
                ctx.lineWidth = 2.0
                ctx.strokeStyle = Qt.alpha(col, 0.22)
                ctx.beginPath()
                ctx.arc(cx, cy, r, 0, Math.PI * 2)
                ctx.stroke()

                ctx.strokeStyle = col
                ctx.lineCap = "round"
                ctx.beginPath()
                const endAngle = -Math.PI / 2 + (Math.max(0, Math.min(100, pct)) / 100) * Math.PI * 2
                ctx.arc(cx, cy, r, -Math.PI / 2, endAngle)
                ctx.stroke()
            }
        }

        MaterialSymbol {
            anchors.centerIn: parent
            icon: di.kind === "battery" ? (di.charging ? "bolt" : "battery_full")
                : di.kind === "volume"  ? (di.muted ? "volume_off" : "volume_up")
                : "wb_sunny"
            size: 9
            filled: true
            color: di.tint
        }
    }

    // 5) أشرطة عمودية (Bars)
    Row {
        visible: di.useBars
        anchors.centerIn: parent
        spacing: 1.5
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                readonly property bool active: di.level >= (index + 1) * 20
                anchors.bottom: parent.bottom
                width: 2.5
                height: 4 + index * 2.5
                radius: 1.2
                color: active ? di.tint : Qt.alpha(di.tint, 0.22)
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }

    // 6) نقاط متدرجة (Dots)
    Row {
        visible: di.useDots
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                readonly property bool active: di.level >= (index + 1) * 20
                width: active ? 4.2 : 3.2
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: active ? di.tint : Qt.alpha(di.tint, 0.24)
                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on width  { NumberAnimation { duration: 150 } }
            }
        }
    }

    // 7) شريط أفقي مدمج (Capsule Bar)
    Rectangle {
        visible: di.useCapsuleBar
        anchors.centerIn: parent
        width: 22; height: 7; radius: 3.5
        color: Qt.alpha(di.tint, 0.22)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(4, Math.round(parent.width * Math.max(0, Math.min(100, di.level)) / 100))
            radius: 3.5
            color: di.tint
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
    }

    // 8) مقاطع رقمية (Segments - Nothing OS Style)
    Row {
        visible: di.useSegments
        anchors.centerIn: parent
        spacing: 1.5
        Repeater {
            model: 5
            delegate: Rectangle {
                required property int index
                readonly property bool active: di.level >= (index + 1) * 18
                width: 3.2; height: 9; radius: 1.2
                color: active ? di.tint : Qt.alpha(di.tint, 0.20)
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }

    // 9) مقياس قوسي نصف دائري (Arc Gauge)
    Item {
        visible: di.useGauge
        anchors.centerIn: parent
        width: 19; height: 15

        Canvas {
            id: gaugeCanvas
            anchors.fill: parent
            property int pct: di.level
            property color col: di.tint
            onPctChanged: requestPaint()
            onColChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const cx = width / 2, cy = height - 2
                const r = 7.2
                ctx.lineWidth = 2.2
                ctx.lineCap = "round"

                ctx.strokeStyle = Qt.alpha(col, 0.22)
                ctx.beginPath()
                ctx.arc(cx, cy, r, Math.PI, Math.PI * 2)
                ctx.stroke()

                ctx.strokeStyle = col
                ctx.beginPath()
                const endAngle = Math.PI + (Math.max(0, Math.min(100, pct)) / 100) * Math.PI
                ctx.arc(cx, cy, r, Math.PI, endAngle)
                ctx.stroke()
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: 3.5; height: 3.5; radius: 1.75
            color: di.tint
        }
    }
}