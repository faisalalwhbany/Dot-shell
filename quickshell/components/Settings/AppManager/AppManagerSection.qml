// AppManagerSection.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings
import qs.components.Settings.AppManager.Modules

ColumnLayout {
    id: root
    spacing: 8

    property int currentTab: 0

    readonly property var tabsModel: [
        {
            label: "التطبيقات",
            icon: "apps",
            bg: Theme.m3_primaryContainer,
            fg: Theme.m3_onPrimaryContainer,
            accent: Theme.m3_primary
        },
        {
            label: "تحديثات",
            icon: "system_update_alt",
            bg: Theme.m3_tertiaryContainer,
            fg: Theme.m3_onTertiaryContainer,
            accent: Theme.m3_tertiary
        },
        {
            label: "العمليات",
            icon: "monitoring",
            bg: Theme.m3_secondaryContainer,
            fg: Theme.m3_onSecondaryContainer,
            accent: Theme.m3_secondary
        },
        {
            label: "افتراضي",
            icon: "app_registration",
            bg: Theme.m3_primaryContainer,
            fg: Theme.m3_onPrimaryContainer,
            accent: Theme.m3_primary
        }
    ]

    readonly property var activeTabMeta: tabsModel[currentTab] || tabsModel[0]

    // ══════════════════════════════════════════════════════════
    // 1) شريط التنقل التعبيري (M3 Expressive Floating Pill Bar)
    // ══════════════════════════════════════════════════════════
    ContentCard {
        cardTitle: ""
        Layout.fillWidth: true

        Rectangle {
            id: navTrack
            Layout.fillWidth: true
            height: 62
            radius: 31
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.72)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.32)
            border.width: 1

            // الكبسولة المنزلقة خلف التبويب النشط
            Rectangle {
                id: activePill
                readonly property real slotWidth: (navTrack.width - 10) / root.tabsModel.length
                x: 5 + root.currentTab * slotWidth
                y: 5
                width: slotWidth
                height: navTrack.height - 10
                radius: height / 2
                color: root.activeTabMeta.bg
                border.color: Qt.alpha(root.activeTabMeta.accent, 0.35)
                border.width: 1.5

                Behavior on x {
                    NumberAnimation {
                        duration: 320
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.08
                    }
                }
                Behavior on color        { ColorAnimation { duration: 220 } }
                Behavior on border.color { ColorAnimation { duration: 220 } }

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.14)
                    shadowBlur: 0.7
                    shadowVerticalOffset: 2
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 0

                Repeater {
                    model: root.tabsModel

                    delegate: Item {
                        id: tabItem
                        required property var modelData
                        required property int index

                        readonly property bool isActive: root.currentTab === index
                        readonly property bool isUpdatesTab: index === 1
                        readonly property int updatesBadgeCount: isUpdatesTab ? UpdatesService.totalCount : 0

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        scale: tabM.pressed ? 0.93 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        // تأثير تحويم ناعم للتبويبات غير النشطة
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: height / 2
                            color: Qt.alpha(Theme.m3_onSurface, 0.06)
                            opacity: (tabM.containsMouse && !tabItem.isActive) ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 7

                            // حاوية أيقونة دائرية تتفاعل عند التفعيل
                            Rectangle {
                                width: tabItem.isActive ? 30 : 26
                                height: tabItem.isActive ? 30 : 26
                                radius: tabItem.isActive ? 11 : 13
                                color: tabItem.isActive
                                       ? Qt.alpha(modelData.fg, 0.14)
                                       : "transparent"

                                Behavior on width  { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                Behavior on color  { ColorAnimation  { duration: 200 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.icon
                                    size: tabItem.isActive ? 19 : 17
                                    filled: tabItem.isActive
                                    iconWeight: tabItem.isActive ? 600 : 400
                                    color: tabItem.isActive ? modelData.fg : Theme.m3_onSurfaceVariant
                                }
                            }

                            Text {
                                text: modelData.label
                                font.pixelSize: 13
                                font.weight: tabItem.isActive ? Font.Black : Font.DemiBold
                                color: tabItem.isActive ? modelData.fg : Theme.m3_onSurfaceVariant
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }

                            // شارة عدد التحديثات المتاحة
                            Rectangle {
                                id: updatesBadge
                                visible: tabItem.isUpdatesTab && tabItem.updatesBadgeCount > 0
                                implicitWidth: Math.max(badgeTxt.implicitWidth + 11, 20)
                                implicitHeight: 20
                                radius: 10
                                color: Theme.m3_error
                                border.color: tabItem.isActive ? modelData.bg : Theme.m3_surfaceContainerHigh
                                border.width: 1.5

                                scale: visible ? 1.0 : 0.0
                                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }

                                Text {
                                    id: badgeTxt
                                    anchors.centerIn: parent
                                    text: tabItem.updatesBadgeCount
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: Theme.m3_onError

                                    onTextChanged: badgeBounce.restart()
                                    SequentialAnimation {
                                        id: badgeBounce
                                        NumberAnimation { target: updatesBadge; property: "scale"; to: 1.28; duration: 130; easing.type: Easing.OutBack }
                                        NumberAnimation { target: updatesBadge; property: "scale"; to: 1.0;  duration: 180; easing.type: Easing.OutBack }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: tabM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.currentTab = index
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // 2) منطقة المحتوى المتبدلة (Smooth Animated Content Area)
    // ══════════════════════════════════════════════════════════
    Item {
        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true

        Loader {
            id: appsTab
            anchors.fill: parent
            active: root.currentTab === 0
            visible: opacity > 0.01
            opacity: root.currentTab === 0 ? 1.0 : 0.0
            scale:   root.currentTab === 0 ? 1.0 : 0.98
            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            sourceComponent: InstalledAppsTab_v2 {}
        }

        Loader {
            id: updatesTabLoader
            anchors.fill: parent
            active: root.currentTab === 1
            visible: opacity > 0.01
            opacity: root.currentTab === 1 ? 1.0 : 0.0
            scale:   root.currentTab === 1 ? 1.0 : 0.98
            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            sourceComponent: UpdatesTab {}
        }

        Loader {
            id: procsTab
            anchors.fill: parent
            active: root.currentTab === 2
            visible: opacity > 0.01
            opacity: root.currentTab === 2 ? 1.0 : 0.0
            scale:   root.currentTab === 2 ? 1.0 : 0.98
            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            sourceComponent: RunningProcessesTab {}
        }

        Loader {
            id: defaultAppsTabLoader
            anchors.fill: parent
            active: root.currentTab === 3
            visible: opacity > 0.01
            opacity: root.currentTab === 3 ? 1.0 : 0.0
            scale:   root.currentTab === 3 ? 1.0 : 0.98
            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            sourceComponent: DefaultAppsTab {}
        }
    }
}