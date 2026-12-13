// M3AddAppsOverlay.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import qs.themes 1.0
import qs.components.desktop.components

M3Popup {
    id: addAppOverlay

    required property var root

    // الأب: contentItem الخاص بالـ Popup الأب (M3FolderExpandedView) -
    // يحافظ على ترتيب الفوكس الداخلي الصحيح على مستوى QML.
    parent: root.expandedPopup ? root.expandedPopup.contentItem : root

    width: 430
    height: 590
    modal: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? (parent.height - height) / 2 : 0

    // إصلاح جذري: تسجيل حالة الفتح/الإغلاق في AppFolderFocusState - هذا
    // هو ما يجعل DesktopBackground.qml يطلب فوكس الكيبورد فعلياً من
    // Hyprland طالما هذه النافذة مفتوحة (بالإضافة إلى M3FolderExpandedView
    // الأب الذي يسجّل حالته أيضاً - العدّاد في AppFolderFocusState يتعامل
    // بأمان مع فتح أكثر من نافذة واحدة في آنٍ معاً).
    onOpenedChanged: {
        if (opened) {
            AppFolderFocusState.registerOpen()
        } else {
            AppFolderFocusState.registerClosed()
        }
    }

    Component.onDestruction: {
        if (addAppOverlay.opened) AppFolderFocusState.registerClosed()
    }

    // فتح/إغلاق النافذة يُدار عبر root.addAppOverlayVisible (للحفاظ على
    // التوافق الكامل مع بقية الكود الذي يقرأ/يكتب هذه الخاصية من أي مكان
    // آخر في النظام، مثل M3FolderExpandedView و M3FolderSettingsPanel).
    Connections {
        target: root
        function onAddAppOverlayVisibleChanged() {
            if (root.addAppOverlayVisible) {
                searchField.text = ""
                root.currentSearchText = ""
                root.updateAvailableAppsList("")
                addAppOverlay.open()
                Qt.callLater(function() { searchField.forceActiveFocus() })
            } else {
                addAppOverlay.close()
            }
        }
    }

    onClosed: root.addAppOverlayVisible = false
    Keys.onEscapePressed: root.addAppOverlayVisible = false

    background: Rectangle {
        radius: 36
        color: Theme.m3_surfaceContainerHigh
        border.color: Theme.m3_outlineVariant
        border.width: 1
        antialiasing: true

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.35)
            shadowBlur: 2.2
            shadowVerticalOffset: 12
        }
    }

    contentItem: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 96

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 26; anchors.rightMargin: 26
                spacing: 16

                Rectangle {
                    width: 52; height: 52; radius: 22
                    color: Theme.m3_primaryContainer
                    Text { anchors.centerIn: parent; text: "󰐗"; font.pixelSize: 25; color: Theme.m3_onPrimaryContainer }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        text: "إضافة تطبيقات"
                        font.pixelSize: 21; font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    Text {
                        text: "اختر التطبيقات لإضافتها إلى " + root.folderName
                        font.pixelSize: 12
                        color: Theme.m3_onSurfaceVariant
                        elide: Text.ElideRight
                        Layout.maximumWidth: 260
                    }
                }

                Rectangle {
                    width: 38; height: 38; radius: closeAddM.containsMouse ? 14 : 19
                    color: closeAddM.containsMouse ? Theme.m3_errorContainer : Theme.m3_surfaceContainerHighest
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                    Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 18; color: closeAddM.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant }
                    MouseArea { id: closeAddM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.addAppOverlayVisible = false }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 84

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 52
                height: 52
                radius: 26
                color: searchField.activeFocus ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainer
                border.color: searchField.activeFocus ? Theme.m3_primary : "transparent"
                border.width: searchField.activeFocus ? 2 : 0
                Behavior on border.color { ColorAnimation { duration: 200 } }
                Behavior on color { ColorAnimation { duration: 200 } }

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18; spacing: 12
                    Text { text: "󰍉"; font.pixelSize: 18; color: searchField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant }
                    TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "ابحث عن تطبيق..."
                        font.pixelSize: 15
                        color: Theme.m3_onSurface
                        background: Item {}
                        onTextChanged: {
                            root.currentSearchText = text
                            root.updateAvailableAppsList(text)
                        }
                        verticalAlignment: TextInput.AlignVCenter
                        Keys.onDownPressed: availableAppsList.forceActiveFocus()
                    }
                    Rectangle {
                        visible: searchField.text.length > 0
                        width: 26; height: 26; radius: 13
                        color: clearSearchM.containsMouse ? Theme.m3_secondaryContainer : "transparent"
                        Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 14; color: Theme.m3_onSurfaceVariant }
                        MouseArea {
                            id: clearSearchM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: searchField.text = ""
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ScrollView {
                anchors.fill: parent
                anchors.margins: 14
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ListView {
                    id: availableAppsList
                    model: root.availableAppsModel
                    spacing: 8
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationEnabled: true

                    delegate: Item {
                        width: availableAppsList.width - 4
                        height: 66
                        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined

                        Rectangle {
                            anchors.fill: parent
                            radius: addAppM.containsMouse ? 18 : 22
                            color: addAppM.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainer
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

                            scale: addAppM.pressed ? 0.97 : 1.0
                            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; spacing: 16

                                Rectangle {
                                    width: 44; height: 44; radius: 16
                                    color: Theme.m3_surfaceContainerHighest
                                    Image {
                                        anchors.centerIn: parent
                                        width: 30; height: 30
                                        source: Quickshell.iconPath(model.icon, "application-x-executable")
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true; asynchronous: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        Layout.fillWidth: true
                                        text: model.name
                                        font.pixelSize: 15; font.weight: Font.Medium
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: model.genericName && model.genericName.length > 0
                                        text: model.genericName || ""
                                        font.pixelSize: 11
                                        color: Theme.m3_onSurfaceVariant
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    width: 40; height: 40; radius: 20
                                    color: addAppM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    scale: addAppM.pressed ? 0.85 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰐗"
                                        font.pixelSize: 17
                                        color: addAppM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            MouseArea {
                                id: addAppM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.addApp(model.id)
                                    root.showStatus(model.name + " أُضيف إلى " + root.folderName)
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: availableAppsList.count === 0
                spacing: 14

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 76; height: 76; radius: 32
                    color: Theme.m3_surfaceContainerHighest
                    Text {
                        anchors.centerIn: parent
                        text: searchField.text.length > 0 ? "󰍉" : "󰐗"
                        font.pixelSize: 34
                        color: Theme.m3_outline
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: searchField.text.length > 0 ? "لا توجد نتائج مطابقة" : "تمت إضافة جميع التطبيقات"
                    font.pixelSize: 15; font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }
            }
        }
    }
}