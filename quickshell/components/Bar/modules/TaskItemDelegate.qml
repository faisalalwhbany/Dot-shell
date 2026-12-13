import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.themes 1.0
import qs.modules

Item {
    id: taskItem

    required property HyprlandToplevel toplevel
    required property string  iconName
    required property bool    isActive
    required property bool    isMinimized
    signal activated()

    implicitWidth:  isActive ? 44 : 32
    implicitHeight: 32

    Behavior on implicitWidth {
        NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
    }

    scale:   0.0
    opacity: 0.0
    Component.onCompleted: appearAnim.start()

    ParallelAnimation {
        id: appearAnim
        NumberAnimation {
            target: taskItem; property: "scale"
            from: 0.0; to: 1.0; duration: 380
            easing.type: Easing.OutBack; easing.overshoot: 1.2
        }
        NumberAnimation {
            target: taskItem; property: "opacity"
            from: 0.0; to: 1.0; duration: 220
            easing.type: Easing.OutCubic
        }
    }

    // ===== خلفية الزر =====
    Rectangle {
        id:              btnBg
        anchors.fill:    parent
        anchors.margins: 1
        radius:          isActive ? 13 : 16

        color: isActive
               ? Qt.alpha(Theme.m3_primaryContainer, 0.92)
               : taskMouse.containsMouse
                 ? Qt.alpha(Theme.m3_onSurface, 0.08)
                 : "transparent"

        border.color: isActive ? Qt.alpha(Theme.m3_primary, 0.30) : "transparent"
        border.width: 1

        Behavior on radius       { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
        Behavior on color        { ColorAnimation  { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation  { duration: 200 } }

        Rectangle {
            anchors.fill: parent
            radius:       parent.radius
            visible:      isActive
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.10) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Rectangle {
            id:               ripple
            anchors.centerIn: parent
            width: 0; height: 0
            radius:  width / 2
            color:   Qt.alpha(Theme.m3_primary, 0.18)
            opacity: 0

            ParallelAnimation {
                id: rippleAnim
                NumberAnimation { target: ripple; property: "width";  to: 44; duration: 380; easing.type: Easing.OutCubic }
                NumberAnimation { target: ripple; property: "height"; to: 44; duration: 380; easing.type: Easing.OutCubic }
                SequentialAnimation {
                    NumberAnimation { target: ripple; property: "opacity"; to: 0.7; duration: 80 }
                    NumberAnimation { target: ripple; property: "opacity"; to: 0.0; duration: 300; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    // ===== الأيقونة مع Fallback =====
    /*Item {
        id:               iconContainer
        anchors.centerIn: parent
        width: 22; height: 22

        opacity: isMinimized ? 0.45 : 1.0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        scale: taskMouse.containsPress ? 0.82
             : taskMouse.containsMouse ? 1.08 : 1.0
        Behavior on scale {
            NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }

        IconImage {
            id:           iconByTheme
            anchors.fill: parent
            source:       iconName !== "" ? ("image://icon/" + iconName) : ""
            asynchronous: false
            mipmap:       true
            visible:      status === Image.Ready
        }

        Image {
            id:           iconPapirus
            anchors.fill: parent
            source:       iconByTheme.status !== Image.Ready && iconName !== ""
                          ? "file:///usr/share/icons/Papirus/48x48/apps/" + iconName + ".svg"
                          : ""
            sourceSize:   Qt.size(22, 22)
            asynchronous: false
            mipmap:       true
            visible:      iconByTheme.status !== Image.Ready && status === Image.Ready
        }

        Rectangle {
            anchors.fill: parent
            radius:       8
            visible:      iconByTheme.status  !== Image.Ready
                          && iconPapirus.status !== Image.Ready
            color: isActive
                   ? Qt.alpha(Theme.m3_primaryContainer, 0.80)
                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.80)
            border.color: isActive
                          ? Qt.alpha(Theme.m3_primary, 0.25)
                          : Qt.alpha(Theme.m3_outlineVariant, 0.20)
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: (taskItem.toplevel.lastIpcObject?.class
                       ?? taskItem.toplevel.title
                       ?? "?").charAt(0).toUpperCase()
                font.pixelSize: 11
                font.weight:    Font.DemiBold
                color: isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
            }
        }
    }*/

    // ===== الأيقونة مع Fallback =====
    Item {
        id:               iconContainer
        anchors.centerIn: parent
        width: 22; height: 22

        opacity: isMinimized ? 0.45 : 1.0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        scale: taskMouse.containsPress ? 0.82
            : taskMouse.containsMouse ? 1.08 : 1.0
        Behavior on scale {
            NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }

        // ── مصدر الأيقونة الفعلي مع تسلسل fallback داخلي (ثيم ← Papirus) ──
        Image {
            id: iconSource
            visible: false
            width: 22; height: 22
            sourceSize: Qt.size(22, 22)
            mipmap: true
            asynchronous: false
            source: iconName !== "" ? ("image://icon/" + iconName) : ""

            onStatusChanged: {
                if (status === Image.Error && iconName !== "") {
                    source = "file:///usr/share/icons/Papirus/48x48/apps/" + iconName + ".svg"
                }
            }
        }

        // ── أيقونة القناع الموحّدة (AdaptiveIcon) مع خلفية ملوّنة ─────
        AdaptiveIcon {
            id: adaptiveTaskIcon
            anchors.fill: parent
            showBackground: true
            visible: iconSource.status === Image.Ready
            iconItem: iconSource
        }

        // ── Fallback حرف أول (يظهر فقط إذا فشلت كل المصادر) ──
        Rectangle {
            anchors.fill: parent
            radius:       8
            visible:      iconSource.status === Image.Error || iconSource.status === Image.Null
            color: isActive
                ? Qt.alpha(Theme.m3_primaryContainer, 0.80)
                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.80)
            border.color: isActive
                        ? Qt.alpha(Theme.m3_primary, 0.25)
                        : Qt.alpha(Theme.m3_outlineVariant, 0.20)
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: (taskItem.toplevel.lastIpcObject?.class
                    ?? taskItem.toplevel.title
                    ?? "?").charAt(0).toUpperCase()
                font.pixelSize: 11
                font.weight:    Font.DemiBold
                color: isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
            }
        }
    }


    // ===== مؤشر الحالة =====
    Rectangle {
        anchors.bottom:           parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin:     2
        width: isActive                ? 18
             : isMinimized             ? 4
             : taskMouse.containsMouse ? 10 : 5
        height: 3; radius: 2
        color: isMinimized
               ? Qt.alpha(Theme.m3_onSurface, 0.25)
               : isActive
                 ? Theme.m3_primary
                 : Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
        Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
        Behavior on color { ColorAnimation  { duration: 200 } }
    }

    // ===== BarTooltip =====
    BarTooltip {
        id:         tip
        callerItem: taskItem
        text:       taskItem.toplevel.title ?? ""
    }

    // ===== MouseArea =====
    MouseArea {
        id:           taskMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

        onPressed: (mouse) => {
            if (mouse.button === Qt.LeftButton) rippleAnim.restart()
        }

        onContainsMouseChanged: {
            if (containsMouse) tip.show()
            else               tip.hide()
        }

        onClicked: (mouse) => {
            taskItem.activated()
            const addr = toplevel.address?.startsWith("0x")
                         ? toplevel.address
                         : "0x" + toplevel.address

            if (mouse.button === Qt.MiddleButton) {
                // ✅ إغلاق النافذة - صيغة 0.55+
                Hyprland.dispatch(`hl.dsp.window.close({window = "address:${addr}"})`)
                tip.hide()
            } else if (mouse.button === Qt.LeftButton) {
                if (isMinimized) {
                    // ✅ إعادة النافذة من التصغير - صيغة 0.55+
                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${addr}" })`)
                } else if (isActive) {
                    // ✅ تصغير النافذة - صيغة 0.55+
                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = "address:${addr}" })`)
                } else {
                    // ✅ تركيز النافذة - صيغة 0.55+
                    Hyprland.dispatch(`hl.dsp.focus({window = "address:${addr}"})`)
                }
            }
        }
    }
}