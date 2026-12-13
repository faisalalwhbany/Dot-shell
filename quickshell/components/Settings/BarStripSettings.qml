// components/Settings/BarStripSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Bar.modules

Item {
    id: root
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property int leftActiveCount:
        (SettingsManager.showLauncher ? 1 : 0) +
        (SettingsManager.showWorkspaces ? 1 : 0) +
        (SettingsManager.showTaskbar ? 1 : 0) +
        (SettingsManager.showTray ? 1 : 0) +
        (SettingsManager.showMedia ? 1 : 0)

    readonly property int centerActiveCount:
        (SettingsManager.showClock ? 1 : 0) +
        (SettingsManager.showDate ? 1 : 0)

    readonly property int rightActiveCount:
        (SettingsManager.showNetwork ? 1 : 0) +
        (SettingsManager.showBluetooth ? 1 : 0) +
        (SettingsManager.showVolume ? 1 : 0) +
        (SettingsManager.showBrightness ? 1 : 0) +
        (SettingsManager.showBattery ? 1 : 0) +
        (SettingsManager.showKeyboard ? 1 : 0) +
        (SettingsManager.showUpdates ? 1 : 0) +
        (SettingsManager.showNotifications ? 1 : 0) +
        (SettingsManager.showClipboard ? 1 : 0) +
        (SettingsManager.showControlCenter ? 1 : 0)

    Flickable {
        id:                 scrollArea
        anchors.fill:       parent
        contentWidth:       width
        contentHeight:      mainCol.implicitHeight
        clip:               true
        boundsBehavior:     Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar; policy: ScrollBar.AsNeeded; width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id:      mainCol
            width:   scrollArea.width
            spacing: 12

            Item { height: 2 }

            // =================================================================
            // 1) الشكل والحجم والموضع (Shape, Dimensions & Position)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bar_section_shape")
                cardIcon: "straighten"
                cardBadge: SettingsManager.barHeight + "px"
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ─── معاينة حية للشريط وموضعه ───
                Rectangle {
                    id: barPreviewStage
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 118
                    radius: 22
                    clip: true

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.42) }
                        GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.28) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.42) }
                    }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    // هالات ضوئية لإظهار الشفافية
                    Rectangle { width: 140; height: 140; radius: 70; x: 24; y: -30; color: Qt.alpha(Theme.m3_primary, 0.26) }
                    Rectangle { width: 120; height: 120; radius: 60; anchors.right: parent.right; anchors.rightMargin: 30; y: 30; color: Qt.alpha(Theme.m3_tertiary, 0.26) }

                    // مجسم الشريط المحاكي للإعدادات الفعلية (موضع y صريح لمنع التمدد)
                    Rectangle {
                        id: barPreviewMock
                        readonly property int m: Math.max(6, Math.round(SettingsManager.barMargin * 0.5))

                        x: m
                        width: barPreviewStage.width - (m * 2)
                        height: Math.round(SettingsManager.barHeight * 0.68)
                        y: SettingsManager.barPosition === "bottom"
                           ? (barPreviewStage.height - height - m)
                           : m

                        radius: Math.min(SettingsManager.barRadius * 0.75, height / 2)

                        Behavior on y      { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.4 } }
                        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        color: {
                            if (SettingsManager.barTransparent) return "transparent"
                            const c = Theme.m3_surfaceContainerLow
                            return Qt.rgba(c.r, c.g, c.b, SettingsManager.barOpacity)
                        }
                        border.color: SettingsManager.barBorder ? Qt.alpha(Theme.m3_primary, 0.45) : "transparent"
                        border.width: SettingsManager.barBorder ? 1.5 : 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.max(8, Math.round(SettingsManager.barPadding * 0.45))
                            anchors.rightMargin: Math.max(8, Math.round(SettingsManager.barPadding * 0.45))
                            spacing: 6

                            // يسار الشريط
                            RowLayout {
                                spacing: 4
                                Rectangle { visible: SettingsManager.showLauncher; width: 18; height: 18; radius: 9; color: Theme.m3_primary }
                                Rectangle { visible: SettingsManager.showWorkspaces; width: 42; height: 18; radius: 9; color: Qt.alpha(Theme.m3_secondaryContainer, 0.85) }
                                Rectangle { visible: SettingsManager.showMedia; width: 54; height: 18; radius: 9; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.85) }
                            }

                            Item { Layout.fillWidth: true }

                            // وسط الشريط
                            Rectangle {
                                visible: SettingsManager.showClock || SettingsManager.showDate
                                width: 68; height: 20; radius: 10
                                color: Qt.alpha(Theme.m3_primaryContainer, 0.9)
                                Text {
                                    anchors.centerIn: parent
                                    text: SettingsManager.clock24h ? "14:30" : "02:30 PM"
                                    font.pixelSize: 9; font.weight: Font.Black
                                    color: Theme.m3_onPrimaryContainer
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // يمين الشريط
                            RowLayout {
                                spacing: 4
                                Rectangle { visible: SettingsManager.showNetwork || SettingsManager.showBluetooth; width: 34; height: 18; radius: 9; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85) }
                                Rectangle { visible: SettingsManager.showBattery; width: 28; height: 18; radius: 9; color: Qt.alpha(Theme.m3_secondary, 0.25) }
                                Rectangle { visible: SettingsManager.showControlCenter; width: 18; height: 18; radius: 9; color: Theme.m3_secondary }
                            }
                        }
                    }
                }

                // ─── شبكة ثنائية للأبعاد: الارتفاع، الهامش، الاستدارة، الحشوة ───
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // الارتفاع
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "height"; size: 16; color: Theme.m3_primary }
                                Text { text: Translations.t("bar_height"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _bhVal.implicitWidth + 10; radius: 10
                                    color: Theme.m3_primaryContainer
                                    Text { id: _bhVal; anchors.centerIn: parent; text: SettingsManager.barHeight + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.barHeight - 40) / 40 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.barHeight = Math.round(40 + (v / 100) * 40) }
                                onUserReleased: function(v) { SettingsManager.barHeight = Math.round(40 + (v / 100) * 40) }
                            }
                        }
                    }

                    // الهامش الخارجي
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "margin"; size: 16; color: Theme.m3_primary }
                                Text { text: Translations.t("bar_margin"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _bmVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    Text { id: _bmVal; anchors.centerIn: parent; text: SettingsManager.barMargin + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.barMargin / 20 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.barMargin = Math.round((v / 100) * 20) }
                                onUserReleased: function(v) { SettingsManager.barMargin = Math.round((v / 100) * 20) }
                            }
                        }
                    }

                    // استدارة الحواف
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "rounded_corner"; size: 16; color: Theme.m3_primary }
                                Text { text: Translations.t("bar_radius"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _brVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    Text { id: _brVal; anchors.centerIn: parent; text: SettingsManager.barRadius + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.barRadius / 32 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.barRadius = Math.round((v / 100) * 32) }
                                onUserReleased: function(v) { SettingsManager.barRadius = Math.round((v / 100) * 32) }
                            }
                        }
                    }

                    // الحشوة الداخلية
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "padding"; size: 16; color: Theme.m3_primary }
                                Text { text: Translations.t("bar_padding"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _bpVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    Text { id: _bpVal; anchors.centerIn: parent; text: SettingsManager.barPadding + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.barPadding - 8) / 32 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.barPadding = Math.round(8 + (v / 100) * 32) }
                                onUserReleased: function(v) { SettingsManager.barPadding = Math.round(8 + (v / 100) * 32) }
                            }
                        }
                    }
                }

                // موضع الشريط (أعلى / أسفل)
                OptionsOption {
                    title: Translations.t("bar_position"); icon: "󰇨"
                    options: [Translations.t("bar_pos_top"), Translations.t("bar_pos_bottom")]
                    values:  ["top", "bottom"]
                    current: SettingsManager.barPosition
                    onPicked: function(v) { SettingsManager.barPosition = v }
                }
            }

            // =================================================================
            // 2) السلوك والإخفاء التلقائي (Behavior & Auto-Hide)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bar_section_behavior")
                cardIcon: "touch_app"
                cardBadge: SettingsManager.barAutoHide ? "Auto-Hide" : ""
                accentColor: Theme.m3_secondary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title: Translations.t("bar_auto_hide")
                    description: Translations.t("bar_auto_hide_desc")
                    icon: "󰘓"
                    checked: SettingsManager.barAutoHide
                    onToggled: function(v) {
                        SettingsManager.barAutoHide = v
                        if (!v) SettingsManager.barExclusionMode = "normal"
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70; radius: 20
                    opacity: SettingsManager.barAutoHide ? 1.0 : 0.4
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_secondary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "timer"; size: 19; filled: true; color: Theme.m3_secondary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: Translations.t("bar_auto_hide_delay"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _bhdVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_secondaryContainer
                                    Text { id: _bhdVal; anchors.centerIn: parent; text: SettingsManager.barAutoHideDelay + "ms"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.barAutoHideDelay - 100) / 1400 * 100
                                enabled: SettingsManager.barAutoHide
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.barAutoHideDelay = Math.round(100 + (v / 100) * 1400) }
                                onUserReleased: function(v) { SettingsManager.barAutoHideDelay = Math.round(100 + (v / 100) * 1400) }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                    opacity: SettingsManager.barAutoHide ? 1.0 : 0.4
                    Behavior on opacity { NumberAnimation { duration: 200 } }

                    OptionsOption {
                        title: Translations.t("bar_display_mode")
                        icon: "󰖲"
                        enabled: SettingsManager.barAutoHide
                        options: [Translations.t("bar_mode_overlay"), Translations.t("bar_mode_exclusive")]
                        values:  ["overlay", "normal"]
                        current: SettingsManager.barAutoHide ? SettingsManager.barExclusionMode : "normal"
                        onPicked: function(v) {
                            if (SettingsManager.barAutoHide)
                                SettingsManager.barExclusionMode = v
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: modeHintRow.implicitHeight + 14
                        radius: 14
                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.35)
                        RowLayout {
                            id: modeHintRow
                            anchors.fill: parent; anchors.margins: 8; spacing: 8
                            MaterialSymbol { icon: "info"; size: 15; color: Theme.m3_secondary }
                            Text {
                                text: SettingsManager.barAutoHide
                                    ? Translations.t("bar_display_mode_desc")
                                    : Translations.t("bar_display_mode_locked_desc")
                                font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                                wrapMode: Text.WordWrap; Layout.fillWidth: true
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) الخلفية والشفافية (Background & Effects)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bar_section_background")
                cardIcon: "blur_on"
                cardBadge: SettingsManager.barTransparent ? "Transparent" : (Math.round(SettingsManager.barOpacity * 100) + "%")
                accentColor: Theme.m3_primary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title: Translations.t("bar_transparent"); description: Translations.t("bar_transparent_desc")
                    icon: "󰸌"; checked: SettingsManager.barTransparent
                    onToggled: function(v) { SettingsManager.barTransparent = v }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70; radius: 20
                    opacity: SettingsManager.barTransparent ? 0.4 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "opacity"; size: 19; filled: true; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: Translations.t("bar_bg_opacity"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _bopVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text { id: _bopVal; anchors.centerIn: parent; text: Math.round(SettingsManager.barOpacity * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.barOpacity * 100
                                enabled: !SettingsManager.barTransparent
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.barOpacity = v / 100 }
                                onUserReleased: function(v) { SettingsManager.barOpacity = v / 100 }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: Translations.t("bar_blur"); description: Translations.t("bar_blur_desc")
                    icon: "󰏘"; checked: SettingsManager.barBlur
                    enabled: !SettingsManager.barTransparent
                    onToggled: function(v) { SettingsManager.barBlur = v }
                }
                SwitchOption {
                    title: Translations.t("bar_border"); description: Translations.t("bar_border_desc")
                    icon: "󰮚"; checked: SettingsManager.barBorder
                    onToggled: function(v) { SettingsManager.barBorder = v }
                }
                SwitchOption {
                    title: Translations.t("bar_shadow"); description: Translations.t("bar_shadow_desc")
                    icon: "󰖚"; checked: SettingsManager.barShadow
                    onToggled: function(v) { SettingsManager.barShadow = v }
                }
            }

            // =================================================================
            // 4) مظهر الحبوب (BarPill Studio)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bar_section_pill")
                cardIcon: "pill"
                cardBadge: SettingsManager.pillHeight + "px"
                accentColor: Theme.m3_tertiary
                collapsible: true
                contentSpacing: 10

                // ── معاينة حية للحبوب ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 104
                    radius: 22
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.25)
                    border.width: 1
                    clip: false

                    RowLayout {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 10
                        spacing: 5
                        MaterialSymbol { icon: "visibility"; size: 13; color: Theme.m3_tertiary }
                        Text {
                            text: Translations.t("pill_preview")
                            font.pixelSize: 10; font.weight: Font.Black
                            color: Theme.m3_tertiary
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 6
                        spacing: 10

                        Repeater {
                            model: [
                                { labelKey: "pill_preview_normal",   isActive: false, isCharging: false, isError: false },
                                { labelKey: "pill_preview_active",   isActive: true,  isCharging: false, isError: false },
                                { labelKey: "pill_preview_charging", isActive: false, isCharging: true,  isError: false },
                                { labelKey: "pill_preview_alert",    isActive: false, isCharging: false, isError: true  }
                            ]
                            delegate: Item {
                                required property var modelData
                                required property int index

                                width:  pill.implicitWidth  + 16
                                height: pill.implicitHeight + 16
                                z: index

                                BarPill {
                                    id: pill
                                    anchors.centerIn: parent

                                    pillHeight:    SettingsManager.pillHeight
                                    pillRadius:    SettingsManager.pillRadius
                                    isActive:      modelData.isActive
                                    isCharging:    modelData.isCharging
                                    isError:       modelData.isError
                                    showBadge:     modelData.isError
                                    badgeText:     modelData.isError ? "2" : ""
                                    bgOpacity:     SettingsManager.pillBgOpacity
                                    bgBlur:        SettingsManager.pillBgBlur
                                    bgBlurRadius:  SettingsManager.pillBgBlurRadius
                                    borderVisible: SettingsManager.pillBorder
                                    borderWidth:   SettingsManager.pillBorderWidth
                                    borderOpacity: SettingsManager.pillBorderOpacity
                                    shadowVisible: SettingsManager.pillShadow
                                    shadowOpacity: SettingsManager.pillShadowOpacity
                                    shadowBlur:    SettingsManager.pillShadowBlur
                                    shadowOffsetY: SettingsManager.pillShadowOffsetY
                                    hoverLighten:  SettingsManager.pillHoverLighten
                                    hoverOverlay:  SettingsManager.pillHoverOverlay
                                    pressOverlay:  SettingsManager.pillPressOverlay

                                    Text {
                                        anchors.centerIn: parent
                                        text: Translations.t(modelData.labelKey)
                                        font.pixelSize: 12; font.weight: Font.Bold
                                        color: parent.derivedFg
                                    }
                                }
                            }
                        }
                    }
                }

                // ── شبكة ثنائية لارتفاع واستدارة الحبوب ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "height"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_height"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _phVal.implicitWidth + 10; radius: 10
                                    color: Theme.m3_tertiaryContainer
                                    Text { id: _phVal; anchors.centerIn: parent; text: SettingsManager.pillHeight + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.pillHeight - 24) / 24 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillHeight = Math.round(24 + (v / 100) * 24) }
                                onUserReleased: function(v) { SettingsManager.pillHeight = Math.round(24 + (v / 100) * 24) }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "rounded_corner"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_radius"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _rLabel.implicitWidth + 10; radius: 10
                                    color: Theme.m3_tertiaryContainer
                                    Text {
                                        id: _rLabel; anchors.centerIn: parent
                                        text: SettingsManager.pillRadius >= SettingsManager.pillHeight / 2
                                            ? Translations.t("pill_radius_capsule")
                                            : SettingsManager.pillRadius === 0
                                                ? Translations.t("pill_radius_square")
                                                : SettingsManager.pillRadius + "px"
                                        font.pixelSize: 10; font.weight: Font.Black
                                        color: Theme.m3_onTertiaryContainer
                                    }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.pillRadius / (SettingsManager.pillHeight / 2) * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillRadius = Math.round((v / 100) * (SettingsManager.pillHeight / 2)) }
                                onUserReleased: function(v) { SettingsManager.pillRadius = Math.round((v / 100) * (SettingsManager.pillHeight / 2)) }
                            }
                        }
                    }
                }

                OptionsOption {
                    title:   Translations.t("pill_shape")
                    icon:    "󰝤"
                    options: [Translations.t("pill_shape_square"), Translations.t("pill_shape_soft"), Translations.t("pill_shape_round"), Translations.t("pill_shape_capsule")]
                    values:  ["0", "8", "14", "pill"]
                    current: {
                        const r = SettingsManager.pillRadius
                        const h = SettingsManager.pillHeight
                        if (r <= 0)                  return "0"
                        if (r <= 8)                  return "8"
                        if (r <= 14)                 return "14"
                        if (r >= Math.floor(h / 2))  return "pill"
                        return "14"
                    }
                    onPicked: function(val) {
                        if (val === "pill")
                            SettingsManager.pillRadius = Math.floor(SettingsManager.pillHeight / 2)
                        else
                            SettingsManager.pillRadius = parseInt(val)
                    }
                }

                // ── شفافية وضبابية الحبوب ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "opacity"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_bg_opacity"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _poVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text { id: _poVal; anchors.centerIn: parent; text: Math.round(SettingsManager.pillBgOpacity * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.pillBgOpacity * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillBgOpacity = v / 100 }
                                onUserReleased: function(v) { SettingsManager.pillBgOpacity = v / 100 }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        opacity: SettingsManager.pillBgBlur ? 1.0 : 0.42
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "blur_on"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_blur_strength"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _pbVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text { id: _pbVal; anchors.centerIn: parent; text: Math.round(SettingsManager.pillBgBlurRadius) + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.pillBgBlurRadius - 8) / 56 * 100
                                enabled: SettingsManager.pillBgBlur
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillBgBlurRadius = Math.round(8 + (v / 100) * 56) }
                                onUserReleased: function(v) { SettingsManager.pillBgBlurRadius = Math.round(8 + (v / 100) * 56) }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: Translations.t("pill_bg_blur")
                    description: Translations.t("pill_bg_blur_desc")
                    icon: "󰏘"
                    checked: SettingsManager.pillBgBlur
                    onToggled: function(v) { SettingsManager.pillBgBlur = v }
                }

                // ── الحدود والظل والتفاعل ──
                SwitchOption {
                    title: Translations.t("pill_border")
                    description: Translations.t("pill_border_desc")
                    icon: "󰮚"
                    checked: SettingsManager.pillBorder
                    onToggled: function(v) { SettingsManager.pillBorder = v }
                }

                GridLayout {
                    visible: SettingsManager.pillBorder
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "line_weight"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_border_width"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: SettingsManager.pillBorderWidth.toFixed(1) + "px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_tertiary }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.pillBorderWidth - 0.5) / 2.5 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillBorderWidth = parseFloat((0.5 + (v / 100) * 2.5).toFixed(1)) }
                                onUserReleased: function(v) { SettingsManager.pillBorderWidth = parseFloat((0.5 + (v / 100) * 2.5).toFixed(1)) }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "contrast"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_border_opacity"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: Math.round(SettingsManager.pillBorderOpacity * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_tertiary }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.pillBorderOpacity * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillBorderOpacity = v / 100 }
                                onUserReleased: function(v) { SettingsManager.pillBorderOpacity = v / 100 }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: Translations.t("pill_shadow")
                    description: Translations.t("pill_shadow_desc")
                    icon: "󰖚"
                    checked: SettingsManager.pillShadow
                    onToggled: function(v) { SettingsManager.pillShadow = v }
                }

                GridLayout {
                    visible: SettingsManager.pillShadow
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "shadow"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_shadow_opacity"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: Math.round(SettingsManager.pillShadowOpacity * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_tertiary }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.pillShadowOpacity / 0.4 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillShadowOpacity = parseFloat((v / 100 * 0.4).toFixed(2)) }
                                onUserReleased: function(v) { SettingsManager.pillShadowOpacity = parseFloat((v / 100 * 0.4).toFixed(2)) }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "vertical_align_bottom"; size: 16; color: Theme.m3_tertiary }
                                Text { text: Translations.t("pill_shadow_offset"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: SettingsManager.pillShadowOffsetY.toFixed(0) + "px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_tertiary }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.pillShadowOffsetY / 8 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillShadowOffsetY = parseFloat((v / 100 * 8).toFixed(1)) }
                                onUserReleased: function(v) { SettingsManager.pillShadowOffsetY = parseFloat((v / 100 * 8).toFixed(1)) }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: Translations.t("pill_hover_effect")
                    description: Translations.t("pill_hover_effect_desc")
                    icon: "󰆾"
                    checked: SettingsManager.pillHoverEffect
                    onToggled: function(v) { SettingsManager.pillHoverEffect = v }
                }

                SwitchOption {
                    title: Translations.t("pill_press_effect")
                    description: Translations.t("pill_press_effect_desc")
                    icon: "󰆿"
                    checked: SettingsManager.pillPressEffect
                    onToggled: function(v) { SettingsManager.pillPressEffect = v }
                }

                Rectangle {
                    visible: SettingsManager.pillHoverEffect
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70; radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_tertiary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "brightness_high"; size: 19; filled: true; color: Theme.m3_tertiary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: Translations.t("pill_hover_lighten"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _phlVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_tertiaryContainer
                                    Text { id: _phlVal; anchors.centerIn: parent; text: SettingsManager.pillHoverLighten.toFixed(2) + "x"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                }
                            }
                            StyleSlider {
                                size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 32
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.pillHoverLighten - 1.0) / 0.15 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.pillHoverLighten = parseFloat((1.0 + (v / 100) * 0.15).toFixed(2)) }
                                onUserReleased: function(v) { SettingsManager.pillHoverLighten = parseFloat((1.0 + (v / 100) * 0.15).toFixed(2)) }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 5) وحدات الشريط (Left, Center, Right Modules)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bar_left_section")
                cardIcon: "align_horizontal_left"
                cardBadge: root.leftActiveCount + "/5"
                accentColor: Theme.m3_secondary
                collapsible: true

                SwitchOption { title: Translations.t("bar_show_launcher");   icon: "󰀻"; checked: SettingsManager.showLauncher;   onToggled: function(v) { SettingsManager.showLauncher   = v } }
                SwitchOption { title: Translations.t("bar_show_workspaces"); icon: "󰇧"; checked: SettingsManager.showWorkspaces; onToggled: function(v) { SettingsManager.showWorkspaces = v } }
                SwitchOption { title: Translations.t("bar_show_taskbar");    icon: "󰖟"; checked: SettingsManager.showTaskbar;    onToggled: function(v) { SettingsManager.showTaskbar    = v } }
                SwitchOption { title: Translations.t("bar_show_tray");       icon: "󰄀"; checked: SettingsManager.showTray;       onToggled: function(v) { SettingsManager.showTray       = v } }
                SwitchOption { title: Translations.t("bar_show_media");      icon: "󰝚"; checked: SettingsManager.showMedia;      onToggled: function(v) { SettingsManager.showMedia      = v } }
            }

            ContentCard {
                cardTitle: Translations.t("bar_center_section")
                cardIcon: "align_horizontal_center"
                cardBadge: root.centerActiveCount + "/2"
                accentColor: Theme.m3_primary
                collapsible: true

                SwitchOption {
                    title: Translations.t("bar_show_clock")
                    icon: "󰥔"
                    checked: SettingsManager.showClock
                    onToggled: function(v) { SettingsManager.showClock = v }
                }

                SwitchOption {
                    title: Translations.t("bar_show_date")
                    icon: "󰸗"
                    checked: SettingsManager.showDate
                    onToggled: function(v) { SettingsManager.showDate = v }
                }

                SwitchOption {
                    title: Translations.t("bar_clock_24h")
                    description: Translations.t("bar_clock_24h_desc")
                    icon: "󰔡"
                    checked: SettingsManager.clock24h
                    onToggled: function(v) { SettingsManager.clock24h = v }
                }
            }

            ContentCard {
                cardTitle: Translations.t("bar_right_section")
                cardIcon: "align_horizontal_right"
                cardBadge: root.rightActiveCount + "/10"
                accentColor: Theme.m3_tertiary
                collapsible: true

                SwitchOption { title: Translations.t("bar_show_network");        icon: "󰛳"; checked: SettingsManager.showNetwork;       onToggled: function(v) { SettingsManager.showNetwork       = v } }
                SwitchOption { title: Translations.t("bar_show_bluetooth");      icon: "󰂯"; checked: SettingsManager.showBluetooth;     onToggled: function(v) { SettingsManager.showBluetooth     = v } }
                SwitchOption { title: Translations.t("bar_show_volume");         icon: "󰕾"; checked: SettingsManager.showVolume;        onToggled: function(v) { SettingsManager.showVolume        = v } }
                SwitchOption { title: Translations.t("bar_show_brightness");     icon: "󰃠"; checked: SettingsManager.showBrightness;    onToggled: function(v) { SettingsManager.showBrightness    = v } }
                SwitchOption { title: Translations.t("bar_show_battery");        icon: "󰁹"; checked: SettingsManager.showBattery;       onToggled: function(v) { SettingsManager.showBattery       = v } }
                SwitchOption { title: Translations.t("bar_show_keyboard");       icon: "󰌌"; checked: SettingsManager.showKeyboard;      onToggled: function(v) { SettingsManager.showKeyboard      = v } }
                SwitchOption { title: Translations.t("bar_show_updates");        icon: "󰚰"; checked: SettingsManager.showUpdates;       onToggled: function(v) { SettingsManager.showUpdates       = v } }
                SwitchOption { title: Translations.t("bar_show_notifications");  icon: "󰂚"; checked: SettingsManager.showNotifications; onToggled: function(v) { SettingsManager.showNotifications = v } }
                SwitchOption { title: Translations.t("bar_show_clipboard");      icon: "󰅎"; checked: SettingsManager.showClipboard;     onToggled: function(v) { SettingsManager.showClipboard     = v } }
                SwitchOption { title: Translations.t("bar_show_control_center"); icon: "󰄀"; checked: SettingsManager.showControlCenter; onToggled: function(v) { SettingsManager.showControlCenter = v } }
            }

            Item { height: 22 }
        }
    }
}