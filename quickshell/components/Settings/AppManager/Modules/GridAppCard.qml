// GridAppCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.modules

Item {
    id: gac
    property DesktopEntry appData: null
    property int cardCellW: 90
    property int cardCellH: 120
    property bool cardCompact: false
    property bool cardFav: false
    property bool cardPin: false
    signal launched()
    signal favToggled()
    signal pinToggled()
    signal detailsRequested()
    signal rightClicked(real mx, real my)

    width: cardCellW
    height: cardCellH

    // ── إصلاح مشكلة القناع/الأيقونة الفارغة عند إعادة استخدام العنصر ──
    GridView.onReused: {
        adaptiveIcon.iconItem = null
        Qt.callLater(function() {
            adaptiveIcon.iconItem = gridAppImg
        })
    }
    GridView.onPooled: {
        adaptiveIcon.iconItem = null
    }

    // ── Hover state مع تأخير الإخفاء ──────────────────────────
    property bool cardHov: false

    HoverHandler {
        id: cardHover
        onHoveredChanged: {
            if (hovered) {
                hideTimer.stop()
                gac.cardHov = true
            } else {
                hideTimer.start()
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 120
        onTriggered: {
            if (!qL.containsMouse && !qF.containsMouse &&
                !qP.containsMouse && !qI.containsMouse)
                gac.cardHov = false
        }
    }

    readonly property int iconSz: cardCompact ? 42 : 56
    readonly property int iconR: cardCompact ? 14 : 20

    // ── Icon + Name + Badge ────────────────────────────────────
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: cardCompact ? 6 : 10
        spacing: cardCompact ? 5 : 8

        Item {
            width: gac.iconSz
            height: gac.iconSz
            anchors.horizontalCenter: parent.horizontalCenter

            // Fav dot
            Rectangle {
                width: 13; height: 13; radius: 7
                color: Theme.m3_tertiary
                border.color: Theme.m3_surface; border.width: 1.5
                visible: gac.cardFav
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.topMargin: -2
                anchors.leftMargin: -2
                z: 3
                Text { anchors.centerIn: parent; text: "󰄲"; font.pixelSize: 7; color: Theme.m3_onTertiary }
            }

            // Pin dot
            Rectangle {
                width: 13; height: 13; radius: 7
                color: Theme.m3_primary
                border.color: Theme.m3_surface; border.width: 1.5
                visible: gac.cardPin
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: -2
                anchors.rightMargin: -2
                z: 3
                Text { anchors.centerIn: parent; text: "󰐃"; font.pixelSize: 7; color: Theme.m3_onPrimary }
            }

            // Icon — AdaptiveIcon مع القناع + hover morph
            AdaptiveIcon {
                id: adaptiveIcon
                anchors.fill: parent
                size: gac.iconSz
                showBackground: true
                iconScaleFactor: 0.72
                iconItem: gridAppImg

                scale: cardMouse.pressed ? 0.80 : (gac.cardHov ? 1.10 : 1.0)
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.8 } }
            }

            Image {
                id: gridAppImg
                visible: false
                source: gac.appData
                    ? Quickshell.iconPath(gac.appData.icon, "application-x-executable")
                    : ""
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
                onStatusChanged: if (status === Image.Error)
                    source = Quickshell.iconPath("application-x-executable", "")
            }

            // إطار الحدود عند hover (فوق القناع)
            Rectangle {
                anchors.fill: parent
                radius: gac.cardHov ? gac.iconSz / 2 : gac.iconR
                Behavior on radius { NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                color: "transparent"
                border.color: gac.cardHov ? Qt.alpha(Theme.m3_primary, 0.3) : "transparent"
                border.width: 1.5
                Behavior on border.color { ColorAnimation { duration: 200 } }
            }
        }

        // Name
        Text {
            width: gac.cardCellW - 10
            anchors.horizontalCenter: parent.horizontalCenter
            text: gac.appData ? gac.appData.name : ""
            font.pixelSize: gac.cardCompact ? 9 : 11
            font.weight: gac.cardHov ? Font.DemiBold : Font.Medium
            color: gac.cardHov ? Theme.m3_primary : Theme.m3_onSurface
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        // Category badge
        Rectangle {
            visible: !gac.cardCompact &&
                gac.appData && gac.appData.categories &&
                gac.appData.categories.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            height: 15; radius: 7
            width: gridCatBadge.implicitWidth + 12
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.65)
            Text {
                id: gridCatBadge
                anchors.centerIn: parent
                text: gac.appData && gac.appData.categories
                    ? categoryLabel(gac.appData.categories[0]) : ""
                font.pixelSize: 8
                color: Theme.m3_onSecondaryContainer
            }
        }
    }

    // ── Quick actions — تحت الأيقونة مباشرة (للماوس فقط؛ اللمس يستخدم الضغطة المطوّلة) ──
    Item {
        id: quickActionsItem
        anchors.horizontalCenter: parent.horizontalCenter
        y: (cardCompact ? 6 : 10) + gac.iconSz + 40
        width: quickRow.implicitWidth
        height: 28
        opacity: gac.cardHov ? 1 : 0
        scale: gac.cardHov ? 1 : 0.7
        z: 10
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

        HoverHandler {
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); gac.cardHov = true }
                else hideTimer.start()
            }
        }

        RowLayout {
            id: quickRow
            anchors.centerIn: parent
            spacing: 3

            Rectangle {
                width: 26; height: 26; radius: 8
                color: qL.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainer, 0.95)
                Behavior on color { ColorAnimation { duration: 120 } }
                scale: qL.pressed ? 0.82 : 1.0
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: "󰐊"; font.pixelSize: 13
                    color: qL.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                }
                MouseArea {
                    id: qL; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { hideTimer.stop(); gac.cardHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => { gac.launched(); mouse.accepted = true }
                }
            }

            Rectangle {
                width: 26; height: 26; radius: 8
                color: qF.containsMouse ? Qt.alpha(Theme.m3_tertiaryContainer, 0.9) : Qt.alpha(Theme.m3_surfaceContainer, 0.95)
                Behavior on color { ColorAnimation { duration: 120 } }
                scale: qF.pressed ? 0.82 : 1.0
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: gac.cardFav ? "󰄱" : "󰄲"; font.pixelSize: 13
                    color: gac.cardFav ? Theme.m3_tertiary : Theme.m3_onSurface
                }
                MouseArea {
                    id: qF; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { hideTimer.stop(); gac.cardHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => { gac.favToggled(); mouse.accepted = true }
                }
            }

            Rectangle {
                width: 26; height: 26; radius: 8
                color: qP.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.9) : Qt.alpha(Theme.m3_surfaceContainer, 0.95)
                Behavior on color { ColorAnimation { duration: 120 } }
                scale: qP.pressed ? 0.82 : 1.0
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: gac.cardPin ? "󰐄" : "󰐃"; font.pixelSize: 13
                    color: gac.cardPin ? Theme.m3_primary : Theme.m3_onSurface
                }
                MouseArea {
                    id: qP; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { hideTimer.stop(); gac.cardHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => { gac.pinToggled(); mouse.accepted = true }
                }
            }

            Rectangle {
                width: 26; height: 26; radius: 8
                color: qI.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 1.0) : Qt.alpha(Theme.m3_surfaceContainer, 0.95)
                Behavior on color { ColorAnimation { duration: 120 } }
                scale: qI.pressed ? 0.82 : 1.0
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: "󰋼"; font.pixelSize: 13
                    color: Theme.m3_onSurface
                }
                MouseArea {
                    id: qI; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { hideTimer.stop(); gac.cardHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => { gac.detailsRequested(); mouse.accepted = true }
                }
            }
        }
    }

    // ── Main MouseArea (ماوس + لمس) ─────────────────────────────
    // • ماوس: يسار = تشغيل، يمين = قائمة السياق
    // • لمس : نقرة = تشغيل، ضغطة مطوّلة = قائمة السياق
    //   (تحتوي القائمة على: تشغيل / مفضلة / تثبيت / تفاصيل — بديل أزرار hover)
    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        pressAndHoldInterval: 500
        z: 0

        property bool _held: false

        onPressed: _held = false

        onPressAndHold: (mouse) => {
            // ضغطة مطوّلة باللمس فقط (أحداث الماوس المطوّلة تبقى كنقرة عادية)
            if (mouse.source === Qt.MouseEventNotSynthesized) return
            _held = true
            gac.rightClicked(mouse.x, mouse.y)
        }

        onClicked: (mouse) => {
            if (_held) { _held = false; return }
            if (mouse.button === Qt.RightButton)
                gac.rightClicked(mouse.x, mouse.y)
            else
                gac.launched()
        }
    }
}