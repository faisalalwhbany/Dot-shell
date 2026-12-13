import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.desktop.widgets

M3WidgetSurface {
    id: root

    property string folderName: "تطبيقاتي"
    property color folderAccentColor: Theme.m3_primaryContainer
    property bool isEditing: false
    
    signal appLaunched(string appId)

    implicitWidth: 220
    implicitHeight: 220
    shadowBlurAmount: 1.4
    shadowYOffset: 10
    color: "transparent"
    border.width: 0
    backgroundGradient: "transparent"

    // [تعديل هيكلي] إحداثيات البداية الدقيقة لزاوية المجلد بالنسبة للنافذة
    property real startX: 0
    property real startY: 0

    ListModel {
        id: appsModel
        ListElement { name: "متصفح"; icon: "🌐"; appId: "firefox" }
        ListElement { name: "ملفات"; icon: "📁"; appId: "files" }
        ListElement { name: "موسيقى"; icon: "🎵"; appId: "music" }
        ListElement { name: "صور"; icon: "🖼️"; appId: "photos" }
        ListElement { name: "إعدادات"; icon: "⚙️"; appId: "settings" }
        ListElement { name: "طرفية"; icon: "💻"; appId: "terminal" }
        ListElement { name: "بريد"; icon: "✉️"; appId: "mail" }
        ListElement { name: "متجر"; icon: "🛒"; appId: "store" }
        ListElement { name: "ساعة"; icon: "⏰"; appId: "clock" }
    }

    // ──────────────────────────────────────────────────────────
    // 1. الحالة المطوية (Compact View)
    // ──────────────────────────────────────────────────────────
    Item {
        id: compactView
        anchors.fill: parent
        anchors.margins: 20
        
        Rectangle {
            id: editBtn
            width: 32; height: 32; radius: 16
            anchors.top: parent.top; anchors.right: parent.right
            color: editM.containsMouse ? Theme.m3_secondaryContainer : "transparent"
            scale: editM.pressed ? 0.9 : 1.0
            Behavior on color { ColorAnimation { duration: 200 } }
            z: 10
            
            Text { 
                anchors.centerIn: parent; text: root.isEditing ? "✓" : "󰒓"
                font.pixelSize: 16; color: editM.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
            }
            MouseArea {
                id: editM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.isEditing = !root.isEditing
            }
        }

        Rectangle {
            id: folderBg
            anchors.centerIn: parent
            width: 180; height: 180
            radius: 64
            color: root.folderAccentColor

            scale: compactMouse.pressed ? 0.95 : (compactMouse.containsMouse ? 1.05 : 1.0)
            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        Grid {
            anchors.centerIn: folderBg
            columns: 2; rows: 2
            spacing: 24
            Repeater {
                model: appsModel.count > 4 ? 4 : appsModel.count
                delegate: Item {
                    width: 48; height: 48
                    Text {
                        anchors.centerIn: parent
                        text: appsModel.get(index).icon
                        font.pixelSize: 32
                        scale: compactMouse.pressed ? 0.9 : 1.0
                        Behavior on scale { NumberAnimation { duration: 200 } }
                    }
                }
            }
        }

        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: -5
            text: root.folderName
            font.pixelSize: 14; font.weight: Font.Bold
            color: Theme.m3_onSurface
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !root.isEditing
            onClicked: {
                // [تعديل هيكلي] حساب موقع زاوية المجلد بالنسبة لطبقة الـ Popup قبل فتحه مباشرة
                var mapped = folderBg.mapToItem(folderPopup.parent, 0, 0)
                root.startX = mapped.x
                root.startY = mapped.y
                folderPopup.open()
            }
        }
    }

    // ──────────────────────────────────────────────────────────
    // 2. الحالة الموسعة (Expanded View - Popup & Bubble Morph)
    // ──────────────────────────────────────────────────────────
    Popup {
        id: folderPopup
        parent: root.Window.contentItem 
        
        // [تعديل هيكلي] إزالة anchors واستخدام معادلة رياضية لتحديد الموقع لكي تكون القيم متاحة فوراً للأنيميشن
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        
        width: 400
        height: 460
        padding: 0
        margins: 0
        
        modal: true
        dim: true
        focus: true
        clip: false
        
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        
        exit: Transition {
            PauseAnimation { duration: 400 }
        }
        
        Overlay.modal: Rectangle {
            color: Qt.rgba(0, 0, 0, folderPopup.opened ? 0.6 : 0)
            Behavior on color { ColorAnimation { duration: 400; easing.type: Easing.InOutQuad } }
        }

        background: Item { }

        // ── محرك الأنيميشن (تأثير الفقاعة) ──
        Item {
            id: morphRoot
            
            width: folderPopup.opened ? 400 : 180
            height: folderPopup.opened ? 460 : 180
            
            // [تعديل هيكلي] حساب إزاحة الأنيميشن بين موقع المجلد الأصلي وموقع النافذة
            x: folderPopup.opened ? 0 : (root.startX - folderPopup.x)
            y: folderPopup.opened ? 0 : (root.startY - folderPopup.y)

            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on x { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Qt.rgba(0, 0, 0, 0.4)
                shadowBlur: 1.5
                shadowVerticalOffset: 15
            }

            Rectangle {
                id: cardBg
                anchors.fill: parent
                radius: folderPopup.opened ? 48 : 64
                color: folderPopup.opened ? Theme.m3_surfaceContainerHigh : root.folderAccentColor
                border.color: Theme.m3_outlineVariant
                border.width: folderPopup.opened ? 1 : 0
                clip: true
                
                Behavior on radius { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                Behavior on color { ColorAnimation { duration: 400 } }
                Behavior on border.width { NumberAnimation { duration: 200 } }
            }

            Item {
                anchors.fill: parent
                anchors.margins: 1
                clip: true
                
                Item {
                    id: cardContent
                    anchors.fill: parent
                    opacity: folderPopup.opened ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 300 } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 32
                        spacing: 24

                        RowLayout {
                            Layout.fillWidth: true; spacing: 16

                            Rectangle {
                                Layout.preferredWidth: 48; Layout.preferredHeight: 48; radius: 24
                                color: root.folderAccentColor
                                Behavior on color { ColorAnimation { duration: 300 } }
                                Text { anchors.centerIn: parent; text: "󰉋"; font.pixelSize: 24; color: Theme.m3_onPrimaryContainer }
                            }

                            TextField {
                                id: nameInput
                                Layout.fillWidth: true
                                text: root.folderName
                                font.pixelSize: 22; font.weight: Font.Black
                                color: Theme.m3_onSurface
                                horizontalAlignment: Text.AlignLeft
                                background: Rectangle { color: "transparent"; radius: 12 }
                                onTextChanged: root.folderName = text
                                enabled: root.isEditing
                                cursorDelegate: Rectangle { visible: nameInput.enabled; color: Theme.m3_primary; width: 2 }
                            }

                            Rectangle {
                                Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
                                color: editExpM.containsMouse ? Theme.m3_secondaryContainer : "transparent"
                                Behavior on color { ColorAnimation { duration: 200 } }
                                Text { anchors.centerIn: parent; text: root.isEditing ? "✓" : "󰒓"; font.pixelSize: 18; color: Theme.m3_onSurfaceVariant }
                                MouseArea {
                                    id: editExpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.isEditing = !root.isEditing
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
                                color: closeExpM.containsMouse ? Theme.m3_errorContainer : "transparent"
                                Behavior on color { ColorAnimation { duration: 200 } }
                                Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 18; color: closeExpM.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant }
                                MouseArea {
                                    id: closeExpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: folderPopup.close()
                                }
                            }
                        }

                        Flow {
                            Layout.fillWidth: true; spacing: 16
                            visible: root.isEditing
                            opacity: visible ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 250 } }

                            Repeater {
                                model: [
                                    Theme.m3_primaryContainer,
                                    Theme.m3_secondaryContainer,
                                    Theme.m3_tertiaryContainer,
                                    Theme.m3_errorContainer,
                                    Theme.m3_surfaceContainerHighest
                                ]
                                delegate: Rectangle {
                                    width: 36; height: 36; radius: 18
                                    color: modelData
                                    border.width: root.folderAccentColor === modelData ? 3 : 0
                                    border.color: Theme.m3_onSurface
                                    Behavior on border.width { NumberAnimation { duration: 200 } }
                                    scale: colorMouse.pressed ? 0.9 : 1.0
                                    MouseArea {
                                        id: colorMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.folderAccentColor = modelData
                                    }
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.m3_outlineVariant; visible: root.isEditing }

                        ScrollView {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                            Grid {
                                width: parent.width
                                columns: 4; spacing: 16

                                Repeater {
                                    model: appsModel
                                    delegate: Item {
                                        width: 72; height: 84

                                        ColumnLayout {
                                            anchors.fill: parent; spacing: 6

                                            Item {
                                                Layout.alignment: Qt.AlignHCenter
                                                width: 56; height: 56
                                                
                                                Rectangle {
                                                    anchors.fill: parent; radius: 28
                                                    color: appM.containsMouse ? Theme.m3_surfaceContainerHighest : "transparent"
                                                    Behavior on color { ColorAnimation { duration: 200 } }
                                                    scale: appM.pressed ? 0.92 : 1.0
                                                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                                }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: model.icon; font.pixelSize: 32
                                                }

                                                Rectangle {
                                                    visible: root.isEditing
                                                    anchors.top: parent.top; anchors.right: parent.right
                                                    width: 20; height: 20; radius: 10
                                                    color: Theme.m3_error
                                                    scale: delM.pressed ? 0.9 : 1.0
                                                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onError }
                                                    MouseArea {
                                                        id: delM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                        onClicked: appsModel.remove(index)
                                                    }
                                                }

                                                MouseArea {
                                                    id: appM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    enabled: !root.isEditing
                                                    onClicked: {
                                                        root.appLaunched(model.appId)
                                                        folderPopup.close()
                                                    }
                                                }
                                            }

                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: model.name
                                                font.pixelSize: 11; font.weight: Font.Medium
                                                color: Theme.m3_onSurfaceVariant
                                                elide: Text.ElideRight
                                                Layout.maximumWidth: 68
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}