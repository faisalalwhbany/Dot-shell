// HotspotMenu.qml
// ── إعدادات نقطة الاتصال بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.components.controlcenter

Item {
    id: menu
    required property var qsRoot
    anchors.fill: parent

    readonly property var meta: qsRoot.activity?.meta
    readonly property bool active: meta?.hotspotActive ?? false
    readonly property int clients: meta?.hotspotClients ?? 0

    function commit() {
        qsRoot.controls.setHotspotConfig?.(ssidIn.text, passIn.text, meta?.hotspotBand ?? "bg")
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── 1. شريط حالة نقطة الاتصال ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 58
            radius: menu.active ? 29 : 20
            color: menu.active
                ? Qt.alpha(Theme.m3_primary, 0.15)
                : Theme.m3_surfaceContainer

            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
            Behavior on color { ColorAnimation { duration: 200 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    radius: menu.active ? 19 : 12
                    color: menu.active ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)

                    Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: menu.active ? "wifi_tethering" : "wifi_tethering_off"
                        size: 20
                        color: menu.active ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: menu.active ? "نقطة الاتصال نشطة" : "نقطة الاتصال متوقفة"
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: menu.active
                            ? "أوقف نقطة الاتصال أولاً لتعديل الإعدادات (" + menu.clients + " متصل)"
                            : "يمكنك تخصيص اسم الشبكة وكلمة المرور والنطاق"
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // ── 2. حقل اسم الشبكة (SSID) ──
        Rectangle {
            Layout.fillWidth: true
            height: 58
            radius: ssidIn.activeFocus ? 22 : 18
            opacity: menu.active ? 0.55 : 1.0
            color: ssidIn.activeFocus ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer
            border.width: ssidIn.activeFocus ? 2 : 1
            border.color: ssidIn.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outline, 0.25)

            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                MaterialSymbol {
                    icon: "badge"
                    size: 20
                    color: ssidIn.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "اسم الشبكة (SSID)"
                        color: ssidIn.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    TextInput {
                        id: ssidIn
                        Layout.fillWidth: true
                        enabled: !menu.active
                        text: menu.meta?.hotspotSsid ?? ""
                        maximumLength: 32
                        color: Theme.m3_onSurface
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        selectByMouse: true
                        onEditingFinished: menu.commit()
                    }
                }
            }
        }

        // ── 3. حقل كلمة المرور (Password) ──
        Rectangle {
            id: passBox
            Layout.fillWidth: true
            height: 58
            radius: passIn.activeFocus ? 22 : 18
            opacity: menu.active ? 0.55 : 1.0
            readonly property bool bad: passIn.text.length < 8

            color: passIn.activeFocus ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer
            border.width: (passIn.activeFocus || bad) ? 2 : 1
            border.color: bad
                ? Theme.m3_error
                : (passIn.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outline, 0.25))

            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 10
                spacing: 12

                MaterialSymbol {
                    icon: passBox.bad ? "error" : "key"
                    size: 20
                    color: passBox.bad
                        ? Theme.m3_error
                        : (passIn.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: passBox.bad ? "كلمة المرور (8 أحرف على الأقل)" : "كلمة المرور"
                        color: passBox.bad
                            ? Theme.m3_error
                            : (passIn.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    TextInput {
                        id: passIn
                        Layout.fillWidth: true
                        enabled: !menu.active
                        text: menu.meta?.hotspotPassword ?? ""
                        echoMode: showPassBtn.shown ? TextInput.Normal : TextInput.Password
                        color: Theme.m3_onSurface
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        selectByMouse: true
                        onEditingFinished: menu.commit()
                    }
                }

                // زر إظهار/إخفاء كلمة المرور بأسلوب M3 Expressive
                Rectangle {
                    id: showPassBtn
                    property bool shown: false
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: showPassMouse.pressed ? 12 : 18
                    color: showPassMouse.containsMouse
                        ? Qt.alpha(Theme.m3_onSurface, 0.1)
                        : "transparent"
                    scale: showPassMouse.pressed ? 0.88 : 1.0

                    Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                    Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: showPassBtn.shown ? "visibility" : "visibility_off"
                        size: 18
                        color: Theme.m3_onSurfaceVariant
                    }

                    MouseArea {
                        id: showPassMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: showPassBtn.shown = !showPassBtn.shown
                    }
                }
            }
        }

        // ── 4. اختيار نطاق التردد (2.4GHz / 5GHz) ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            opacity: menu.active ? 0.55 : 1.0

            Text {
                text: "نطاق البث اللاسلكي"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Repeater {
                    model: [
                        { l: "2.4 GHz", sub: "مدى أوسع", v: "bg", icon: "wifi" },
                        { l: "5 GHz", sub: "سرعة أعلى", v: "a", icon: "speed" }
                    ]

                    delegate: Rectangle {
                        id: bandChip
                        required property var modelData
                        readonly property bool sel: (menu.meta?.hotspotBand ?? "bg") === modelData.v

                        Layout.fillWidth: true
                        height: 52
                        radius: sel ? 26 : (bandMouse.pressed ? 14 : 16)
                        color: sel
                            ? Theme.m3_primary
                            : (bandMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)
                        scale: bandMouse.pressed ? 0.95 : (bandMouse.containsMouse && !menu.active ? 1.02 : 1.0)

                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                        Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                        Behavior on color { ColorAnimation { duration: 160 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 8

                            MaterialSymbol {
                                icon: bandChip.modelData.icon
                                size: 18
                                filled: bandChip.sel
                                color: bandChip.sel ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }

                            ColumnLayout {
                                spacing: 0
                                Text {
                                    text: bandChip.modelData.l
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: bandChip.sel ? Theme.m3_onPrimary : Theme.m3_onSurface
                                }
                                Text {
                                    text: bandChip.modelData.sub
                                    font.pixelSize: 10
                                    color: bandChip.sel
                                        ? Qt.alpha(Theme.m3_onPrimary, 0.8)
                                        : Theme.m3_onSurfaceVariant
                                }
                            }
                        }

                        MouseArea {
                            id: bandMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !menu.active
                            cursorShape: menu.active ? Qt.ForbiddenCursor : Qt.PointingHandCursor
                            onClicked: menu.qsRoot.controls.setHotspotConfig?.(
                                ssidIn.text, passIn.text, bandChip.modelData.v)
                        }
                    }
                }
            }
        }

        // ── 5. تنبيه الأخطاء ──
        Rectangle {
            Layout.fillWidth: true
            visible: (menu.meta?.hotspotError ?? "") !== ""
            implicitHeight: errRow.implicitHeight + 20
            radius: 16
            color: Theme.m3_errorContainer

            RowLayout {
                id: errRow
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                MaterialSymbol {
                    icon: "warning"
                    size: 18
                    color: Theme.m3_onErrorContainer
                }

                Text {
                    Layout.fillWidth: true
                    text: menu.meta?.hotspotError ?? ""
                    color: Theme.m3_onErrorContainer
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    wrapMode: Text.WordWrap
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}