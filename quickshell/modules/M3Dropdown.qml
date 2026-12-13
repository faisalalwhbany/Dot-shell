pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0

Item {
    id: root

    implicitWidth: 220
    implicitHeight: 48
    focus: true

    // ─── الخصائص الأساسية ──────────────────────────────────────────────────

    property var model: []
    property string textRole: "name"
    property int currentIndex: -1

    property string placeholderText: "اختر قالباً…"
    
    // ─── إعدادات الأيقونات والخطوط ─────────────────────────────────────────
    
    // أضف اسم خط الأيقونات هنا عند استدعاء المكون (مثل: "JetBrainsMono Nerd Font" أو "Material Symbols Rounded")
    property string iconFontFamily: "" 

    property string enabledIcon: "󰐊" 
    property string disabledIcon: "󰜺"
    
    // ─── إعدادات العناصر المعطلة ──────────────────────────────────────────
    
    property string disabledType: "spring"
    property string disabledBadgeText: "Spring"

    // ─── إعدادات القائمة المنسدلة ─────────────────────────────────────────
    
    property real popupMaxHeight: 280
    property real popupMargin: 8

    // ─── الخصائص المقروءة فقط ─────────────────────────────────────────────
    
    readonly property int count: {
        if (!root.model) return 0
        if (root.model.count !== undefined) return root.model.count
        return root.model.length !== undefined ? root.model.length : 0
    }

    readonly property var currentItem: root.itemAt(root.currentIndex)
    readonly property string currentText: root.textFor(root.currentItem)

    // منحنيات الحركة المخصصة (مستوحاة من حركة النوافذ في Hyprland)
    readonly property var springFast: [0.42, 1.67, 0.21, 0.90, 1, 1]
    readonly property var springDefault: [0.38, 1.21, 0.22, 1.00, 1, 1]

    // ─── الإشارات والدوال ──────────────────────────────────────────────────

    signal activated(int index, var item)
    signal itemSelected(var item)

    function itemAt(index) {
        if (index < 0 || index >= root.count || !root.model) return null
        if (root.model.get !== undefined) return root.model.get(index)
        return root.model[index]
    }

    function textFor(item) {
        if (item === null || item === undefined) return ""
        if (typeof item === "string" || typeof item === "number" || typeof item === "boolean") {
            return String(item)
        }
        const value = item[root.textRole]
        return value === undefined || value === null ? "" : String(value)
    }

    function isItemDisabled(item) {
        return item 
            && typeof item === "object" 
            && root.disabledType.length > 0 
            && item.type === root.disabledType
    }

    function open() { if (root.enabled && root.count > 0) popup.open() }
    function close() { popup.close() }
    function toggle() { popup.visible ? popup.close() : root.open() }

    function select(index) {
        const item = root.itemAt(index)
        if (item === null || root.isItemDisabled(item)) return

        root.currentIndex = index
        root.activated(index, item)
        root.itemSelected(item)
        popup.close()
    }

    // ─── زر الاختيار الرئيسي (الخلفية) ────────────────────────────────────

    Rectangle {
        id: field
        anchors.fill: parent
        radius: fieldMouse.pressed ? 14 : (popup.visible ? 14 : 20)

        color: {
            if (!root.enabled) return Qt.alpha(Theme.m3_surfaceVariant, 0.45)
            if (popup.visible) return Qt.alpha(Theme.m3_secondaryContainer, 0.95)
            if (fieldMouse.containsMouse || root.activeFocus) return Qt.alpha(Theme.m3_secondaryContainer, 0.78)
            return Qt.alpha(Theme.m3_secondaryContainer, 0.58)
        }

        border.width: popup.visible || root.activeFocus ? 2 : 1
        border.color: {
            if (!root.enabled) return Qt.alpha(Theme.m3_outline, 0.20)
            if (popup.visible || root.activeFocus) return Theme.m3_secondary
            return Qt.alpha(Theme.m3_secondary, 0.30)
        }

        scale: fieldMouse.pressed && !popup.visible ? 0.98 : 1.0

        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }
        Behavior on border.width { NumberAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 14
            spacing: 10

            Text {
                text: root.enabledIcon
                color: root.enabled ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.38)
                font.pixelSize: 14 
                font.family: root.iconFontFamily !== "" ? root.iconFontFamily : font.family
            }

            Text {
                Layout.fillWidth: true
                text: root.currentText.length > 0 ? root.currentText : root.placeholderText
                color: root.enabled ? Theme.m3_onSecondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.38)
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                text: "▼"
                color: root.enabled ? Qt.alpha(Theme.m3_onSecondaryContainer, 0.72) : Qt.alpha(Theme.m3_onSurface, 0.32)
                font.pixelSize: 10
                rotation: popup.visible ? 180 : 0
                
                Behavior on rotation { 
                    NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault } 
                }
            }
        }

        MouseArea {
            id: fieldMouse
            anchors.fill: parent
            enabled: root.enabled && root.count > 0
            hoverEnabled: enabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: { root.forceActiveFocus(); root.toggle() }
        }
    }

    // ─── التحكم بلوحة المفاتيح الرئيسي ──────────────────────────────────────

    Keys.onPressed: event => {
        if (!root.enabled) return

        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.toggle()
            event.accepted = true
            return
        }
        
        if (event.key === Qt.Key_Down && !popup.visible) {
            root.open()
            event.accepted = true
            return
        }

        if (event.key === Qt.Key_Escape && popup.visible) {
            popup.close()
            event.accepted = true
        }
    }

    // ─── القائمة المنسدلة (Popup) ──────────────────────────────────────────

    Popup {
        id: popup
        parent: root
        x: 0
        y: root.height + root.popupMargin
        width: root.width
        
        height: Math.min(root.popupMaxHeight, listView.contentHeight + topPadding + bottomPadding)
        padding: 6

        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        Overlay.modal: Rectangle {
            color: Theme.m3_scrim
            opacity: 0.15 
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.92; to: 1.0; duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault }
                NumberAnimation { property: "y"; from: root.height; to: root.height + root.popupMargin; duration: 200; easing.type: Easing.OutBack } 
            }
        }

        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 140; easing.type: Easing.InQuad }
                NumberAnimation { property: "scale"; from: 1.0; to: 0.94; duration: 160; easing.type: Easing.InCubic }
                NumberAnimation { property: "y"; from: root.height + root.popupMargin; to: root.height; duration: 160; easing.type: Easing.InQuad }
            }
        }

        background: Rectangle {
            radius: 18
            color: Theme.m3_surfaceContainerHigh
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.40)
            
            // إضافة ظل M3 
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Qt.alpha(Theme.m3_shadow, 0.15)
                shadowBlur: 1.5
                shadowVerticalOffset: 4
            }
        }

        contentItem: ListView {
            id: listView
            clip: true
            spacing: 2
            implicitHeight: contentHeight
            boundsBehavior: Flickable.StopAtBounds
            model: popup.visible ? root.model : null
            
            currentIndex: root.currentIndex >= 0 ? root.currentIndex : 0
            
            // التنقل داخل القائمة المنسدلة بالأسهم
            Keys.onUpPressed: { if (currentIndex > 0) currentIndex-- }
            Keys.onDownPressed: { if (currentIndex < count - 1) currentIndex++ }
            Keys.onReturnPressed: { root.select(currentIndex) }
            Keys.onEnterPressed: { root.select(currentIndex) }

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 6
                contentItem: Rectangle {
                    radius: 3
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.4)
                }
            }

            delegate: Rectangle {
                id: delegateItem
                required property int index

                readonly property var entry: root.itemAt(index) 
                
                readonly property bool isDisabled: root.isItemDisabled(entry)
                readonly property bool isSelected: root.currentIndex === index
                readonly property bool isFocused: listView.currentIndex === index && popup.activeFocus 

                width: listView.width
                height: 42 
                radius: delegateMouse.pressed ? 10 : 14

                opacity: isDisabled ? 0.45 : 1.0
                scale: delegateMouse.pressed && !isDisabled ? 0.97 : 1.0

                color: {
                    if (isSelected) return Qt.alpha(Theme.m3_primary, 0.14)
                    if (isFocused && !isDisabled) return Qt.alpha(Theme.m3_onSurface, 0.08) 
                    if (delegateMouse.containsMouse && !isDisabled) return Qt.alpha(Theme.m3_primary, 0.08)
                    return "transparent"
                }

                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 12

                    Text {
                        text: delegateItem.isDisabled ? root.disabledIcon : root.enabledIcon
                        color: delegateItem.isDisabled ? Theme.m3_onSurface : Theme.m3_primary
                        font.pixelSize: 14
                        font.family: root.iconFontFamily !== "" ? root.iconFontFamily : font.family
                        opacity: 1.0 // الأيقونات ظاهرة دائماً هنا
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.textFor(delegateItem.entry)
                        color: delegateItem.isSelected ? Theme.m3_primary : Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: delegateItem.isSelected ? Font.Bold : Font.Medium
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }

                    Rectangle {
                        visible: delegateItem.isDisabled
                        width: badgeText.implicitWidth + 14
                        height: 22
                        radius: 11
                        color: Qt.alpha(Theme.m3_onSurface, 0.1)

                        Text {
                            id: badgeText
                            anchors.centerIn: parent
                            text: root.disabledBadgeText
                            color: Theme.m3_onSurface
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }
                }

                MouseArea {
                    id: delegateMouse
                    anchors.fill: parent
                    enabled: !delegateItem.isDisabled
                    hoverEnabled: enabled
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                    
                    onEntered: listView.currentIndex = index 
                    onClicked: root.select(delegateItem.index)
                }
            }
        }
    }
}