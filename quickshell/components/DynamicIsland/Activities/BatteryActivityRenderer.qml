// BatteryActivityRenderer.qml
// عارض نشاط البطارية وأوضاع الطاقة — ألوان حسب الحالة (tone).

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.components.DynamicIsland
import qs.services

QtObject {
    id: renderer

    property size expandedSize: Qt.size(390, 400)

    // ── لون الحالة ──
    function toneColor(tone) {
        switch (tone) {
        case "critical":  return Theme.m3_error
        case "low":       return "#ffa726"
        case "charging":  return "#69db7c"
        case "unplugged": return "#74c0fc"
        default:          return Theme.m3_primary   // full / normal
        }
    }

    property Component compact: Component {
        RowLayout {
            property var activity: null
            readonly property bool isCharging: activity?.meta?.charging ?? false
            readonly property bool isLow: activity?.meta?.low ?? false
            readonly property string tone: activity?.meta?.tone ?? "normal"
            readonly property color toneCol: renderer.toneColor(tone)

            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 13
            spacing: 8

            BatteryRing {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                Layout.alignment: Qt.AlignVCenter
                pulsing: tone === "low" || tone === "critical"
                pulseDuration: tone === "critical" ? 650 : 1000
                size: 30
                strokeWidth: 2
                strokeMargin: 1
                progress: activity?.progress ?? 0
                charging: isCharging
                isLow: isLow
                ringColor: toneCol
            }
            Text {
                Layout.fillWidth: true
                text: activity?.title ?? ""
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                elide: Text.ElideRight
            }
            Text {
                text: activity?.subtitle ?? ""
                color: toneCol
                font.pixelSize: 10
                font.weight: Font.Bold
                Layout.alignment: Qt.AlignVCenter
                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }
    }

    property Component bead: Component {
        Item {
            property var activity: null
            readonly property bool isCharging: activity?.meta?.charging ?? false
            readonly property bool isLow: activity?.meta?.low ?? false
            readonly property string tone: activity?.meta?.tone ?? "normal"
            readonly property color toneCol: renderer.toneColor(tone)

            anchors.fill: parent
            BatteryRing {
                anchors.centerIn: parent
                size: Math.min(parent.width, parent.height) - 4
                pulsing: tone === "low" || tone === "critical"
                pulseDuration: tone === "critical" ? 650 : 1000
                strokeWidth: 3
                strokeMargin: 1
                progress: activity?.progress ?? 0
                charging: isCharging
                isLow: isLow
                ringColor: toneCol
            }
        }
    }

    // ── الحالة الموسّعة ──
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            readonly property bool isCharging: root.activity?.meta?.charging ?? false
            readonly property bool isLow: root.activity?.meta?.low ?? false
            readonly property string tone: root.activity?.meta?.tone ?? "normal"
            readonly property color toneCol: renderer.toneColor(root.tone)

            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    BatteryRing {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        Layout.alignment: Qt.AlignVCenter
                        pulsing: root.tone === "low" || root.tone === "critical"
                        pulseDuration: root.tone === "critical" ? 650 : 1000
                        size: 48
                        strokeWidth: 3
                        strokeMargin: 1.5
                        progress: root.activity?.progress ?? 0
                        charging: root.isCharging
                        isLow: root.isLow
                        ringColor: root.toneCol
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: root.activity?.title ?? ""
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: root.activity?.subtitle ?? ""
                            color: (root.tone === "normal" || root.tone === "full")
                                   ? Theme.m3_onSurfaceVariant : root.toneCol
                            font.pixelSize: 12
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_onSurface, 0.08) }

                    RowLayout {
                        spacing: 4
                        MaterialSymbol {
                            icon: "tune"
                            size: 13
                            color: Qt.alpha(Theme.m3_onSurface, 0.5)
                        }
                        Text {
                            text: qsTr("وضع الطاقة")
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Qt.alpha(Theme.m3_onSurface, 0.5)
                            font.letterSpacing: 0.5
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_onSurface, 0.08) }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { id: "performance", label: qsTr("أداء عالٍ"),    sub: qsTr("أقصى أداء ممكن"),         icon: "speed",   accent: "#ff6b6b"         },
                            { id: "balanced",    label: qsTr("متوازن"),        sub: qsTr("توازن الأداء والكفاءة"),  icon: "balance", accent: Theme.m3_primary },
                            { id: "power-saver", label: qsTr("توفير الطاقة"), sub: qsTr("أطول عمر ممكن للبطارية"), icon: "eco",     accent: "#69db7c"         }
                        ]

                        delegate: Rectangle {
                            id: profileItem
                            Layout.fillWidth: true
                            height: 56; radius: 18

                            required property var modelData
                            readonly property bool active: BatteryManager.currentProfile === modelData.id

                            color: active
                                   ? Qt.alpha(modelData.accent, 0.15)
                                   : (itemHover.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.05) : "transparent")

                            border.color: active
                                          ? Qt.alpha(modelData.accent, 0.4)
                                          : (itemHover.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent")
                            border.width: 1

                            Behavior on color        { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
                            Behavior on border.color { ColorAnimation { duration: 250 } }

                            scale: itemHover.pressed ? 0.96 : 1.0
                            Behavior on scale {
                                NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 14
                                spacing: 12

                                Rectangle {
                                    width: 34; height: 34; radius: 17
                                    color: profileItem.active
                                           ? Qt.alpha(modelData.accent, 0.25)
                                           : Qt.alpha(Theme.m3_onSurface, 0.06)
                                    Behavior on color { ColorAnimation { duration: 250 } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: modelData.icon
                                        size: 19
                                        filled: profileItem.active
                                        iconWeight: profileItem.active ? 600 : 400
                                        color: profileItem.active ? modelData.accent : Qt.alpha(Theme.m3_onSurface, 0.6)
                                        scale: profileItem.active ? 1.15 : 1.0
                                        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 13
                                        font.weight: profileItem.active ? Font.Bold : Font.Medium
                                        color: profileItem.active ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.8)
                                    }
                                    Text {
                                        text: modelData.sub
                                        font.pixelSize: 10
                                        color: Qt.alpha(Theme.m3_onSurface, profileItem.active ? 0.65 : 0.45)
                                    }
                                }

                                MaterialSymbol {
                                    icon: "check_circle"
                                    size: 20
                                    filled: true
                                    iconWeight: 600
                                    color: modelData.accent
                                    opacity: profileItem.active ? 1.0 : 0.0
                                    scale: profileItem.active ? 1.0 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                    Behavior on scale   { NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
                                }
                            }

                            MouseArea {
                                id: itemHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!profileItem.active && typeof BatteryManager.setProfile === "function")
                                        BatteryManager.setProfile(modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}