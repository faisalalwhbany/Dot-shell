// components/Settings/TextSettingsSection.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.components.Settings
import qs.modules

ColumnLayout {
    id: textRoot
    spacing: 12

    readonly property var fontOptions: [
        { label: "Inter",     value: "inter",    preview: "Aa", hint: "Sans-serif" },
        { label: "Roboto",    value: "roboto",   preview: "Aa", hint: "Material"   },
        { label: "Fira Code", value: "firacode", preview: "Aa", hint: "Monospace"  }
    ]

    readonly property var weightOptions: [
        { value: 100, labelKey: "weight_thin"       },
        { value: 200, labelKey: "weight_extralight" },
        { value: 300, labelKey: "weight_light"      },
        { value: 400, labelKey: "weight_regular"    },
        { value: 500, labelKey: "weight_medium"     },
        { value: 600, labelKey: "weight_semibold"   },
        { value: 700, labelKey: "weight_bold"       },
        { value: 800, labelKey: "weight_extrabold"  },
        { value: 900, labelKey: "weight_black"      }
    ]

    // ════════════════════════════════════════
    // ── 1. معاينة مباشرة للنصوص ──
    // ════════════════════════════════════════
    ContentCard {
        Layout.fillWidth: true
        cardTitle: Translations.t("text_preview")
        cardIcon: "format_size"
        cardBadge: SettingsManager.fontSize + "px"
        accentColor: Theme.m3_primary
        contentSpacing: 8

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            implicitHeight: previewCol.implicitHeight + 28
            radius: 20
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.35) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5) }
            }
            border.color: Qt.alpha(Theme.m3_primary, 0.28)
            border.width: 1

            ColumnLayout {
                id: previewCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 8

                StyledText { role: "display";  size: "sm"; text: "Display" }
                StyledText { role: "headline"; size: "md"; text: "Headline — عنوان رئيسي" }
                StyledText { role: "title";    size: "md"; text: "Title — عنوان فرعي" }
                StyledText { role: "body";     size: "md"; text: "Body — نص عادي للمحتوى والأوصاف" }
                StyledText { role: "label";    size: "md"; text: "Label — تسمية عنصر" }
                StyledText {
                    role: "caption"; size: "md"
                    color: Theme.m3_onSurfaceVariant
                    text: "Caption — ملاحظة صغيرة"
                }
            }
        }
    }

    // ════════════════════════════════════════
    // ── 2. حجم الخط الأساسي والمرجعي ──
    // ════════════════════════════════════════
    ContentCard {
        Layout.fillWidth: true
        cardTitle: Translations.t("text_size_settings")
        cardIcon: "text_fields"
        accentColor: Theme.m3_secondary
        contentSpacing: 8

        // شبكة ثنائية لحجم الخط الأساسي والمرجعي
        GridLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            // حجم الخط الأساسي
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 82; radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        MaterialSymbol { icon: "format_size"; size: 16; color: Theme.m3_secondary }
                        StyledText {
                            text: Translations.t("base_font_size")
                            role: "label"; size: "md"; Layout.fillWidth: true
                        }
                        Rectangle {
                            height: 20; implicitWidth: _fsVal.implicitWidth + 10; radius: 10
                            color: Theme.m3_secondaryContainer
                            Text {
                                id: _fsVal; anchors.centerIn: parent
                                text: SettingsManager.fontSize + "px"
                                font.pixelSize: 10; font.weight: Font.Black
                                color: Theme.m3_onSecondaryContainer
                            }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true; Layout.preferredHeight: 32
                        size: "s"; stepMode: true; from: 10; to: 18
                        steps:      [10, 11, 12, 13, 14, 15, 16, 17, 18]
                        stepLabels: ["10","11","12","13","14","15","16","17","18"]
                        value: SettingsManager.fontSize
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved:    function(v) { SettingsManager.fontSize = v }
                        onUserReleased: function(v) { SettingsManager.fontSize = v }
                    }
                }
            }

            // الحجم المرجعي
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 82; radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        MaterialSymbol { icon: "straighten"; size: 16; color: Theme.m3_secondary }
                        StyledText {
                            text: Translations.t("base_font_reference")
                            role: "label"; size: "md"; Layout.fillWidth: true
                        }
                        Rectangle {
                            height: 20; implicitWidth: _frVal.implicitWidth + 10; radius: 10
                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                            Text {
                                id: _frVal; anchors.centerIn: parent
                                text: SettingsManager.fontSizeReference + "px"
                                font.pixelSize: 10; font.weight: Font.Black
                                color: Theme.m3_secondary
                            }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true; Layout.preferredHeight: 32
                        size: "s"; stepMode: true; from: 10; to: 18
                        steps:      [10, 11, 12, 13, 14, 15, 16, 17, 18]
                        stepLabels: ["10","11","12","13","14","15","16","17","18"]
                        value: SettingsManager.fontSizeReference
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved:    function(v) { SettingsManager.fontSizeReference = v }
                        onUserReleased: function(v) { SettingsManager.fontSizeReference = v }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            implicitHeight: _hintRow.implicitHeight + 14
            radius: 14
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.35)

            RowLayout {
                id: _hintRow
                anchors.fill: parent; anchors.margins: 8; spacing: 8
                MaterialSymbol { icon: "info"; size: 15; color: Theme.m3_secondary }
                StyledText {
                    text: Translations.t("font_reference_hint")
                    role: "caption"; size: "lg"
                    color: Theme.m3_onSurfaceVariant
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                }
            }
        }
    }

    // ════════════════════════════════════════
    // ── 3. نوع الخط ووزنه (Font Family & Weight) ──
    // ════════════════════════════════════════
    ContentCard {
        Layout.fillWidth: true
        cardTitle: Translations.t("text_appearance")
        cardIcon: "font_download"
        cardBadge: SettingsManager.fontFamily
        accentColor: Theme.m3_primary
        contentSpacing: 8

        // اختيار نوع الخط (3 بطاقات متجاورة)
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            spacing: 8

            Repeater {
                model: textRoot.fontOptions
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool sel: SettingsManager.fontFamily === modelData.value

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: 88
                    radius: fontMouse.containsPress ? 14 : (sel ? 24 : 18)
                    scale: fontMouse.containsPress ? 0.95 : 1.0

                    color: sel
                        ? Theme.m3_primaryContainer
                        : (fontMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                    border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                    border.width: sel ? 1.5 : 1

                    Behavior on color        { ColorAnimation  { duration: 160 } }
                    Behavior on border.color { ColorAnimation  { duration: 160 } }
                    Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        StyledText {
                            Layout.alignment:   Qt.AlignHCenter
                            text:               modelData.preview
                            fontFamilyOverride: modelData.value
                            role:               "headline"; size: "sm"
                            customWeight:       Font.Black
                            color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text:         modelData.label
                            role:         "label"; size: "md"
                            customWeight: Font.Bold
                            color: sel ? Theme.m3_primary : Theme.m3_onSurface
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text:         modelData.hint
                            role:         "caption"; size: "md"
                            color: sel ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.8) : Theme.m3_onSurfaceVariant
                        }
                    }

                    Rectangle {
                        visible: sel
                        anchors { top: parent.top; right: parent.right; margins: 8 }
                        width: 20; height: 20; radius: 10
                        color: Theme.m3_primary
                        MaterialSymbol { anchors.centerIn: parent; icon: "check"; size: 12; iconWeight: 700; color: Theme.m3_onPrimary }
                    }

                    MouseArea {
                        id: fontMouse; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: SettingsManager.fontFamily = modelData.value
                    }
                }
            }
        }

        // وزن الخط (ExpandableCard)
        ExpandableCard {
            id: fontWeightCard
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            headerIcon:     "format_bold"
            headerTitle:    Translations.t("text_font_weight")
            headerSubtitle: {
                const labels = {
                    100: Translations.t("weight_thin"),
                    200: Translations.t("weight_extralight"),
                    300: Translations.t("weight_light"),
                    400: Translations.t("weight_regular"),
                    500: Translations.t("weight_medium"),
                    600: Translations.t("weight_semibold"),
                    700: Translations.t("weight_bold"),
                    800: Translations.t("weight_extrabold"),
                    900: Translations.t("weight_black")
                }
                return labels[SettingsManager.fontWeight] ?? "Regular"
            }
            accentColor: Theme.m3_primary

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 10; Layout.rightMargin: 10
                Layout.bottomMargin: 6
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 44; radius: 14
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_primary, 0.25); border.width: 1

                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 10
                        MaterialSymbol { icon: "format_bold"; size: 17; color: Theme.m3_primary }
                        StyledText {
                            text: Translations.t("text_weight_preview")
                            role: "body"; size: "md"
                            customWeight: SettingsManager.fontWeight
                            Layout.fillWidth: true
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 6

                    Repeater {
                        model: textRoot.weightOptions
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: SettingsManager.fontWeight === modelData.value

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 54
                            radius: wMouse.containsPress ? 10 : 15
                            scale: wMouse.containsPress ? 0.95 : 1.0
                            color: sel
                                ? Theme.m3_primaryContainer
                                : (wMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                            border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: sel ? 1.5 : 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                            ColumnLayout {
                                anchors.centerIn: parent; spacing: 1
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "Ag"; font.pixelSize: 15
                                    font.weight: modelData.value
                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                                }
                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Translations.t(modelData.labelKey)
                                    role: "caption"; size: "sm"
                                    customWeight: sel ? Font.Black : Font.Medium
                                    color: sel ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: wMouse; anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsManager.fontWeight = modelData.value
                            }
                        }
                    }
                }
            }
        }
    }

    // ════════════════════════════════════════
    // ── 4. خيارات إضافية وتباعد الحروف ──
    // ════════════════════════════════════════
    ContentCard {
        Layout.fillWidth: true
        cardTitle: Translations.t("text_extra_options")
        cardIcon: "tune"
        accentColor: Theme.m3_tertiary
        collapsible: true
        contentSpacing: 8

        SwitchOption {
            Layout.fillWidth: true
            icon:        "󰉦"
            title:       Translations.t("text_animate_color")
            checked:     SettingsManager.textAnimateColor
            onToggled:   function(v) { SettingsManager.textAnimateColor = v }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            height: 72; radius: 20
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14; anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    width: 38; height: 38; radius: 13
                    color: Qt.alpha(Theme.m3_tertiary, 0.15)
                    MaterialSymbol { anchors.centerIn: parent; icon: "format_letter_spacing"; size: 19; color: Theme.m3_tertiary }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        StyledText {
                            text: Translations.t("text_letter_spacing")
                            role: "label"; size: "lg"; Layout.fillWidth: true
                        }
                        Rectangle {
                            height: 22; implicitWidth: _lsVal.implicitWidth + 12; radius: 11
                            color: Theme.m3_tertiaryContainer
                            Text {
                                id: _lsVal; anchors.centerIn: parent
                                text: SettingsManager.textLetterSpacing.toFixed(1) + "px"
                                font.pixelSize: 11; font.weight: Font.Black
                                color: Theme.m3_onTertiaryContainer
                            }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                        from: 0; to: 20; stepSize: 1
                        value: SettingsManager.textLetterSpacing * 10
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved:    function(v) { SettingsManager.textLetterSpacing = v / 10 }
                        onUserReleased: function(v) { SettingsManager.textLetterSpacing = v / 10 }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            height: 44
            radius: _resetBtn.containsPress ? 12 : 22
            scale: _resetBtn.containsPress ? 0.96 : 1.0
            color: _resetBtn.containsMouse
                ? Theme.m3_errorContainer
                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
            border.color: Qt.alpha(Theme.m3_error, _resetBtn.containsMouse ? 0.45 : 0.25)
            border.width: 1

            Behavior on color  { ColorAnimation  { duration: 160 } }
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            RowLayout {
                anchors.centerIn: parent; spacing: 8
                MaterialSymbol {
                    icon: "restart_alt"; size: 17; iconWeight: 600
                    color: _resetBtn.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_error
                }
                StyledText {
                    text: Translations.t("text_reset_defaults")
                    role: "label"; size: "lg"; customWeight: Font.Black
                    color: _resetBtn.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurface
                }
            }

            MouseArea {
                id: _resetBtn; anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    SettingsManager.fontSize          = 13
                    SettingsManager.fontSizeReference = 13
                    SettingsManager.fontFamily        = "inter"
                    SettingsManager.fontWeight        = 400
                    SettingsManager.textAnimateColor  = true
                    SettingsManager.textLetterSpacing = 0.0
                    fontWeightCard.expanded           = false
                }
            }
        }
    }
}