// DisplayOutputsSection.qml
// قسم إعدادات مستقل خاص بعرض المكوّنات (البار / الدوك / الأيقونات / الويدجت) على الشاشات المتعددة.
//
// البار والدوك:  SettingsManager.barDisplayMode / dockDisplayMode   → "primary" | "all"
// الأيقونات:     DesktopIconsLogic.desktopIconsOnAllScreens         → bool (مُدارة عبر ملفها الخاص desktopicons.json)
// الويدجت:       SettingsManager.desktopWidgetsOnAllScreens         → bool
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.desktop

ColumnLayout {
    id: displayOutputsRoot
    Layout.fillWidth: true
    spacing: 12

    // ══════════════════════════════════════════
    // ===== بطاقة: نطاق عرض البار والدوك =====
    // ══════════════════════════════════════════
    ContentCard {
        cardTitle: "عرض البار والدوك على الشاشات"

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 6

            SwitchOption {
                Layout.fillWidth: true
                icon:        "󰍹"
                title:       "عرض البار على جميع الشاشات"
                description: "عند التفعيل يظهر البار على كل شاشة متصلة، وعند الإيقاف يظهر على الشاشة الرئيسية فقط"
                checked:     SettingsManager.barDisplayMode === "all"
                onToggled: function(v) {
                    SettingsManager.barDisplayMode = v ? "all" : "primary"
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
            }

            SwitchOption {
                Layout.fillWidth: true
                icon:        "󱡓"
                title:       "عرض الدوك على جميع الشاشات"
                description: "عند التفعيل يظهر الدوك على كل شاشة متصلة، وعند الإيقاف يظهر على الشاشة الرئيسية فقط"
                checked:     SettingsManager.dockDisplayMode === "all"
                onToggled: function(v) {
                    SettingsManager.dockDisplayMode = v ? "all" : "primary"
                }
            }
        }
    }

    // ══════════════════════════════════════════
    // ===== بطاقة: نطاق عرض الأيقونات والويدجت =====
    // ══════════════════════════════════════════
    ContentCard {
        cardTitle: "عرض الأيقونات والويدجت على الشاشات"

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 6

            SwitchOption {
                Layout.fillWidth: true
                icon:        "󰀻"
                title:       "عرض أيقونات سطح المكتب على جميع الشاشات"
                description: "عند التفعيل تظهر أيقونات سطح المكتب (الملفات والمجلدات والتطبيقات) على كل شاشة متصلة"
                checked:     DesktopIconsLogic.desktopIconsOnAllScreens
                onToggled: function(v) {
                    DesktopIconsLogic.setIconsOnAllScreens(v)
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
            }

            SwitchOption {
                Layout.fillWidth: true
                icon:        "󰸉"
                title:       "عرض ويدجتات سطح المكتب على جميع الشاشات"
                description: "عند التفعيل تظهر ويدجتات الساعة والطقس والتقويم والموسيقى وغيرها على كل شاشة متصلة"
                checked:     SettingsManager.desktopWidgetsOnAllScreens
                onToggled: function(v) {
                    SettingsManager.desktopWidgetsOnAllScreens = v
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: "الشاشة الرئيسية تُحدَّد من قسم الشاشات أعلاه. عند إيقاف أي خيار هنا يقتصر عرض العنصر المقابل على الشاشة الرئيسية فقط."
                font.pixelSize: 11
                color: Qt.alpha(Theme.m3_onSurface, 0.55)
                wrapMode: Text.WordWrap
            }
        }
    }

    // ══════════════════════════════════════════
    // ===== بطاقة: الشاشات المتصلة حالياً =====
    // ══════════════════════════════════════════
    ContentCard {
        cardTitle: "الشاشات المتصلة"
        visible: ScreenService.monitors.length > 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 6

            Repeater {
                model: ScreenService.monitors
                delegate: Rectangle {
                    id: monRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 12
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.4)
                    border.color: ScreenService.isPrimary(modelData.name)
                                  ? Qt.alpha(Theme.m3_primary, 0.4)
                                  : Qt.alpha(Theme.m3_outline, 0.08)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: ScreenService.isPrimary(monRow.modelData.name) ? "★" : "󰍹"
                            font.pixelSize: 14
                            color: ScreenService.isPrimary(monRow.modelData.name)
                                   ? Theme.m3_primary
                                   : Qt.alpha(Theme.m3_onSurface, 0.5)
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: monRow.modelData.name
                                  + (ScreenService.isPrimary(monRow.modelData.name) ? " • أساسية" : "")
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.m3_onSurface
                        }

                        Text {
                            text: monRow.modelData.width + "×" + monRow.modelData.height
                            font.pixelSize: 11
                            color: Qt.alpha(Theme.m3_onSurface, 0.5)
                        }
                    }
                }
            }
        }
    }
}