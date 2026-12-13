// ListRow.qml — Material 3 Expressive (SegmentedList Content)
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.modules

Item {
    id: lr
    property DesktopEntry lrAppData: null
    property int  lrIndex: 0
    property bool lrFav: false
    property bool lrPin: false
    property bool lrRec: false

    signal launched()
    signal favToggled()
    signal pinToggled()
    signal detailsRequested()
    signal rightClicked(real mx, real my)

    implicitHeight: 68

    property bool rowHov: false
    readonly property bool isActiveState: lr.rowHov || rowMouse.pressed

    ListView.onReused: {
        rowAdaptiveIcon.iconItem = null
        Qt.callLater(function() {
            rowAdaptiveIcon.iconItem = rowAppImg
        })
    }
    ListView.onPooled: {
        rowAdaptiveIcon.iconItem = null
    }

    HoverHandler {
        id: rowHover
        onHoveredChanged: {
            if (hovered) { hideTimer.stop(); lr.rowHov = true }
            else hideTimer.start()
        }
    }

    Timer {
        id: hideTimer
        interval: 120
        onTriggered: lr.rowHov = false
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        // ── مؤشر التثبيت الجانبي الكبسولي ──
        Rectangle {
            width: lr.lrPin ? 4 : 0
            height: lr.isActiveState ? 36 : 28
            radius: 2
            color: Theme.m3_primary
            opacity: lr.lrPin ? 1.0 : 0.0
            visible: opacity > 0.01

            Behavior on width   { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
            Behavior on height  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }

        // ── حاوية أيقونة التطبيق التعبيرية ──
        Item {
            width: 46; height: 46
            scale: lr.rowHov ? 1.04 : 1.0
            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

            AdaptiveIcon {
                id: rowAdaptiveIcon
                anchors.fill: parent
                size: 46
                showBackground: true
                iconScaleFactor: 0.62
                iconItem: rowAppImg
            }

            Image {
                id: rowAppImg
                visible: false
                source: lr.lrAppData
                    ? Quickshell.iconPath(lr.lrAppData.icon, "application-x-executable")
                    : ""
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: false
                onStatusChanged: if (status === Image.Error)
                    source = Quickshell.iconPath("application-x-executable", "")
            }

            Rectangle {
                anchors.fill: parent
                radius: lr.rowHov ? 23 : 15
                color: "transparent"
                border.color: lr.rowHov ? Qt.alpha(Theme.m3_primary, 0.42) : "transparent"
                border.width: 1.5
                Behavior on radius       { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                Behavior on border.color { ColorAnimation  { duration: 180 } }
            }
        }

        // ── عمود النصوص والشارات ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: lr.lrAppData ? lr.lrAppData.name : ""
                    font.pixelSize: 14
                    font.weight: lr.rowHov ? Font.Black : Font.Bold
                    color: lr.rowHov ? Theme.m3_primary : Theme.m3_onSurface
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Behavior on color { ColorAnimation { duration: 160 } }
                }

                // شارة المفضلة
                Rectangle {
                    width: 20; height: 20; radius: 10
                    color: Theme.m3_tertiaryContainer
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                    border.width: 1
                    visible: lr.lrFav

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "star"
                        size: 12
                        filled: true
                        color: Theme.m3_onTertiaryContainer
                    }
                }

                // شارة التثبيت
                Rectangle {
                    width: 20; height: 20; radius: 10
                    color: Theme.m3_primaryContainer
                    border.color: Qt.alpha(Theme.m3_primary, 0.3)
                    border.width: 1
                    visible: lr.lrPin

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "keep"
                        size: 12
                        filled: true
                        color: Theme.m3_onPrimaryContainer
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: lr.lrAppData ? (lr.lrAppData.genericName || lr.lrAppData.comment || "") : ""
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    visible: text !== ""
                }

                // شارة الفئة
                Rectangle {
                    height: 18; radius: 9
                    implicitWidth: lcBadge.implicitWidth + 14
                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.65)
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.2)
                    border.width: 1
                    visible: lr.lrAppData && lr.lrAppData.categories && lr.lrAppData.categories.length > 0

                    Text {
                        id: lcBadge
                        anchors.centerIn: parent
                        text: lr.lrAppData && lr.lrAppData.categories
                            ? categoryLabel(lr.lrAppData.categories[0]) : ""
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.m3_onTertiaryContainer
                    }
                }

                // شارة الأخيرة
                Rectangle {
                    height: 18; radius: 9
                    implicitWidth: lrBadge.implicitWidth + 14
                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.72)
                    border.color: Qt.alpha(Theme.m3_secondary, 0.2)
                    border.width: 1
                    visible: lr.lrRec

                    Text {
                        id: lrBadge
                        anchors.centerIn: parent
                        text: "أخير"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.m3_onSecondaryContainer
                    }
                }
            }
        }

        // ── أزرار الإجراءات السريعة ──
        RowLayout {
            id: actionsRow
            spacing: 6
            opacity: lr.rowHov ? 1.0 : 0.0
            scale: lr.rowHov ? 1.0 : 0.78
            visible: opacity > 0.01

            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) { hideTimer.stop(); lr.rowHov = true }
                    else hideTimer.start()
                }
            }

            // 1) تشغيل
            Rectangle {
                id: btnLaunch
                width: 34; height: 34
                radius: mLaunch.pressed ? 11 : (mLaunch.containsMouse ? 17 : 12)
                color: mLaunch.containsMouse
                       ? Theme.m3_primary
                       : Theme.m3_primaryContainer
                border.color: Qt.alpha(Theme.m3_primary, 0.3)
                border.width: 1
                scale: mLaunch.pressed ? 0.86 : 1.0

                Behavior on color  { ColorAnimation  { duration: 130 } }
                Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "play_arrow"
                    size: 18
                    filled: true
                    color: mLaunch.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                }

                MouseArea {
                    id: mLaunch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    propagateComposedEvents: false
                    onEntered: { hideTimer.stop(); lr.rowHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        lr.launched()
                    }
                }
            }

            // 2) مفضلة
            Rectangle {
                id: btnFav
                width: 34; height: 34
                radius: mFav.pressed ? 11 : (lr.lrFav || mFav.containsMouse ? 17 : 12)
                color: lr.lrFav
                       ? Theme.m3_tertiaryContainer
                       : (mFav.containsMouse ? Qt.alpha(Theme.m3_tertiaryContainer, 0.75) : Theme.m3_surfaceContainerHighest)
                border.color: lr.lrFav ? Qt.alpha(Theme.m3_tertiary, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1
                scale: mFav.pressed ? 0.86 : 1.0

                Behavior on color  { ColorAnimation  { duration: 130 } }
                Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "star"
                    size: 17
                    filled: lr.lrFav
                    color: lr.lrFav ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: mFav
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    propagateComposedEvents: false
                    onEntered: { hideTimer.stop(); lr.rowHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        lr.favToggled()
                    }
                }
            }

            // 3) تثبيت
            Rectangle {
                id: btnPin
                width: 34; height: 34
                radius: mPin.pressed ? 11 : (lr.lrPin || mPin.containsMouse ? 17 : 12)
                color: lr.lrPin
                       ? Theme.m3_secondaryContainer
                       : (mPin.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.75) : Theme.m3_surfaceContainerHighest)
                border.color: lr.lrPin ? Qt.alpha(Theme.m3_secondary, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1
                scale: mPin.pressed ? 0.86 : 1.0

                Behavior on color  { ColorAnimation  { duration: 130 } }
                Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "keep"
                    size: 17
                    filled: lr.lrPin
                    color: lr.lrPin ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: mPin
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    propagateComposedEvents: false
                    onEntered: { hideTimer.stop(); lr.rowHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        lr.pinToggled()
                    }
                }
            }

            // 4) تفاصيل
            Rectangle {
                id: btnInfo
                width: 34; height: 34
                radius: mInfo.pressed ? 11 : (mInfo.containsMouse ? 17 : 12)
                color: mInfo.containsMouse
                       ? Theme.m3_surfaceContainerHighest
                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.72)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1
                scale: mInfo.pressed ? 0.86 : 1.0

                Behavior on color  { ColorAnimation  { duration: 130 } }
                Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "info"
                    size: 17
                    filled: mInfo.containsMouse
                    color: mInfo.containsMouse ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: mInfo
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    propagateComposedEvents: false
                    onEntered: { hideTimer.stop(); lr.rowHov = true }
                    onExited: hideTimer.start()
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        lr.detailsRequested()
                    }
                }
            }
        }
    }

    // ── Main MouseArea — يستثني منطقة الأزرار (ماوس + لمس) ─────
    MouseArea {
        id: rowMouse
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: lr.rowHov ? 166 : 0
        Behavior on anchors.rightMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        pressAndHoldInterval: 500

        property bool _held: false

        onPressed: _held = false

        onPressAndHold: (mouse) => {
            if (mouse.source === Qt.MouseEventNotSynthesized) return
            _held = true
            lr.rightClicked(mouse.x, mouse.y)
        }

        onClicked: (mouse) => {
            if (_held) { _held = false; return }
            if (mouse.button === Qt.RightButton)
                lr.rightClicked(mouse.x, mouse.y)
            else
                lr.launched()
        }
    }
}