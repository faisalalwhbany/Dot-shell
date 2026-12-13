// WallpaperPageDots.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services

Rectangle {
    Layout.alignment: Qt.AlignHCenter
    Layout.topMargin: 4
    Layout.bottomMargin: 4
    visible: WallpaperService.wallpaperList.length > 1 && WallpaperService.wallpaperList.length <= 25

    implicitWidth: dotsRow.implicitWidth + 20
    height: 22
    radius: 11
    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
    border.width: 1

    Row {
        id: dotsRow
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: WallpaperService.wallpaperList.length
            delegate: Rectangle {
                required property int index
                readonly property bool isCurrent: index === WallpaperService.currentIndex

                width: isCurrent ? 22 : 7
                height: 7
                radius: 3.5
                color: isCurrent
                    ? Theme.m3_primary
                    : (dotMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.5) : Qt.alpha(Theme.m3_onSurfaceVariant, 0.35))

                Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation  { duration: 200 } }

                MouseArea {
                    id: dotMouse
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WallpaperService.applyWallpaper(index)
                }
            }
        }
    }
}