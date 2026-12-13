// FolderPickerOverlay.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: overlay
    anchors.fill: parent
    z: 60

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    visible: opacity > 0
    opacity: FolderPicker.isOpen ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

    onVisibleChanged: {
        if (visible) forceActiveFocus()
    }

    Keys.onEscapePressed: FolderPicker.close()

    // ══════════════════════════════════════
    // ── طبقة التعتيم الخلفية (Scrim) ──
    // ══════════════════════════════════════
    Rectangle {
        anchors.fill: parent
        radius: 24
        color: Qt.rgba(0, 0, 0, 0.56)
        MouseArea {
            anchors.fill: parent
            onClicked: FolderPicker.close()
        }
    }

    // ══════════════════════════════════════
    // ── نافذة مستعرض المجلدات الرئيسية ──
    // ══════════════════════════════════════
    Rectangle {
        id: dialogCard
        anchors.fill: parent
        anchors.margins: 16
        radius: 28
        color: Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_primary, 0.35)
        border.width: 1.5
        clip: true

        scale: FolderPicker.isOpen ? 1.0 : 0.92
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

        transform: Translate {
            y: FolderPicker.isOpen ? 0 : 18
            Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.0 } }
        }

        // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
            color: "transparent"
            border.color: Qt.rgba(1, 1, 1, 0.08)
            border.width: 1
            z: 5
        }

        // منع إغلاق النافذة عند النقر داخلها
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // =================================================================
            // 1) رأس النافذة وشريط المسار
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // زر الصعود للمجلد الأب
                Rectangle {
                    width: 40; height: 40
                    radius: upMouse.containsPress ? 11 : (upMouse.containsMouse ? 14 : 20)
                    scale: upMouse.containsPress ? 0.92 : 1.0
                    color: upMouse.containsMouse
                           ? Theme.m3_primaryContainer
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                    border.color: upMouse.containsMouse
                                  ? Qt.alpha(Theme.m3_primary, 0.4)
                                  : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "arrow_upward"
                        size: 19
                        iconWeight: 600
                        color: upMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                    }

                    ToolTip.visible: upMouse.containsMouse
                    ToolTip.delay: 400
                    ToolTip.text: overlay.tr("المجلد السابق", "Parent Folder")

                    MouseArea {
                        id: upMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FolderPicker.goUp()
                    }
                }

                // حقل إدخال وتعديل المسار المباشر
                Rectangle {
                    Layout.fillWidth: true
                    height: 40
                    radius: pathInput.activeFocus ? 14 : 20
                    color: pathInput.activeFocus
                           ? Theme.m3_surfaceContainerHighest
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                    border.color: pathInput.activeFocus
                                  ? Theme.m3_primary
                                  : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: pathInput.activeFocus ? 1.5 : 1

                    Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on border.color { ColorAnimation  { duration: 160 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        MaterialSymbol {
                            icon: "folder_open"
                            size: 17
                            filled: true
                            color: pathInput.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }

                        TextInput {
                            id: pathInput
                            Layout.fillWidth: true
                            text: FolderPicker.inputText
                            font.pixelSize: 12
                            font.family: "monospace"
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                            selectByMouse: true
                            clip: true
                            verticalAlignment: TextInput.AlignVCenter

                            onTextEdited: FolderPicker.inputText = text
                            onAccepted: {
                                FolderPicker.currentPath = text
                                FolderPicker.listDir(text)
                            }
                        }

                        // زر انتقال سريع عند تعديل المسار يدوياً
                        Rectangle {
                            visible: pathInput.text !== FolderPicker.currentPath && pathInput.text.trim() !== ""
                            width: 26; height: 26; radius: 13
                            color: Theme.m3_primary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: overlay.isRtl ? "arrow_back" : "arrow_forward"
                                size: 14
                                color: Theme.m3_onPrimary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    FolderPicker.currentPath = pathInput.text
                                    FolderPicker.listDir(pathInput.text)
                                }
                            }
                        }
                    }
                }

                // زر الإغلاق التعبيري
                Rectangle {
                    width: 40; height: 40
                    radius: closeMouse.containsPress ? 11 : (closeMouse.containsMouse ? 14 : 20)
                    scale: closeMouse.containsPress ? 0.90 : 1.0
                    color: closeMouse.containsMouse
                           ? Theme.m3_errorContainer
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                    border.color: closeMouse.containsMouse
                                  ? Qt.alpha(Theme.m3_error, 0.45)
                                  : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "close"
                        size: 18
                        rotation: closeMouse.containsMouse ? 90 : 0
                        color: closeMouse.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant
                        Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FolderPicker.close()
                    }
                }
            }

            // =================================================================
            // 2) حاوية قائمة المجلدات والملفات
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.7)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1
                clip: true

                // حالة المجلد الفارغ
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    visible: entryList.count === 0

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 52; height: 52; radius: 18
                        color: Qt.alpha(Theme.m3_primary, 0.14)
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "folder_off"
                            size: 26
                            color: Theme.m3_primary
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: overlay.tr("هذا المجلد فارغ", "This folder is empty")
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }
                }

                ListView {
                    id: entryList
                    anchors.fill: parent
                    anchors.margins: 8
                    model: FolderPicker.entries
                    spacing: 4
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        id: dirScrollBar
                        policy: ScrollBar.AsNeeded
                        width: 5
                        contentItem: Rectangle {
                            radius: 2.5
                            color: Qt.alpha(Theme.m3_primary, dirScrollBar.pressed ? 0.65 : 0.3)
                        }
                        background: Rectangle { color: "transparent" }
                    }

                    delegate: Rectangle {
                        id: entryItem
                        required property var modelData
                        required property int index

                        readonly property bool isDirectory: !!modelData.isDir

                        width: entryList.width
                        height: 46
                        radius: entryMouse.containsPress ? 11 : 15
                        scale: (isDirectory && entryMouse.containsPress) ? 0.98 : 1.0

                        color: isDirectory
                               ? (entryMouse.containsMouse
                                  ? Theme.m3_primaryContainer
                                  : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45))
                               : "transparent"
                        border.color: (isDirectory && entryMouse.containsMouse)
                                      ? Qt.alpha(Theme.m3_primary, 0.35)
                                      : "transparent"
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 140 } }
                        Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 12
                            spacing: 10

                            // حاوية Squircle لأيقونة المجلد/الملف
                            Rectangle {
                                width: 32; height: 32; radius: 10
                                color: entryItem.isDirectory
                                       ? (entryMouse.containsMouse ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.15))
                                       : Qt.alpha(Theme.m3_onSurface, 0.06)

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: entryItem.isDirectory ? "folder" : "draft"
                                    size: 17
                                    filled: entryItem.isDirectory
                                    color: entryItem.isDirectory
                                           ? (entryMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_primary)
                                           : Theme.m3_onSurfaceVariant
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: entryItem.modelData.name
                                font.pixelSize: 13
                                font.weight: entryItem.isDirectory ? Font.Bold : Font.Normal
                                color: entryItem.isDirectory
                                       ? (entryMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface)
                                       : Qt.alpha(Theme.m3_onSurfaceVariant, 0.65)
                                elide: Text.ElideRight
                            }

                            MaterialSymbol {
                                visible: entryItem.isDirectory
                                icon: overlay.isRtl ? "chevron_left" : "chevron_right"
                                size: 17
                                opacity: entryMouse.containsMouse ? 1.0 : 0.4
                                color: entryMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: entryItem.isDirectory
                            cursorShape: entryItem.isDirectory ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                const newPath = (FolderPicker.currentPath === "/" ? "" : FolderPicker.currentPath) + "/" + entryItem.modelData.name
                                FolderPicker.currentPath = newPath
                                FolderPicker.inputText   = newPath
                                FolderPicker.listDir(newPath)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) الشريط السفلي (المسار المحدد + زر التأكيد)
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // كبسولة المسار المحدد حالياً
                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 16
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_primary, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        MaterialSymbol {
                            icon: "folder"
                            size: 16
                            filled: true
                            color: Theme.m3_primary
                        }

                        Text {
                            Layout.fillWidth: true
                            text: FolderPicker.currentPath
                            font.pixelSize: 11
                            font.family: "monospace"
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            elide: Text.ElideLeft
                        }
                    }
                }

                // زر اختيار المجلد الحالي
                Rectangle {
                    height: 44
                    implicitWidth: selectRow.implicitWidth + 28
                    radius: selectMouse.containsPress ? 12 : 22
                    scale: selectMouse.containsPress ? 0.95 : 1.0
                    color: selectMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                    border.color: Qt.alpha(Theme.m3_primary, 0.45)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        id: selectRow
                        anchors.centerIn: parent
                        spacing: 7

                        MaterialSymbol {
                            icon: "check"
                            size: 18
                            iconWeight: 700
                            color: selectMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }

                        Text {
                            id: selectLbl
                            text: overlay.tr("اختيار هذا المجلد", "Select Folder")
                            font.pixelSize: 13
                            font.weight: Font.Black
                            color: selectMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }
                    }

                    MouseArea {
                        id: selectMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: FolderPicker.selectCurrent()
                    }
                }
            }
        }
    }
}