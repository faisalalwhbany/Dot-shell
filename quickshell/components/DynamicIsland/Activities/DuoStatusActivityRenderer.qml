// DuoStatusActivityRenderer.qml
// عارض شارة "iPhone Duo" الموحّدة بأسلوب Material 3 Expressive
// يستخدم مكون MaterialSymbol في جميع البطاقات والكبسولات.

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.components.DynamicIsland

QtObject {
    id: renderer

    property size expandedSize: Qt.size(340, 220)

    function getSignalQualityText(strength, type) {
        if (type === "ethernet") return "ثابتة"
        switch (strength) {
            case 4: return "ممتازة"
            case 3: return "جيدة"
            case 2: return "متوسطة"
            case 1: return "ضعيفة"
            default: return "منقطعة"
        }
    }

    // ==========================================
    // الوضع المصغر (Compact Mode)
    // ==========================================
    property Component compact: Component {
        Item {
            property var activity: null
            anchors.fill: parent

            DuoStatusRing {
                anchors.centerIn: parent
                size: Math.max(20, Math.min(parent.width, parent.height) - 6)
                batteryProgress: activity?.progress ?? 0
                charging: activity?.meta?.charging ?? false
                batteryLow: activity?.meta?.low ?? false
                networkType: activity?.meta?.networkType ?? "wifi"
                signalStrength: activity?.meta?.signalStrength ?? 0
                networkIcon: activity?.meta?.networkIcon ?? "wifi"
            }
        }
    }

    // ==========================================
    // الوضع الموسع (Expanded Mode)
    // ==========================================
    property Component expanded: Component {
        RowLayout {
            id: expandedRoot
            property var activity: null

            readonly property real progressVal: activity?.progress ?? 0
            readonly property bool isCharging: activity?.meta?.charging ?? false
            readonly property bool isLow: activity?.meta?.low ?? false
            readonly property string netType: activity?.meta?.networkType ?? "none"
            readonly property string netLabel: activity?.meta?.networkLabel ?? "غير متصل"
            readonly property int sigStrength: activity?.meta?.signalStrength ?? 0
            readonly property string batStatus: activity?.meta?.batteryStatus ?? "البطارية"
            readonly property string batIcon: activity?.meta?.batteryIcon ?? "battery_full"
            readonly property string netIcon: activity?.meta?.networkIcon ?? "wifi"

            anchors.fill: parent
            anchors.margins: 16
            spacing: 16

            // 1. القسم الأيسر: حلقة Duo الكبيرة مع كبسولة النسبة المئوية
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 86
                spacing: 10

                Item {
                    Layout.preferredWidth: 74
                    Layout.preferredHeight: 74
                    Layout.alignment: Qt.AlignHCenter

                    DuoStatusRing {
                        anchors.centerIn: parent
                        size: 72
                        batteryProgress: expandedRoot.progressVal
                        charging: expandedRoot.isCharging
                        batteryLow: expandedRoot.isLow
                        networkType: expandedRoot.netType
                        signalStrength: expandedRoot.sigStrength
                        networkIcon: expandedRoot.netIcon
                    }
                }

                // كبسولة النسبة المئوية تحت الحلقة
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: Math.max(58, badgeRow.implicitWidth + 16)
                    radius: 12
                    color: expandedRoot.isCharging
                        ? Qt.alpha(Theme.m3_primary, 0.18)
                        : (expandedRoot.isLow ? Qt.alpha(Theme.m3_error, 0.18) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7))

                    RowLayout {
                        id: badgeRow
                        anchors.centerIn: parent
                        spacing: 3

                        MaterialSymbol {
                            visible: expandedRoot.isCharging
                            icon: "bolt"
                            size: 14
                            filled: true
                            iconWeight: 600
                            color: Theme.m3_primary
                        }

                        Text {
                            text: activity?.subtitle ?? "0%"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: expandedRoot.isCharging
                                ? Theme.m3_primary
                                : (expandedRoot.isLow ? Theme.m3_error : Theme.m3_onSurface)
                        }
                    }
                }
            }

            // 2. القسم الأيمن: بطاقتا البطارية والشبكة
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                // --- بطاقة البطارية ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 18
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh ?? Theme.m3_surfaceVariant, 0.55)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            MaterialSymbol {
                                icon: expandedRoot.batIcon
                                size: 18
                                filled: true
                                animateChange: true
                                color: expandedRoot.isCharging
                                    ? Theme.m3_primary
                                    : (expandedRoot.isLow ? Theme.m3_error : "#34D399")
                            }

                            Text {
                                text: expandedRoot.batStatus
                                color: Theme.m3_onSurface
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: activity?.subtitle ?? ""
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                        }

                        // شريط تقدم البطارية
                        ProgressBar {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            value: expandedRoot.progressVal

                            barColor: expandedRoot.isCharging
                                ? Theme.m3_primary
                                : (expandedRoot.isLow ? Theme.m3_error : "#34D399")

                            Behavior on barColor { ColorAnimation { duration: 350 } }
                        }
                    }
                }

                // --- بطاقة الشبكة ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 18
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh ?? Theme.m3_surfaceVariant, 0.55)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            MaterialSymbol {
                                icon: expandedRoot.netIcon
                                size: 18
                                filled: expandedRoot.netType !== "none" && expandedRoot.sigStrength > 0
                                animateChange: true
                                color: expandedRoot.netType === "none"
                                    ? Qt.alpha(Theme.m3_onSurface, 0.4)
                                    : (expandedRoot.netType === "ethernet" ? "#34D399" : "#58B2FF")
                            }

                            Text {
                                text: expandedRoot.netLabel
                                color: Theme.m3_onSurface
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: renderer.getSignalQualityText(expandedRoot.sigStrength, expandedRoot.netType)
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        // كبسولات الإشارة الأربع
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            Repeater {
                                model: 4
                                delegate: Rectangle {
                                    required property int index
                                    readonly property bool activeBar: index < expandedRoot.sigStrength
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 6
                                    radius: 3
                                    color: activeBar
                                        ? (expandedRoot.netType === "ethernet" ? "#34D399" : "#58B2FF")
                                        : Qt.alpha(Theme.m3_onSurface, 0.12)

                                    Behavior on color { ColorAnimation { duration: 250 } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}