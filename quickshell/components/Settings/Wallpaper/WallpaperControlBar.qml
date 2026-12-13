// WallpaperControlBar.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

RowLayout {
    id: root
    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    Layout.topMargin: 2
    spacing: 8

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0

    // زر السابق
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        height: 46
        radius: prevNavMouse.containsPress ? 12 : 23
        scale: prevNavMouse.containsPress ? 0.95 : 1.0
        enabled: WallpaperService.wallpaperList.length > 1
        opacity: enabled ? 1.0 : 0.42
        color: prevNavMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
        border.color: prevNavMouse.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.35)
        border.width: 1

        Behavior on color  { ColorAnimation  { duration: 150 } }
        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 7
            MaterialSymbol {
                icon: root.isRtl ? "skip_next" : "skip_previous"
                size: 18
                filled: true
                color: prevNavMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
            }
            Text {
                text: Translations.t("wp_prev")
                font.pixelSize: 12
                font.weight: Font.Black
                color: prevNavMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
            }
        }

        MouseArea {
            id: prevNavMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: WallpaperService.prevWallpaper()
        }
    }

    // شارة العداد
    Rectangle {
        visible: WallpaperService.wallpaperList.length > 0
        implicitWidth: counterTxt.implicitWidth + 24
        height: 46
        radius: 23
        color: Theme.m3_primaryContainer
        border.color: Qt.alpha(Theme.m3_primary, 0.35)
        border.width: 1

        Text {
            id: counterTxt
            anchors.centerIn: parent
            text: (WallpaperService.currentIndex + 1) + " / " + WallpaperService.wallpaperList.length
            font.pixelSize: 12
            font.weight: Font.Black
            color: Theme.m3_onPrimaryContainer
        }
    }

    // زر الاختيار العشوائي (Shuffle)
    Rectangle {
        width: 46; height: 46
        radius: shuffleMouse.containsPress ? 12 : 23
        scale: shuffleMouse.containsPress ? 0.92 : 1.0
        enabled: WallpaperService.wallpaperList.length > 1
        opacity: enabled ? 1.0 : 0.42
        color: shuffleMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
        border.color: Qt.alpha(Theme.m3_tertiary, 0.4)
        border.width: 1

        Behavior on color  { ColorAnimation  { duration: 150 } }
        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        MaterialSymbol {
            anchors.centerIn: parent
            icon: "shuffle"
            size: 19
            filled: true
            color: shuffleMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
        }

        MouseArea {
            id: shuffleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: WallpaperService.applyWallpaper(Math.floor(Math.random() * WallpaperService.wallpaperList.length))
        }
    }

    // زر التالي
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        height: 46
        radius: nextNavMouse.containsPress ? 12 : 23
        scale: nextNavMouse.containsPress ? 0.95 : 1.0
        enabled: WallpaperService.wallpaperList.length > 1
        opacity: enabled ? 1.0 : 0.42
        color: nextNavMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
        border.color: nextNavMouse.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.35)
        border.width: 1

        Behavior on color  { ColorAnimation  { duration: 150 } }
        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 7
            Text {
                text: Translations.t("wp_next")
                font.pixelSize: 12
                font.weight: Font.Black
                color: nextNavMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
            }
            MaterialSymbol {
                icon: root.isRtl ? "skip_previous" : "skip_next"
                size: 18
                filled: true
                color: nextNavMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
            }
        }

        MouseArea {
            id: nextNavMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: WallpaperService.nextWallpaper()
        }
    }
}