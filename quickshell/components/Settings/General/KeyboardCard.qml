// components/Settings/KeyboardCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("kb_title")
    cardIcon: "keyboard"
    cardBadge: KeyboardService.currentLayout.toUpperCase()
    accentColor: Theme.m3_secondary
    contentSpacing: 10

    // ── 1. مؤشر التخطيط النشط وزر التبديل الفوري ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 62; radius: 20
        color: Qt.alpha(Theme.m3_secondaryContainer, 0.52)
        border.color: Qt.alpha(Theme.m3_secondary, 0.35); border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 12
            spacing: 12

            Rectangle {
                width: 38; height: 38; radius: 13
                color: Theme.m3_secondary
                MaterialSymbol { anchors.centerIn: parent; icon: "keyboard"; size: 19; filled: true; color: Theme.m3_onSecondary }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Text {
                    text: Translations.t("kb_active_layout")
                    font.pixelSize: 11; font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }
                Text {
                    text: KeyboardService.currentLayout.toUpperCase()
                    font.pixelSize: 15; font.weight: Font.Black
                    color: Theme.m3_onSecondaryContainer
                }
            }

            Rectangle {
                height: 36; implicitWidth: swRow.implicitWidth + 20
                radius: _swM.containsPress ? 11 : 18
                scale: _swM.containsPress ? 0.94 : 1.0
                color: _swM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                border.color: Qt.alpha(Theme.m3_secondary, 0.45); border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: swRow; anchors.centerIn: parent; spacing: 6
                    MaterialSymbol {
                        icon: "swap_horiz"; size: 17
                        color: _swM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                    }
                    Text {
                        text: Translations.t("kb_switch")
                        font.pixelSize: 12; font.weight: Font.Black
                        color: _swM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                    }
                }

                MouseArea {
                    id: _swM; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: KeyboardService.switchLayout()
                }
            }
        }
    }

    // ── 2. التخطيط الأول والثاني ──
    VerticalOptions {
        title: Translations.t("kb_layout1"); icon: "󰌌"
        options: [Translations.t("kb_lang_ar"), Translations.t("kb_lang_en")]
        values:  ["ara", "us"]
        current: KeyboardService.layout1
        onPicked: function(v) { KeyboardService.setLayout1(v) }
    }

    VerticalOptions {
        title: Translations.t("kb_layout2"); icon: "󰌌"
        options: [Translations.t("kb_lang_en"), Translations.t("kb_lang_ar")]
        values:  ["us", "ara"]
        current: KeyboardService.layout2
        onPicked: function(v) { KeyboardService.setLayout2(v) }
    }

    // ── 3. سلوك Caps Lock واختصار التبديل ──
    VerticalOptions {
        title: Translations.t("kb_caps_behavior"); icon: "󰌐"
        options: [
            Translations.t("kb_caps_lock"),
            Translations.t("kb_caps_ctrl"),
            Translations.t("kb_caps_esc"),
            Translations.t("kb_caps_switch"),
            Translations.t("kb_caps_none")
        ]
        values: ["caps", "ctrl:nocaps", "caps:escape", "grp:caps_toggle", "caps:none"]
        current: KeyboardService.capsLockBehavior
        onPicked: function(v) { KeyboardService.setCapsLock(v) }
    }

    VerticalOptions {
        title: Translations.t("kb_switch_shortcut"); icon: "󰌓"
        options: ["Alt + Shift", "Super + Space", "Ctrl + Shift", "Caps Lock"]
        values: ["grp:alt_shift_toggle", "grp:win_space_toggle", "grp:ctrl_shift_toggle", "grp:caps_toggle"]
        current: KeyboardService.layoutSwitchKey
        onPicked: function(v) { KeyboardService.setLayoutSwitchKey(v) }
    }

    // ── 4. معدل التكرار والتأخير ──
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        headerIcon: "speed"
        headerTitle: Translations.t("kb_repeat_title")
        headerSubtitle: KeyboardService.repeatRate + " " + Translations.t("kb_repeat_unit") + " · " +
                        Translations.t("kb_repeat_delay_label") + " " + KeyboardService.repeatDelay + "ms"
        accentColor: Theme.m3_secondary

        GridLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10; Layout.rightMargin: 10
            Layout.bottomMargin: 6
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            // تأخير التكرار
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 76; radius: 18
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        MaterialSymbol { icon: "timer"; size: 15; color: Theme.m3_secondary }
                        Text { text: Translations.t("kb_repeat_delay"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                        Rectangle {
                            height: 20; implicitWidth: _kdVal.implicitWidth + 10; radius: 10
                            color: Theme.m3_secondaryContainer
                            Text { id: _kdVal; anchors.centerIn: parent; text: KeyboardService.repeatDelay + "ms"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                        from: 0; to: 100; stepSize: 1
                        value: (KeyboardService.repeatDelay - 100) / 900 * 100
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved:    function(v) { KeyboardService.repeatDelay = Math.round(100 + (v / 100) * 900) }
                        onUserReleased: function(v) { KeyboardService.applyRepeat(KeyboardService.repeatRate, Math.round(100 + (v / 100) * 900)) }
                    }
                }
            }

            // سرعة التكرار
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 76; radius: 18
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        MaterialSymbol { icon: "speed"; size: 15; color: Theme.m3_secondary }
                        Text { text: Translations.t("kb_repeat_rate"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                        Rectangle {
                            height: 20; implicitWidth: _krVal.implicitWidth + 10; radius: 10
                            color: Theme.m3_secondaryContainer
                            Text { id: _krVal; anchors.centerIn: parent; text: KeyboardService.repeatRate + " " + Translations.t("kb_repeat_unit"); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                        from: 0; to: 100; stepSize: 1
                        value: (KeyboardService.repeatRate - 10) / 90 * 100
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved:    function(v) { KeyboardService.repeatRate = Math.round(10 + (v / 100) * 90) }
                        onUserReleased: function(v) { KeyboardService.applyRepeat(Math.round(10 + (v / 100) * 90), KeyboardService.repeatDelay) }
                    }
                }
            }
        }
    }

    // ── 5. اختبار الكتابة المباشر ──
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        headerIcon: "edit_note"
        headerTitle: Translations.t("kb_test_title")
        headerSubtitle: Translations.t("kb_test_subtitle")
        accentColor: Theme.m3_primary

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10; Layout.rightMargin: 10
            Layout.bottomMargin: 6
            spacing: 8

            Rectangle {
                Layout.fillWidth: true; height: 76; radius: 16
                color: _testInput.activeFocus ? Theme.m3_surfaceContainerHigh : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                border.color: _testInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                border.width: _testInput.activeFocus ? 1.5 : 1

                TextInput {
                    id: _testInput
                    anchors.fill: parent; anchors.margins: 12
                    font.pixelSize: 13; font.weight: Font.Medium; color: Theme.m3_onSurface
                    wrapMode: TextInput.Wrap; cursorVisible: true
                }
                Text {
                    anchors.fill: _testInput
                    text: Translations.t("kb_test_placeholder")
                    font.pixelSize: 13; wrapMode: Text.Wrap
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.5)
                    visible: _testInput.text.length === 0
                }
                MouseArea { anchors.fill: parent; onClicked: _testInput.forceActiveFocus() }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 6

                Repeater {
                    model: [
                        { icon: "abc",            labelKey: "kb_test_chars", value: function() { return _testInput.text.length } },
                        { icon: "short_text",     labelKey: "kb_test_words", value: function() { return _testInput.text.trim() === "" ? 0 : _testInput.text.trim().split(/\s+/).length } },
                        { icon: "format_align_left", labelKey: "kb_test_lines", value: function() { return _testInput.text.split("\n").length } }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 30; radius: 12
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.45)
                        RowLayout {
                            anchors.centerIn: parent; spacing: 4
                            MaterialSymbol { icon: modelData.icon; size: 14; color: Theme.m3_primary }
                            Text {
                                text: modelData.value() + " " + Translations.t(modelData.labelKey)
                                font.pixelSize: 10; font.weight: Font.Bold
                                color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }
                }

                Rectangle {
                    height: 30; implicitWidth: _clrRow.implicitWidth + 16; radius: 15
                    color: _clrM.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14)
                    RowLayout {
                        id: _clrRow; anchors.centerIn: parent; spacing: 4
                        MaterialSymbol { icon: "delete"; size: 14; color: _clrM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                        Text {
                            text: Translations.t("kb_test_clear")
                            font.pixelSize: 10; font.weight: Font.Black
                            color: _clrM.containsMouse ? Theme.m3_onError : Theme.m3_error
                        }
                    }
                    MouseArea {
                        id: _clrM; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: _testInput.text = ""
                    }
                }
            }
        }
    }

    // ── 6. خيارات متقدمة ──
    SwitchOption {
        title: Translations.t("kb_numpad_always")
        description: Translations.t("kb_numpad_always_desc")
        icon: "󰎠"
        checked: KeyboardService.numpadAlwaysNum
        onToggled: function(v) { KeyboardService.setNumpadAlwaysNum(v) }
    }

    SwitchOption {
        title: Translations.t("kb_disable_internal")
        description: Translations.t("kb_disable_internal_desc")
        icon: "󰌋"
        checked: KeyboardService.disableInternalKb
        onToggled: function(v) { KeyboardService.setDisableInternalKb(v) }
    }
}