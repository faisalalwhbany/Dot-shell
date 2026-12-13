// WallpaperFolderCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings


ContentCard {
    cardTitle: Translations.t("wp_folder_title")


    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 56; radius: 16
        color: changeDirMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4); border.width: 1
        Behavior on color { ColorAnimation { duration: 150 } }
        scale: changeDirMouse.pressed ? 0.98 : 1.0
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }


        RowLayout {
            anchors.fill: parent; anchors.margins: 14; spacing: 14


            Rectangle {
                width: 32; height: 32; radius: 10
                color: Theme.m3_primaryContainer
                Text { anchors.centerIn: parent; text: "󰉋"; font.pixelSize: 16; color: Theme.m3_onPrimaryContainer }
            }


            Text {
                Layout.fillWidth: true
                text: SettingsManager.wallpaperDir
                font.pixelSize: 12; font.weight: Font.Medium
                color: Theme.m3_onSurface; elide: Text.ElideMiddle
            }


            Rectangle {
                width: 72; height: 32; radius: 16
                color: changeDirMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                Behavior on color { ColorAnimation { duration: 150 } }
                Text {
                    anchors.centerIn: parent
                    text: Translations.t("wp_folder_change")
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: changeDirMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                }
            }
        }


        MouseArea {
            id: changeDirMouse; anchors.fill: parent
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: FolderPicker.open(SettingsManager.wallpaperDir)
        }
    }
}