// WallpaperPreviewCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("wp_preview_title")
    cardSubtitle: WallpaperService.currentWallpaper !== ""
                  ? WallpaperService.currentWallpaper.split("/").pop()
                  : Translations.t("wp_no_wallpaper")
    cardIcon: "wallpaper"
    cardBadge: WallpaperService.wallpaperList.length > 0
               ? String(WallpaperService.wallpaperList.length)
               : ""
    elevated: true
    accentColor: Theme.m3_primary
    contentSpacing: 10

    // ─── نافذة العرض التعبيرية (Hero Wallpaper Stage) ───
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        height: 244
        radius: 24
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
        clip: true
        border.color: Qt.alpha(Theme.m3_primary, 0.35)
        border.width: 1.5

        // الصورة
        Image {
            id: wallImg
            anchors.fill: parent
            source: WallpaperService.currentWallpaper !== "" ? "file://" + WallpaperService.currentWallpaper : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            opacity: status === Image.Ready ? 1 : 0
            scale: status === Image.Ready ? 1.0 : 1.04

            Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
        }

        // تدرج سفلي ناعم لإبراز كبسولة الحالة
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 84
            visible: wallImg.status === Image.Ready
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.52) }
            }
        }

        // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
            color: "transparent"
            border.color: Qt.rgba(1, 1, 1, 0.14)
            border.width: 1
            z: 4
            clip: true
        }

        // زر السابق العائم
        WallpaperNavButton {
            z: 5
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 12
            iconText: "󰍞"
            visible: WallpaperService.wallpaperList.length > 1
            onClicked: WallpaperService.prevWallpaper()
        }

        // زر التالي العائم
        WallpaperNavButton {
            z: 5
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 12
            iconText: "󰍟"
            visible: WallpaperService.wallpaperList.length > 1
            onClicked: WallpaperService.nextWallpaper()
        }

        // شاشة التحميل
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
            visible: wallImg.status !== Image.Ready && WallpaperService.currentWallpaper !== ""

            MaterialSymbol {
                anchors.centerIn: parent
                icon: "progress_activity"
                size: 32
                color: Theme.m3_primary
                RotationAnimator on rotation {
                    running: parent.visible
                    from: 0; to: 360; duration: 900; loops: Animation.Infinite
                }
            }
        }

        // حالة عدم وجود خلفية
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10
            visible: WallpaperService.currentWallpaper === ""

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 60; height: 60; radius: 20
                color: Qt.alpha(Theme.m3_primary, 0.14)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "image"
                    size: 30
                    color: Theme.m3_primary
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Translations.t("wp_no_wallpaper")
                font.pixelSize: 13
                font.weight: Font.Bold
                color: Theme.m3_onSurfaceVariant
            }
        }

        // كبسولة الحالة العائمة
        Rectangle {
            z: 5
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.margins: 14
            implicitWidth: Math.min(parent.width - 48, statusRow.implicitWidth + 28)
            height: 36
            radius: 18
            color: Qt.rgba(0.08, 0.08, 0.1, 0.72)
            border.color: Qt.rgba(1, 1, 1, 0.18)
            border.width: 1
            visible: wallImg.status === Image.Ready

            RowLayout {
                id: statusRow
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    visible: WallpaperService.applying || WallpaperService.matugenRunning
                    icon: "progress_activity"
                    size: 16
                    color: "white"
                    RotationAnimator on rotation {
                        running: WallpaperService.applying || WallpaperService.matugenRunning
                        loops: Animation.Infinite
                        from: 0; to: 360; duration: 900; easing.type: Easing.Linear
                    }
                }

                MaterialSymbol {
                    visible: !WallpaperService.matugenRunning && !WallpaperService.applying
                    icon: "palette"
                    size: 15
                    filled: true
                    color: "white"
                }

                Text {
                    text: WallpaperService.applying
                        ? Translations.t("wp_applying")
                        : (WallpaperService.matugenRunning
                            ? Translations.t("wp_updating_colors")
                            : WallpaperService.currentWallpaper.split("/").pop())
                    font.pixelSize: 12
                    font.weight: Font.Black
                    color: "white"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
        }
    }

    // ─── شريط التحكم السفلي ───
    WallpaperControlBar {}

    // ─── مؤشر الصفحات ───
    WallpaperPageDots {}
}