// WallpaperTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: wallpaperRoot
    Layout.fillWidth:  true
    Layout.fillHeight: true

    property int columnCount: SettingsManager.wallpaperTabColumnCount
    onColumnCountChanged: SettingsManager.wallpaperTabColumnCount = columnCount

    Component.onCompleted: {
        FolderPicker.onSelected = (path) => {
            SettingsManager.wallpaperDir = path
            WallpaperService.loadFiles()
        }
    }

    FolderPickerOverlay { anchors.fill: parent }

    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: 24
        spacing: 20

        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            ColumnLayout {
                spacing: 4

                Text {
                    text: "الخلفيات"
                    font.pixelSize: 34; font.weight: Font.Black
                    font.letterSpacing: -0.5
                    color: Theme.m3_onSurface
                }

                RowLayout {
                    spacing: 6
                    Text { text: "󰉔"; font.pixelSize: 13; color: Theme.m3_primary }
                    Text {
                        text: "تغيير الخلفية يُحدّث ألوان النظام تلقائياً"
                        font.pixelSize: 13
                        color: Theme.m3_onSurfaceVariant; opacity: 0.75
                    }
                }
            }

            Item { Layout.fillWidth: true }

            RowLayout {
                spacing: 10

                Rectangle {
                    height: 40; width: colRow.implicitWidth + 16
                    radius: 20
                    color:        Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
                    border.width: 1

                    RowLayout {
                        id: colRow; anchors.centerIn: parent; spacing: 8

                        Item {
                            width: 24; height: 24
                            opacity: wallpaperRoot.columnCount <= 2 ? 0.3 : 1.0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            Text { anchors.centerIn: parent; text: "󰍴"; font.pixelSize: 15; color: Theme.m3_onSurface }
                            MouseArea {
                                anchors.fill: parent
                                enabled: wallpaperRoot.columnCount > 2
                                cursorShape: Qt.PointingHandCursor
                                onClicked: wallpaperRoot.columnCount -= 1
                            }
                        }

                        Text {
                            text: wallpaperRoot.columnCount
                            font.pixelSize: 13; font.weight: Font.Bold
                            color: Theme.m3_primary
                        }

                        Item {
                            width: 24; height: 24
                            opacity: wallpaperRoot.columnCount >= 6 ? 0.3 : 1.0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            Text { anchors.centerIn: parent; text: "󰐕"; font.pixelSize: 15; color: Theme.m3_onSurface }
                            MouseArea {
                                anchors.fill: parent
                                enabled: wallpaperRoot.columnCount < 6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: wallpaperRoot.columnCount += 1
                            }
                        }
                    }
                }

                Rectangle {
                    width: 44; height: 44; radius: 22
                    color: dirHover.containsMouse
                        ? Theme.m3_primaryContainer
                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                    border.color: dirHover.containsMouse ? Qt.alpha(Theme.m3_primary, 0.3) : "transparent"
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 180 } }
                    scale: dirHover.containsPress ? 0.90 : dirHover.containsMouse ? 1.07 : 1.0
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

                    Text {
                        anchors.centerIn: parent; text: "󰉋"; font.pixelSize: 22
                        color: dirHover.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                    MouseArea {
                        id: dirHover; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: FolderPicker.open(SettingsManager.wallpaperDir)
                        
                    }
                }

                Rectangle {
                    width: 44; height: 44; radius: 22
                    color: refHover.containsMouse
                        ? Qt.alpha(Theme.m3_secondaryContainer, 0.9)
                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                    Behavior on color { ColorAnimation { duration: 180 } }
                    scale: refHover.containsPress ? 0.90 : refHover.containsMouse ? 1.07 : 1.0
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

                    Text {
                        anchors.centerIn: parent; text: "󰑐"; font.pixelSize: 20
                        color: refHover.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                    MouseArea {
                        id: refHover; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.loadFiles()
                    }
                }
            }
        }

        // شريط الحالة
        Rectangle {
            Layout.fillWidth: true
            height: 38; radius: 19
            visible: WallpaperService.applying || WallpaperService.currentWallpaper !== ""
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
            color: WallpaperService.applying
                ? Qt.alpha(Theme.m3_primaryContainer, 0.9)
                : Qt.alpha(Theme.m3_secondaryContainer, 0.7)
            Behavior on color { ColorAnimation { duration: 300 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16; anchors.rightMargin: 16
                spacing: 10

                Text {
                    text: WallpaperService.applying ? "󰦗" : "󰄬"
                    font.pixelSize: 16
                    color: WallpaperService.applying
                        ? Theme.m3_onPrimaryContainer
                        : Theme.m3_onSecondaryContainer

                    SequentialAnimation on rotation {
                        running: WallpaperService.applying; loops: Animation.Infinite
                        NumberAnimation { to: 360; duration: 1000; easing.type: Easing.Linear }
                    }
                }

                Text {
                    text: WallpaperService.applying
                        ? "جاري تطبيق الخلفية..."
                        : "مفعّلة: " + WallpaperService.currentWallpaper.split("/").pop()
                    font.pixelSize: 12; font.weight: Font.Medium
                    color: WallpaperService.applying
                        ? Theme.m3_onPrimaryContainer
                        : Theme.m3_onSecondaryContainer
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            GridView {
                id: wallpaperGrid
                width: parent.width
                cellWidth:  Math.floor(wallpaperGrid.width / wallpaperRoot.columnCount)
                cellHeight: Math.floor(wallpaperGrid.width / wallpaperRoot.columnCount * 0.6)
                Behavior on cellWidth  { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on cellHeight { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                model: WallpaperService.wallpaperList

                delegate: Item {
                    id: wallDelegate
                    required property string modelData
                    width: wallpaperGrid.cellWidth; height: wallpaperGrid.cellHeight

                    readonly property bool isActive:  modelData === WallpaperService.currentWallpaper.split("/").pop()
                    readonly property bool isHovered: cardMouse.containsMouse
                    readonly property bool isPressed: cardMouse.containsPress

                    opacity: 0; scale: 0.85
                    Component.onCompleted: appearAnim.start()

                    ParallelAnimation {
                        id: appearAnim
                        NumberAnimation { target: wallDelegate; property: "opacity"; to: 1; duration: 280; easing.type: Easing.OutCubic }
                        NumberAnimation { target: wallDelegate; property: "scale";   to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.4 }
                    }

                    Rectangle {
                        id: card
                        anchors.fill: parent; anchors.margins: 7
                        radius: 22; color: Theme.m3_surfaceContainer; clip: true

                        scale: isPressed ? 0.93 : isHovered ? 1.04 : 1.0
                        Behavior on scale {
                            NumberAnimation {
                                duration: isPressed ? 90 : 380
                                easing.type: isPressed ? Easing.OutCubic : Easing.OutBack
                                easing.overshoot: 0.5
                            }
                        }

                        Image {
                            id: wallImg
                            anchors.fill: parent
                            source: "file://" + SettingsManager.wallpaperDir + "/" + wallDelegate.modelData
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            opacity: wallImg.status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 300 } }
                        }

                        Rectangle {
                            anchors.fill: parent; radius: parent.radius
                            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8)
                            visible: wallImg.status !== Image.Ready
                            SequentialAnimation on opacity {
                                running: parent.visible; loops: Animation.Infinite
                                NumberAnimation { to: 0.4; duration: 700 }
                                NumberAnimation { to: 1.0; duration: 700 }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent; radius: parent.radius
                            color: Qt.rgba(0, 0, 0, 0.0)
                            opacity: isHovered ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            gradient: Gradient {
                                GradientStop { position: 0.5; color: "transparent" }
                                GradientStop { position: 1.0; color: Qt.rgba(0,0,0,0.45) }
                            }
                            Text {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left; anchors.right: parent.right
                                anchors.margins: 10
                                text: wallDelegate.modelData; font.pixelSize: 10; font.weight: Font.Medium
                                color: "white"; elide: Text.ElideRight; opacity: 0.85
                            }
                        }

                        Rectangle {
                            anchors.fill: parent; radius: parent.radius; color: "transparent"
                            border.color: wallDelegate.isActive ? Theme.m3_primary
                                        : wallDelegate.isHovered ? Qt.alpha(Theme.m3_primary, 0.6) : "transparent"
                            border.width: wallDelegate.isActive ? 3 : wallDelegate.isHovered ? 2 : 0
                            Behavior on border.width { NumberAnimation { duration: 180 } }
                            Behavior on border.color { ColorAnimation  { duration: 180 } }
                        }

                        Rectangle {
                            visible: wallDelegate.isActive
                            anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 8
                            width: activeBadge.implicitWidth + 12; height: 22; radius: 11
                            color: Theme.m3_primary
                            Text {
                                id: activeBadge; anchors.centerIn: parent
                                text: "󰄬  مفعّلة"; font.pixelSize: 10; font.weight: Font.Bold
                                color: Theme.m3_onPrimary
                            }
                        }

                        MouseArea {
                            id: cardMouse; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: WallpaperService.applyByName(wallDelegate.modelData)
                        }
                    }
                }
            }
        }
    }
}
