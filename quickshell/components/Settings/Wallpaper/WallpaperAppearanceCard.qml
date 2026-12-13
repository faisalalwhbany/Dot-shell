// WallpaperAppearanceCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.services
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("wp_appearance_title")
    cardIcon: MaterialColors.isDark ? "dark_mode" : "light_mode"
    cardBadge: MaterialColors.isDark ? "Dark" : "Light"
    accentColor: Theme.m3_primary
    contentSpacing: 8

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 70
        radius: 22
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: MaterialColors.isDark
                       ? Qt.alpha(Theme.m3_primaryContainer, 0.55)
                       : Qt.alpha(Theme.m3_tertiaryContainer, 0.55)
            }
            GradientStop {
                position: 1.0
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
            }
        }
        border.color: Qt.alpha(Theme.m3_primary, 0.3)
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 10
            spacing: 12

            // حاوية Squircle لأيقونة الوضع
            Rectangle {
                width: 44; height: 44; radius: 15
                color: Theme.m3_primary
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: MaterialColors.isDark ? "dark_mode" : "light_mode"
                    size: 22
                    filled: true
                    color: Theme.m3_onPrimary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: MaterialColors.isDark
                        ? Translations.t("wp_appearance_dark")
                        : Translations.t("wp_appearance_light")
                    font.pixelSize: 14
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }

                Text {
                    text: Translations.t("wp_appearance_desc")
                    font.pixelSize: 11
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // مبدّل كبسولي منزلق (Expressive Sliding Pill Switcher)
            Rectangle {
                width: 112; height: 42; radius: 21
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
                border.width: 1

                // المؤشر المنزلق
                Rectangle {
                    width: (parent.width - 8) / 2
                    height: parent.height - 6
                    radius: 18
                    color: Theme.m3_primary
                    y: 3
                    x: MaterialColors.isDark
                       ? (LayoutMirroring.enabled ? 3 : parent.width - width - 3)
                       : (LayoutMirroring.enabled ? parent.width - width - 3 : 3)

                    Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.45 } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 3
                    spacing: 2

                    // زر الفاتح
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "light_mode"
                            size: 19
                            filled: !MaterialColors.isDark
                            color: !MaterialColors.isDark ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { if (MaterialColors.isDark) MaterialColors.toggleTheme() }
                        }
                    }

                    // زر الداكن
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "dark_mode"
                            size: 19
                            filled: MaterialColors.isDark
                            color: MaterialColors.isDark ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { if (!MaterialColors.isDark) MaterialColors.toggleTheme() }
                        }
                    }
                }
            }
        }
    }
}