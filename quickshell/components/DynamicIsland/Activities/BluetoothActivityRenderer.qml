// BluetoothActivityRenderer.qml
import QtQuick
import QtQuick.Layouts
import qs.services 1.0
import qs.themes 1.0

QtObject {
    id: renderer

    property size expandedSize: Qt.size(350, 220)

    // دالة مساعدة للبحث عن كائن الجهاز الحقيقي في BluetoothManager
    function findDevice(address, title) {
        const list = BluetoothManager.allDevices || []
        for (let i = 0; i < list.length; i++) {
            const d = list[i]
            if (!d) continue
            if (address && d.address === address) return d
            if (title && d.name === title) return d
        }
        return null
    }

    // =====================================================================
    // 1. العرض المصغر داخل الحبة (Compact Pill)
    // =====================================================================
    property Component compact: Component {
        RowLayout {
            id: compactRoot
            property var activity: null

            readonly property bool isConnected: activity?.meta?.connected ?? true
            readonly property string devAddr: activity?.meta?.address ?? ""
            readonly property var liveDev: renderer.findDevice(devAddr, activity?.title ?? "")
            readonly property string devIcon: liveDev
                                              ? BluetoothManager.getDeviceIcon(liveDev)
                                              : (activity?.meta?.icon ?? (isConnected ? "󰂱" : "󰂲"))
            readonly property bool hasBat: (activity?.meta?.battery ?? undefined) !== undefined
            readonly property int batPct: hasBat ? activity.meta.battery : 0
            readonly property color batTone: batPct >= 50 ? "#A3BE8C" : (batPct >= 20 ? "#EBCB8B" : Theme.m3_error)

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            // شارة أيقونة الجهاز
            Rectangle {
                width: 24
                height: 24
                radius: 12
                Layout.alignment: Qt.AlignVCenter
                color: compactRoot.isConnected
                       ? Qt.alpha(Theme.m3_primary, 0.22)
                       : Qt.alpha(Theme.m3_error, 0.18)

                Text {
                    anchors.centerIn: parent
                    text: compactRoot.devIcon
                    font.pixelSize: 13
                    color: compactRoot.isConnected ? Theme.m3_primary : Theme.m3_error
                }
            }

            // اسم الجهاز
            Text {
                Layout.fillWidth: true
                text: activity?.title ?? ""
                color: Theme.m3_onSurface
                font.pixelSize: 12
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            // شارة البطارية أو حالة الاتصال
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                height: 22
                implicitWidth: pillStatusRow.implicitWidth + 14
                radius: 11
                color: compactRoot.isConnected
                       ? (compactRoot.hasBat ? Qt.alpha(compactRoot.batTone, 0.18) : Qt.alpha(Theme.m3_primaryContainer, 0.7))
                       : Qt.alpha(Theme.m3_errorContainer, 0.65)

                RowLayout {
                    id: pillStatusRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        visible: compactRoot.isConnected && compactRoot.hasBat
                        text: compactRoot.liveDev ? BluetoothManager.getDeviceBatteryIcon(compactRoot.liveDev) : "󰁹"
                        font.pixelSize: 11
                        color: compactRoot.batTone
                    }

                    Text {
                        text: compactRoot.isConnected
                              ? (compactRoot.hasBat ? (compactRoot.batPct + "%") : "متّصل")
                              : "مفصول"
                        font.pixelSize: 10
                        font.weight: Font.Black
                        color: compactRoot.isConnected
                               ? (compactRoot.hasBat ? compactRoot.batTone : Theme.m3_onPrimaryContainer)
                               : Theme.m3_onErrorContainer
                    }
                }
            }
        }
    }

    // =====================================================================
    // 2. العرض الموسع الاحترافي (Expanded M3 Expressive Card)
    // =====================================================================
    property Component expanded: Component {
        ColumnLayout {
            id: expRoot
            property var activity: null

            readonly property bool isConnected: activity?.meta?.connected ?? true
            readonly property string devAddr: activity?.meta?.address ?? ""
            readonly property var liveDev: renderer.findDevice(devAddr, activity?.title ?? "")
            readonly property string devIcon: liveDev
                                              ? BluetoothManager.getDeviceIcon(liveDev)
                                              : (activity?.meta?.icon ?? (isConnected ? "󰂱" : "󰂲"))
            readonly property bool hasBat: (activity?.meta?.battery ?? undefined) !== undefined
            readonly property int batPct: hasBat ? activity.meta.battery : 0
            readonly property color batTone: batPct >= 50 ? "#A3BE8C" : (batPct >= 20 ? "#EBCB8B" : Theme.m3_error)
            readonly property string activeCodec: (isConnected && liveDev) ? BluetoothManager.getCurrentCodec(liveDev) : ""

            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // --- الصف العلوي: أيقونة Squircle + اسم الجهاز + شارة الكودك ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                // حاوية أيقونة الجهاز بتصميم M3 Squircle
                Rectangle {
                    width: 46
                    height: 46
                    radius: expRoot.isConnected ? 16 : 23
                    color: expRoot.isConnected
                           ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
                           : Qt.alpha(Theme.m3_errorContainer, 0.65)
                    border.width: 1
                    border.color: expRoot.isConnected
                                  ? Qt.alpha(Theme.m3_primary, 0.45)
                                  : Qt.alpha(Theme.m3_error, 0.40)

                    Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }

                    Text {
                        anchors.centerIn: parent
                        text: expRoot.devIcon
                        font.pixelSize: 22
                        color: expRoot.isConnected ? Theme.m3_onPrimaryContainer : Theme.m3_onErrorContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        text: activity?.title ?? "جهاز بلوتوث"
                        color: Theme.m3_onSurface
                        font.pixelSize: 14
                        font.weight: Font.Black
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        spacing: 6

                        // نقطة حالة نابضة
                        Rectangle {
                            width: 7
                            height: 7
                            radius: 3.5
                            color: expRoot.isConnected ? "#A3BE8C" : Theme.m3_error
                        }

                        Text {
                            text: expRoot.isConnected ? "متّصل الآن" : "انقطع الاتصال"
                            color: expRoot.isConnected ? Theme.m3_primary : Theme.m3_error
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }

                        // شارة الكودك الصوتي إن وجد (LDAC / AAC / aptX...)
                        Rectangle {
                            visible: expRoot.activeCodec !== ""
                            height: 18
                            implicitWidth: codecTxt.implicitWidth + 12
                            radius: 6
                            color: Qt.alpha(Theme.m3_tertiaryContainer, 0.85)

                            Text {
                                id: codecTxt
                                anchors.centerIn: parent
                                text: expRoot.activeCodec
                                font.pixelSize: 9
                                font.weight: Font.Black
                                color: Theme.m3_onTertiaryContainer
                            }
                        }
                    }
                }
            }

            // --- شريط مستوى البطارية التفاعلي ---
            ColumnLayout {
                visible: expRoot.isConnected && expRoot.hasBat
                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "مستوى البطارية"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.m3_onSurfaceVariant
                        Layout.fillWidth: true
                    }
                    Text {
                        text: (expRoot.liveDev ? BluetoothManager.getDeviceBatteryIcon(expRoot.liveDev) + " " : "") + expRoot.batPct + "%"
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: expRoot.batTone
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 8
                    radius: 4
                    color: Qt.alpha(Theme.m3_onSurface, 0.12)

                    Rectangle {
                        height: parent.height
                        radius: 4
                        width: parent.width * Math.max(0.04, Math.min(1.0, activity?.progress ?? 0))
                        color: expRoot.batTone
                        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // --- أزرار التحكم السريعة (فصل / إعادة اتصال) ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                // زر فصل أو إعادة اتصال بالجهاز مباشرة
                Rectangle {
                    visible: expRoot.liveDev !== null
                    Layout.fillWidth: true
                    height: 36
                    radius: actionMouse.pressed ? 11 : 15
                    scale: actionMouse.pressed ? 0.96 : 1.0
                    color: expRoot.isConnected
                           ? (actionMouse.containsMouse ? Qt.alpha(Theme.m3_error, 0.24) : Qt.alpha(Theme.m3_errorContainer, 0.65))
                           : (actionMouse.containsMouse ? Qt.lighter(Theme.m3_primary, 1.08) : Theme.m3_primary)
                    border.width: 1
                    border.color: expRoot.isConnected ? Qt.alpha(Theme.m3_error, 0.4) : Theme.m3_primary

                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: expRoot.isConnected ? "󰂲" : "󰂱"
                            font.pixelSize: 15
                            color: expRoot.isConnected ? Theme.m3_error : Theme.m3_onPrimary
                        }
                        Text {
                            text: expRoot.isConnected ? "فصل الجهاز" : "إعادة الاتصال"
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: expRoot.isConnected ? Theme.m3_onErrorContainer : Theme.m3_onPrimary
                        }
                    }

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!expRoot.liveDev) return
                            if (expRoot.isConnected)
                                BluetoothManager.disconnectDevice(expRoot.liveDev)
                            else
                                BluetoothManager.connectDevice(expRoot.liveDev)
                        }
                    }
                }
            }
        }
    }
}