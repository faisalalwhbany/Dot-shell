// CenteredSliderM3.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.themes 1.0

Slider {
    id: root

    orientation: Qt.Vertical
    from: -12
    to: 12
    stepSize: 1
    
    // ==========================================
    // ── خصائص حجم M3 Expressive (xs | s | m | l | xl) ──
    // ==========================================
    property string size: "s"

    readonly property var _sizeMap: ({
        "xs": { trackW: 16, thumbW: 44,  thumbH: 4, thumbGap: 6, centerGap: 2, dotSize: 3, haloSize: 44 },
        "s":  { trackW: 24, thumbW: 44,  thumbH: 4, thumbGap: 6, centerGap: 2, dotSize: 4, haloSize: 44 }, 
        "m":  { trackW: 40, thumbW: 52,  thumbH: 4, thumbGap: 6, centerGap: 3, dotSize: 6, haloSize: 52 },
        "l":  { trackW: 56, thumbW: 68,  thumbH: 4, thumbGap: 6, centerGap: 4, dotSize: 8, haloSize: 68 },
        "xl": { trackW: 96, thumbW: 108, thumbH: 4, thumbGap: 6, centerGap: 4, dotSize: 12, haloSize: 108 }
    })

    readonly property var _sz: _sizeMap[size] ?? _sizeMap["s"]

    // ==========================================
    // ── خصائص الألوان والمؤشرات ──
    // ==========================================
    property color colorPrimary:   Theme.m3_primary
    property color colorSecondary: Theme.m3_secondary
    property color colorSurface:   Theme.m3_surface

    signal userReleased(real finalValue)

    // ── مسار الشريط ذو الفجوات المزدوجة ──
    background: Item {
        implicitWidth: Math.max(root._sz.trackW, root._sz.thumbW)
        implicitHeight: 180

        property real handleCenterY: root.handle ? (root.handle.y + root.handle.height / 2) : (height / 2)
        property real centerY: height / 2
        
        property real thumbGap: root.pressed ? 5 : root._sz.thumbGap 
        property real centerGap: root._sz.centerGap 

        property color activeColor: root.value > 0 ? root.colorPrimary : root.colorSecondary
        property color inactiveColor: Qt.alpha(root.colorPrimary, 0.15)

        // 1. النصف العلوي بأكمله
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root._sz.trackW
            y: 0
            height: parent.centerY - parent.centerGap
            clip: true

            Item {
                width: root._sz.trackW; y: 0
                height: Math.max(0, parent.parent.handleCenterY - parent.parent.thumbGap)
                clip: true

                Rectangle { 
                    width: root._sz.trackW; height: parent.parent.height
                    bottomRightRadius: 2; bottomLeftRadius: 2; radius: root._sz.trackW / 2
                    color: parent.parent.parent.inactiveColor 
                }
                Rectangle { 
                    width: root._sz.dotSize; height: root._sz.dotSize; radius: width / 2
                    color: root.colorPrimary
                    anchors.top: parent.top; anchors.topMargin: root._sz.trackW / 4
                    anchors.horizontalCenter: parent.horizontalCenter 
                }
            }

            Item {
                width: root._sz.trackW
                y: Math.min(parent.height, parent.parent.handleCenterY + parent.parent.thumbGap)
                height: Math.max(0, parent.height - y)
                clip: true

                Rectangle { 
                    width: root._sz.trackW; height: parent.parent.height; y: -parent.y
                    radius: root._sz.trackW / 2; color: parent.parent.parent.inactiveColor 
                    
                    Rectangle {
                        width: root._sz.trackW; anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.min(parent.parent.parent.parent.handleCenterY, parent.parent.parent.parent.centerY)
                        height: Math.abs(parent.parent.parent.parent.centerY - parent.parent.parent.parent.handleCenterY)
                        color: parent.parent.parent.parent.activeColor
                        visible: root.value > 0
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }
            }
        }

        // 2. النصف السفلي بأكمله
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root._sz.trackW
            y: parent.centerY + parent.centerGap
            height: parent.height - y
            clip: true

            property real offsetY: parent.centerY + parent.centerGap

            Item {
                width: root._sz.trackW; y: 0
                height: Math.max(0, parent.parent.handleCenterY - parent.parent.thumbGap - parent.offsetY)
                clip: true

                Rectangle {
                    width: root._sz.trackW; height: parent.parent.parent.height; y: -parent.parent.offsetY
                    radius: root._sz.trackW / 2; color: parent.parent.parent.inactiveColor
                    
                    Rectangle {
                        width: root._sz.trackW; anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.min(parent.parent.parent.parent.handleCenterY, parent.parent.parent.parent.centerY)
                        height: Math.abs(parent.parent.parent.parent.centerY - parent.parent.parent.parent.handleCenterY)
                        color: parent.parent.parent.parent.activeColor
                        radius: 2
                        visible: root.value < 0
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }
            }

            Item {
                width: root._sz.trackW
                y: Math.max(0, parent.parent.handleCenterY + parent.parent.thumbGap - parent.offsetY)
                height: Math.max(0, parent.height - y)
                clip: true

                Rectangle { 
                    width: root._sz.trackW; height: parent.parent.parent.height; y: -(parent.y + parent.parent.offsetY)
                    radius: root._sz.trackW / 2; color: parent.parent.parent.inactiveColor 
                    
                    Rectangle { 
                        width: root._sz.dotSize; height: root._sz.dotSize; radius: width / 2
                        color: root.colorPrimary
                        anchors.bottom: parent.bottom; anchors.bottomMargin: root._sz.trackW / 4
                        anchors.horizontalCenter: parent.horizontalCenter 
                    }
                }
            }
        }
    }

    // ── المقبض (Thumb) ──
    handle: Item {
        x: root.leftPadding + (root.availableWidth - width) / 2
        y: root.topPadding + root.visualPosition * (root.availableHeight - height)
        width: Math.max(root._sz.trackW, root._sz.thumbW); height: 16 

        property color thumbColor: root.value > 0 ? root.colorPrimary : (root.value < 0 ? root.colorSecondary : Theme.m3_onSurfaceVariant)

        // طبقة الحالة (State Layer/Halo)
        /*Rectangle {
            anchors.centerIn: parent
            width: root.pressed ? root._sz.haloSize : (root.hovered ? root._sz.haloSize * 0.75 : 0)
            height: width; radius: width / 2
            color: Qt.alpha(parent.thumbColor, 0.12)
            Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutQuad } }
        }*/

        // المقبض المتقاطع (ينحف سمكه فقط عند الضغط)
        Rectangle {
            anchors.centerIn: parent
            width: root._sz.thumbW  
            height: root.pressed ? Math.max(2, root._sz.thumbH / 2) : root._sz.thumbH 
            radius: height / 2
            color: parent.thumbColor

            Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        // مؤشر القيمة (Value Indicator)
        Rectangle {
            width: 24; height: 20; radius: 6
            color: parent.thumbColor
            anchors.right: parent.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            
            opacity: root.pressed || root.hovered ? 1.0 : 0.0
            scale: opacity ? 1.0 : 0.6
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Text {
                anchors.centerIn: parent
                text: (root.value > 0 ? "+" : "") + Math.round(root.value)
                color: root.colorSurface
                font.pixelSize: 10; font.weight: Font.Bold
                font.family: "JetBrains Mono"
            }
        }
    }

    onPressedChanged: {
        if (!pressed) {
            root.userReleased(Math.round(value))
        }
    }
}