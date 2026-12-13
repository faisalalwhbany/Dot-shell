// components/Settings/BarSettings.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property bool isIsland: SettingsManager.barStyle === "island"

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Item { Layout.preferredHeight: 4 }

        // ═════════════════════════════════════════════════════════════════
        // بطاقة اختيار نمط الشريط (Expressive Style Switcher)
        // ═════════════════════════════════════════════════════════════════
        ContentCard {
            Layout.fillWidth: true
            cardTitle: Translations.t("bar_style_section")
            cardSubtitle: root.isIsland
                          ? Translations.t("bar_style_island")
                          : Translations.t("bar_style_bar")
            cardIcon: root.isIsland ? "album" : "toolbar"
            cardBadge: root.isIsland ? "Island" : "Bar"
            elevated: true
            accentColor: root.isIsland ? Theme.m3_tertiary : Theme.m3_primary
            contentSpacing: 10

            // مبدّل كبسولي منزلق بين الشريط والجزيرة الديناميكية
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                height: 54
                radius: 27
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: 1

                // المؤشر المنزلق
                Rectangle {
                    width: (parent.width - 10) / 2
                    height: parent.height - 8
                    radius: 23
                    color: root.isIsland ? Theme.m3_tertiaryContainer : Theme.m3_primaryContainer
                    border.color: root.isIsland ? Qt.alpha(Theme.m3_tertiary, 0.45) : Qt.alpha(Theme.m3_primary, 0.45)
                    border.width: 1.5
                    x: root.isIsland
                       ? (LayoutMirroring.enabled ? 4 : parent.width - width - 4)
                       : (LayoutMirroring.enabled ? parent.width - width - 4 : 4)
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on x     { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 0.45 } }
                    Behavior on color { ColorAnimation  { duration: 200 } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 4

                    Repeater {
                        model: [
                            { val: "bar",    icon: "toolbar", labelKey: "bar_style_bar"    },
                            { val: "island", icon: "album",   labelKey: "bar_style_island" }
                        ]
                        delegate: Item {
                            required property var modelData
                            readonly property bool active: SettingsManager.barStyle === modelData.val

                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 19
                                    filled: active
                                    iconWeight: active ? 600 : 400
                                    color: active
                                           ? (modelData.val === "island" ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer)
                                           : Theme.m3_onSurfaceVariant
                                }

                                Text {
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 13
                                    font.weight: active ? Font.Black : Font.Bold
                                    color: active
                                           ? (modelData.val === "island" ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer)
                                           : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsManager.barStyle = modelData.val
                            }
                        }
                    }
                }
            }
        }

        // تحميل إعدادات النمط المختار
        Loader {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            sourceComponent: root.isIsland ? islandComp : barComp
        }
    }

    Component { id: barComp;    BarStripSettings {} }
    Component { id: islandComp; IslandSettings   {} }
}