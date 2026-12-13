// SystemTray.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.themes 1.0
import qs.modules
Item {
    id: root

    property var parentWindow: null
    readonly property Repeater items: items

    // ✅ الحل الجذري: الإخفاء التام للحاوية الجذرية (Item) عندما تكون فارغة
    visible: items.count > 0
    implicitWidth: items.count > 0 ? pill.implicitWidth : 0
    implicitHeight: items.count > 0 ? pill.pillHeight : 0
    Layout.preferredWidth: items.count > 0 ? pill.implicitWidth : 0
    Layout.preferredHeight: items.count > 0 ? pill.pillHeight : 0
    BarPill {
        id: pill

        property var parentWindow: null

        readonly property Repeater items: items
        
        // إخفاء الشريط بالكامل إذا لم تكن هناك أيقونات
        visible: items.count > 0
        
        // ربط الأبعاد
        pillHeight:    36
        //implicitWidth: layout.implicitWidth + 20
        implicitWidth: items.count > 0 ? layout.implicitWidth + 20 : 0

        GridLayout {
            id: layout
            anchors.centerIn: parent
            rows:          1
            columns:       items.count
            rowSpacing:    3
            columnSpacing: 3

            Repeater {
                id:    items
                model: SystemTray.items

                delegate: Item {
                    id: trayItemRoot
                    required property SystemTrayItem modelData

                    implicitWidth:  30
                    implicitHeight: 30

                    states: [
                        State {
                            name: "pressed"
                            when: trayMouse.pressed
                            PropertyChanges { target: iconBg; scale: 0.78; color: Qt.alpha(Theme.m3_primary, 0.18) }
                        },
                        State {
                            name: "hovered"
                            when: trayMouse.containsMouse && !trayMouse.pressed
                            PropertyChanges { target: iconBg; scale: 1.0; color: Qt.alpha(Theme.m3_primary, 0.10) }
                        },
                        State {
                            name: "normal"
                            when: !trayMouse.containsMouse && !trayMouse.pressed
                            PropertyChanges { target: iconBg; scale: 1.0; color: "transparent" }
                        }
                    ]
                    transitions: Transition {
                        ColorAnimation  { duration: 150; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "scale"; duration: 130; easing.type: Easing.OutBack }
                    }

                    // ===== خلفية الأيقونة (Ripple) =====
                    Rectangle {
                        id:              iconBg
                        width:           parent.width  - 2
                        height:          parent.height - 2
                        anchors.centerIn: parent
                        radius:          10
                        color:           "transparent"

                        Rectangle {
                            id:              ripple
                            anchors.centerIn: parent
                            width:   0; height: 0
                            radius:  width / 2
                            color:   Qt.alpha(Theme.m3_primary, 0.20)
                            opacity: 0

                            ParallelAnimation {
                                id: rippleAnim
                                NumberAnimation { target: ripple; property: "width";   to: 36; duration: 350; easing.type: Easing.OutCubic }
                                NumberAnimation { target: ripple; property: "height";  to: 36; duration: 350; easing.type: Easing.OutCubic }
                                SequentialAnimation {
                                    NumberAnimation { target: ripple; property: "opacity"; to: 0.6;  duration: 80 }
                                    NumberAnimation { target: ripple; property: "opacity"; to: 0.0;  duration: 270; easing.type: Easing.OutCubic }
                                }
                            }
                        }
                    }

                    // ===== الأيقونة =====
                    /*IconImage {
                        id:              trayIcon
                        visible:         trayItemRoot.modelData.icon !== ""
                        source:          trayItemRoot.modelData.icon
                        asynchronous:    true
                        mipmap:          true
                        smooth:          true
                        anchors.centerIn: parent
                        width:  20; height: 20
                        opacity: trayMouse.containsMouse ? 1.0 : 0.85
                        Behavior on opacity { NumberAnimation { duration: 150 } }

                        Rectangle {
                            anchors.centerIn: parent
                            visible: trayIcon.status === Image.Error
                                    || trayIcon.status === Image.Null
                            width: 20; height: 20; radius: 6
                            color: Qt.alpha(Theme.m3_primary, 0.15)
                            Text {
                                anchors.centerIn: parent
                                text:  (trayItemRoot.modelData.title ?? "?").charAt(0).toUpperCase()
                                font.pixelSize: 11; font.weight: Font.Medium
                                color: Theme.m3_primary
                            }
                        }
                    }*/

                    // ===== الأيقونة =====
                    Image {
                        id: trayIconSource
                        visible: false
                        width: 20; height: 20
                        sourceSize: Qt.size(20, 20)
                        asynchronous: true
                        mipmap: true
                        smooth: true
                        source: trayItemRoot.modelData.icon !== "" ? trayItemRoot.modelData.icon : ""
                    }

                    AdaptiveIcon {
                        id: trayIcon
                        anchors.centerIn: parent
                        size: 20
                        //showBackground: false
                        visible: trayIconSource.status === Image.Ready
                        iconItem: trayIconSource
                        opacity: trayMouse.containsMouse ? 1.0 : 0.85
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        visible: trayIconSource.status === Image.Error
                                || trayIconSource.status === Image.Null
                        width: 20; height: 20; radius: 6
                        color: Qt.alpha(Theme.m3_primary, 0.15)
                        Text {
                            anchors.centerIn: parent
                            text:  (trayItemRoot.modelData.title ?? "?").charAt(0).toUpperCase()
                            font.pixelSize: 11; font.weight: Font.Medium
                            color: Theme.m3_primary
                        }
                    }

                    // ===== Tooltip المخصص =====
                    BarTooltip {
                        id: itemTooltip
                        callerItem: trayItemRoot
                        text: trayItemRoot.modelData.tooltipTitle ?? trayItemRoot.modelData.title ?? ""
                    }

                    // ===== QsMenuOpener =====
                    QsMenuOpener {
                        id:   menuOpener
                        menu: trayItemRoot.modelData.menu
                    }

                    // ===== القائمة المنبثقة (BasePopup) =====
                    BasePopup {
                        id: menuPopup

                        callerItem: trayItemRoot
                        marginTop: 8 

                        popupWidth:  Math.max(180, menuCol.implicitWidth + 24)
                        popupHeight: Math.max(10,  menuCol.implicitHeight + 16)

                        function openMenu() {
                            menuOpener.menu?.open()
                            Qt.callLater(() => { menuPopup.isOpen = true })
                        }
                        function closeMenu() {
                            menuPopup.isOpen = false
                        }
                        function toggleMenu() {
                            if (menuPopup.isOpen) closeMenu()
                            else openMenu()
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius:       menuPopup.bgRadius
                            color:        "transparent"
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.18) }
                                GradientStop { position: 1.0; color: "transparent" }
                            }
                        }

                        Rectangle {
                            anchors { top: parent.top; left: parent.left; right: parent.right }
                            height:         3
                            topLeftRadius:  menuPopup.bgRadius
                            topRightRadius: menuPopup.bgRadius
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary,   0.0) }
                                GradientStop { position: 0.3; color: Qt.alpha(Theme.m3_primary,   0.9) }
                                GradientStop { position: 0.7; color: Qt.alpha(Theme.m3_tertiary,  0.9) }
                                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary,  0.0) }
                            }
                        }

                        ColumnLayout {
                            id:      menuCol
                            x:       8; y: 8
                            spacing: 2
                            width:   menuPopup.popupWidth - 16

                            Repeater {
                                model: menuOpener.children

                                delegate: Item {
                                    id: menuItem

                                    property QsMenuEntry modelData: model.modelData

                                    Layout.fillWidth: true
                                    implicitWidth:  menuItemRow.implicitWidth + 24
                                    implicitHeight: menuItem.modelData?.isSeparator
                                                    ? 13
                                                    : menuItemRow.implicitHeight + 12

                                    Item {
                                        visible:          menuItem.modelData?.isSeparator ?? false
                                        anchors.centerIn: parent
                                        width: parent.width; height: 13
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width:  parent.width - 24
                                            height: 1; radius: 1
                                            color:  Qt.alpha(Theme.m3_outlineVariant, 0.50)
                                        }
                                    }

                                    Rectangle {
                                        visible:      !(menuItem.modelData?.isSeparator ?? true)
                                        anchors.fill: parent
                                        anchors.leftMargin: 4; anchors.rightMargin:  4
                                        anchors.topMargin:  2; anchors.bottomMargin: 2
                                        radius:       14
                                        color:  menuItemHover.containsMouse
                                                ? Qt.alpha(Theme.m3_primary, 0.12) : "transparent"
                                        border.color: menuItemHover.containsMouse
                                                    ? Qt.alpha(Theme.m3_primary, 0.20) : "transparent"
                                        border.width: 1
                                        Behavior on color        { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                        Behavior on border.color { ColorAnimation { duration: 150 } }
                                    }

                                    RowLayout {
                                        id:      menuItemRow
                                        visible: !(menuItem.modelData?.isSeparator ?? true)
                                        spacing: 10
                                        anchors {
                                            left:           parent.left
                                            leftMargin:     16
                                            right:          parent.right
                                            rightMargin:    12
                                            verticalCenter: parent.verticalCenter
                                        }

                                        Rectangle {
                                            visible: (menuItem.modelData?.icon ?? "") !== ""
                                            width:   26; height: 26; radius: 8
                                            color:   menuItemHover.containsMouse
                                                    ? Qt.alpha(Theme.m3_primaryContainer, 0.60)
                                                    : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.80)
                                            Behavior on color { ColorAnimation { duration: 150 } }

                                            IconImage {
                                                anchors.centerIn: parent
                                                source:       menuItem.modelData?.icon ?? ""
                                                width:        16; height: 16
                                                asynchronous: false
                                                mipmap:       true
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text:           menuItem.modelData?.text ?? ""
                                            font.pixelSize: 13
                                            font.weight:    menuItemHover.containsMouse
                                                            ? Font.Medium : Font.Normal
                                            color: (menuItem.modelData?.enabled ?? true)
                                                ? Theme.m3_onSurface
                                                : Qt.alpha(Theme.m3_onSurface, 0.38)
                                            elide: Text.ElideRight
                                        }

                                        Rectangle {
                                            visible: (menuItem.modelData?.checkState ?? Qt.Unchecked) === Qt.Checked
                                            width:   18; height: 18; radius: 9
                                            color:   Qt.alpha(Theme.m3_primary, 0.15)
                                            Text {
                                                anchors.centerIn: parent
                                                text:           "󰄬"
                                                font.pixelSize: 11
                                                color:          Theme.m3_primary
                                            }
                                        }

                                        Text {
                                            visible:        menuItem.modelData?.hasChildren ?? false
                                            text:           "›"
                                            font.pixelSize: 16; font.weight: Font.Light
                                            color:          Qt.alpha(Theme.m3_onSurfaceVariant, 0.60)
                                        }
                                    }

                                    MouseArea {
                                        id:           menuItemHover
                                        anchors.fill: parent
                                        hoverEnabled: (menuItem.modelData?.enabled ?? false)
                                                    && !(menuItem.modelData?.isSeparator ?? true)
                                        enabled:      (menuItem.modelData?.enabled ?? false)
                                                    && !(menuItem.modelData?.isSeparator ?? true)
                                        cursorShape:  Qt.PointingHandCursor
                                        onClicked: {
                                            if (!(menuItem.modelData?.hasChildren ?? false)) {
                                                menuItem.modelData?.triggered()
                                                menuPopup.closeMenu()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ===== MouseArea الخاصة بالأيقونة =====
                    MouseArea {
                        id:              trayMouse
                        anchors.fill:    parent
                        hoverEnabled:    true
                        cursorShape:     Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton

                        onContainsMouseChanged: {
                            if (containsMouse) {
                                itemTooltip.show()
                            } else {
                                itemTooltip.hide()
                            }
                        }

                        onPressed: (mouse) => {
                            itemTooltip.hide() 
                            
                            if (mouse.button === Qt.RightButton) {
                                mouse.accepted = true
                                rippleAnim.restart()
                                menuPopup.toggleMenu()
                            }
                        }

                        onClicked: (mouse) => {
                            if (mouse.button !== Qt.LeftButton) return
                            rippleAnim.restart()
                            if (!trayItemRoot.modelData.onlyMenu)
                                trayItemRoot.modelData.activate()
                            else
                                menuPopup.toggleMenu()
                        }
                    }
                }
            }
        }
    }

}