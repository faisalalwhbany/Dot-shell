// components/Settings/IslandSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property bool isCompactWidth: scrollArea.width < 460
    readonly property string activeStatusStyleId: SettingsManager.statusBarIconStyle ?? StatusBarIconStyles.defaultStyleId
    readonly property var activeStatusPreset: StatusBarIconStyles.getPreset(root.activeStatusStyleId)

    // قالب بطاقة المنزلق لإعادة الاستخدام النظيف بدون inline component
    Component {
        id: sliderCardComp

        Rectangle {
            id: sr
            property string label: ""
            property string icon: "tune"
            property string unit: ""
            property real   minV: 0
            property real   maxV: 100
            property real   curV: 0
            property int    decimals: 0
            property bool   active: true
            property color  accent: Theme.m3_tertiary
            property var    onChangedFn: null

            height: 76
            radius: 20
            opacity: active ? 1.0 : 0.4
            Behavior on opacity { NumberAnimation { duration: 200 } }

            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            function _map(p) {
                const raw = minV + (p / 100) * (maxV - minV)
                return parseFloat(raw.toFixed(decimals))
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12
                anchors.topMargin: 8; anchors.bottomMargin: 6
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MaterialSymbol {
                        icon: sr.icon
                        size: 16
                        color: sr.accent
                    }

                    Text {
                        text: sr.label
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        height: 20
                        implicitWidth: valTxt.implicitWidth + 10
                        radius: 10
                        color: Qt.alpha(sr.accent, 0.16)

                        Text {
                            id: valTxt
                            anchors.centerIn: parent
                            text: sr.curV.toFixed(sr.decimals) + sr.unit
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: sr.accent
                        }
                    }
                }

                StyleSlider {
                    size: "s"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    from: 0; to: 100; stepSize: 1
                    value: (sr.curV - sr.minV) / (sr.maxV - sr.minV) * 100
                    enabled: sr.active
                    showToolTip: false; scrollEnabled: false
                    onUserMoved:    function(v) { if (sr.onChangedFn) sr.onChangedFn(sr._map(v)) }
                    onUserReleased: function(v) { if (sr.onChangedFn) sr.onChangedFn(sr._map(v)) }
                }
            }
        }
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar; policy: ScrollBar.AsNeeded; width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_tertiary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: mainCol
            width: scrollArea.width
            spacing: 12

            Item { height: 2 }

            // =================================================================
            // 1) الأنشطة والمعاينة الحية للجزيرة الديناميكية
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("island_section_activities")
                cardIcon: "album"
                cardBadge: SettingsManager.islandSideBySide ? "Side-by-Side" : ("Max " + SettingsManager.islandMaxPrimary)
                accentColor: Theme.m3_tertiary
                contentSpacing: 10

                // ─── معاينة حية تفاعلية للجزيرة الديناميكية ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 112
                    radius: 22
                    clip: true

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.45) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.35) }
                    }
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                    border.width: 1

                    ColumnLayout {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: Math.max(8, SettingsManager.islandEdgeGap)
                        spacing: 6

                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: SettingsManager.islandSplitGap

                            Rectangle {
                                visible: !SettingsManager.islandSideBySide && SettingsManager.islandMaxPrimary >= 1
                                width: 36; height: 36; radius: 18
                                color: Theme.m3_surfaceContainerLowest
                                border.color: Qt.alpha(Theme.m3_primary, 0.5)
                                border.width: 1.5

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "battery_charging_full"
                                    size: 16
                                    filled: true
                                    color: Theme.m3_primary
                                }
                            }

                            Rectangle {
                                width: SettingsManager.islandSideBySide ? 248 : 154
                                height: 36
                                radius: 18
                                color: Theme.m3_surfaceContainerLowest
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.5)
                                border.width: 1.5
                                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                    spacing: 8

                                    Rectangle {
                                        width: 22; height: 22; radius: 11
                                        color: Theme.m3_tertiary
                                        MaterialSymbol { anchors.centerIn: parent; icon: "music_note"; size: 13; filled: true; color: Theme.m3_onTertiary }
                                    }

                                    Text {
                                        text: "14:30"
                                        font.pixelSize: 11; font.weight: Font.Black
                                        color: Theme.m3_onSurface
                                    }

                                    Item { Layout.fillWidth: true }

                                    Row {
                                        visible: SettingsManager.islandSideBySide
                                        spacing: 4
                                        Rectangle {
                                            width: 22; height: 22; radius: 11
                                            color: Theme.m3_primaryContainer
                                            MaterialSymbol { anchors.centerIn: parent; icon: "battery_charging_full"; size: 13; filled: true; color: Theme.m3_onPrimaryContainer }
                                        }
                                        Rectangle {
                                            width: 22; height: 22; radius: 11
                                            color: Theme.m3_secondaryContainer
                                            MaterialSymbol { anchors.centerIn: parent; icon: "bluetooth_connected"; size: 13; filled: true; color: Theme.m3_onSecondaryContainer }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: !SettingsManager.islandSideBySide && SettingsManager.islandMaxPrimary >= 2
                                width: 36; height: 36; radius: 18
                                color: Theme.m3_surfaceContainerLowest
                                border.color: Qt.alpha(Theme.m3_secondary, 0.5)
                                border.width: 1.5

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "bluetooth_connected"
                                    size: 16
                                    filled: true
                                    color: Theme.m3_secondary
                                }
                            }
                        }

                        RowLayout {
                            visible: SettingsManager.islandDotsEnabled
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 4

                            Repeater {
                                model: 4
                                delegate: Rectangle {
                                    required property int index
                                    width: index === 0 ? 14 : 5
                                    height: 5
                                    radius: 2.5
                                    color: index === 0 ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.35)
                                }
                            }
                        }
                    }
                }

                OptionsOption {
                    title: Translations.t("island_primary_count"); icon: "󰕰"
                    options: [Translations.t("island_primary_none"), "1", "2"]
                    values:  ["0", "1", "2"]
                    enabled: !SettingsManager.islandSideBySide
                    opacity: SettingsManager.islandSideBySide ? 0.4 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    current: SettingsManager.islandSideBySide
                             ? "0" : String(SettingsManager.islandMaxPrimary)
                    onPicked: function(v) {
                        if (!SettingsManager.islandSideBySide)
                            SettingsManager.islandMaxPrimary = parseInt(v)
                    }
                }

                SwitchOption {
                    title: Translations.t("island_side_by_side")
                    description: Translations.t("island_side_by_side_desc")
                    icon: "󰕴"
                    checked: SettingsManager.islandSideBySide
                    onToggled: function(v) {
                        const nextVal = (typeof v === "boolean") ? v : !SettingsManager.islandSideBySide
                        if (SettingsManager.islandSideBySide !== nextVal)
                            SettingsManager.islandSideBySide = nextVal
                    }
                }
            }

            // =================================================================
            // 2) التنقل التلقائي والسلوك
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("island_section_cycle")
                cardIcon: "autorenew"
                cardBadge: SettingsManager.islandAutoCycle && !SettingsManager.islandSideBySide
                           ? (SettingsManager.islandCycleInterval + "ms") : ""
                accentColor: Theme.m3_secondary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title: Translations.t("island_auto_cycle")
                    description: Translations.t("island_auto_cycle_desc")
                    icon: "󰑖"
                    enabled: !SettingsManager.islandSideBySide
                    checked: SettingsManager.islandAutoCycle
                    onToggled: function(v) { SettingsManager.islandAutoCycle = v }
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 76
                    sourceComponent: sliderCardComp
                    onLoaded: {
                        item.label = Qt.binding(() => Translations.t("island_cycle_interval"))
                        item.icon = "timer"
                        item.unit = "ms"
                        item.accent = Theme.m3_secondary
                        item.minV = 1000
                        item.maxV = 10000
                        item.curV = Qt.binding(() => SettingsManager.islandCycleInterval)
                        item.active = Qt.binding(() => SettingsManager.islandAutoCycle && !SettingsManager.islandSideBySide)
                        item.onChangedFn = function(v) { SettingsManager.islandCycleInterval = Math.round(v / 100) * 100 }
                    }
                }
            }

            ContentCard {
                cardTitle: Translations.t("island_section_behavior")
                cardIcon: "touch_app"
                cardBadge: SettingsManager.islandAutoHide ? "Auto-Hide" : ""
                accentColor: Theme.m3_secondary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title: Translations.t("island_auto_hide")
                    description: Translations.t("island_auto_hide_desc")
                    icon: "󰘓"
                    checked: SettingsManager.islandAutoHide
                    onToggled: function(v) {
                        SettingsManager.islandAutoHide = v
                        if (!v) SettingsManager.islandExclusionMode = "normal"
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 76
                    sourceComponent: sliderCardComp
                    onLoaded: {
                        item.label = Qt.binding(() => Translations.t("island_auto_hide_delay"))
                        item.icon = "timer"
                        item.unit = "ms"
                        item.accent = Theme.m3_secondary
                        item.minV = 100
                        item.maxV = 1500
                        item.curV = Qt.binding(() => SettingsManager.islandAutoHideDelay)
                        item.active = Qt.binding(() => SettingsManager.islandAutoHide)
                        item.onChangedFn = function(v) { SettingsManager.islandAutoHideDelay = Math.round(v / 50) * 50 }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                    opacity: SettingsManager.islandAutoHide ? 1.0 : 0.4
                    Behavior on opacity { NumberAnimation { duration: 200 } }

                    OptionsOption {
                        title: Translations.t("island_display_mode")
                        icon: "󰖲"
                        enabled: SettingsManager.islandAutoHide
                        options: [Translations.t("island_mode_overlay"), Translations.t("island_mode_exclusive")]
                        values:  ["overlay", "normal"]
                        current: SettingsManager.islandAutoHide ? SettingsManager.islandExclusionMode : "normal"
                        onPicked: function(v) {
                            if (SettingsManager.islandAutoHide)
                                SettingsManager.islandExclusionMode = v
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: isModeHintRow.implicitHeight + 14
                        radius: 14
                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.35)
                        RowLayout {
                            id: isModeHintRow
                            anchors.fill: parent; anchors.margins: 8; spacing: 8
                            MaterialSymbol { icon: "info"; size: 15; color: Theme.m3_secondary }
                            Text {
                                text: SettingsManager.islandAutoHide
                                    ? Translations.t("island_display_mode_desc")
                                    : Translations.t("island_display_mode_locked_desc")
                                font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                                wrapMode: Text.WordWrap; Layout.fillWidth: true
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) التوقيتات والمسافات
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("island_section_timing") + " & " + Translations.t("island_section_spacing")
                cardIcon: "tune"
                accentColor: Theme.m3_primary
                collapsible: true
                contentSpacing: 8

                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderCardComp
                        onLoaded: {
                            item.label = Qt.binding(() => Translations.t("island_auto_collapse"))
                            item.icon = "collapse_content"
                            item.unit = "ms"
                            item.accent = Theme.m3_primary
                            item.minV = 1000
                            item.maxV = 15000
                            item.curV = Qt.binding(() => SettingsManager.islandAutoCollapse)
                            item.onChangedFn = function(v) { SettingsManager.islandAutoCollapse = Math.round(v / 100) * 100 }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderCardComp
                        onLoaded: {
                            item.label = Qt.binding(() => Translations.t("island_alert_hold"))
                            item.icon = "notifications_active"
                            item.unit = "ms"
                            item.accent = Theme.m3_primary
                            item.minV = 500
                            item.maxV = 8000
                            item.curV = Qt.binding(() => SettingsManager.islandAlertHold)
                            item.onChangedFn = function(v) { SettingsManager.islandAlertHold = Math.round(v / 100) * 100 }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderCardComp
                        onLoaded: {
                            item.label = Qt.binding(() => Translations.t("island_edge_gap"))
                            item.icon = "vertical_align_top"
                            item.unit = "px"
                            item.accent = Theme.m3_tertiary
                            item.minV = 0
                            item.maxV = 24
                            item.curV = Qt.binding(() => SettingsManager.islandEdgeGap)
                            item.onChangedFn = function(v) { SettingsManager.islandEdgeGap = Math.round(v) }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderCardComp
                        onLoaded: {
                            item.label = Qt.binding(() => Translations.t("island_split_gap"))
                            item.icon = "space_bar"
                            item.unit = "px"
                            item.accent = Theme.m3_tertiary
                            item.minV = 0
                            item.maxV = 32
                            item.curV = Qt.binding(() => SettingsManager.islandSplitGap)
                            item.onChangedFn = function(v) { SettingsManager.islandSplitGap = Math.round(v) }
                        }
                    }
                }
            }

            // =================================================================
            // 4) نقاط التنقل
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("island_section_dots")
                cardIcon: "more_horiz"
                cardBadge: SettingsManager.islandDotsEnabled ? "ON" : "OFF"
                accentColor: Theme.m3_tertiary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title: Translations.t("island_dots_enabled"); icon: "󰇙"
                    checked: SettingsManager.islandDotsEnabled
                    onToggled: function(v) { SettingsManager.islandDotsEnabled = v }
                }

                SwitchOption {
                    title: Translations.t("island_dots_autohide")
                    description: Translations.t("island_dots_autohide_desc")
                    icon: "󰘓"
                    enabled: SettingsManager.islandDotsEnabled
                    checked: SettingsManager.islandDotsAutoHide
                    onToggled: function(v) { SettingsManager.islandDotsAutoHide = v }
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 76
                    sourceComponent: sliderCardComp
                    onLoaded: {
                        item.label = Qt.binding(() => Translations.t("island_dots_fade"))
                        item.icon = "blur_linear"
                        item.unit = "ms"
                        item.accent = Theme.m3_tertiary
                        item.minV = 0
                        item.maxV = 600
                        item.curV = Qt.binding(() => SettingsManager.islandDotsFade)
                        item.active = Qt.binding(() => SettingsManager.islandDotsEnabled && SettingsManager.islandDotsAutoHide)
                        item.onChangedFn = function(v) { SettingsManager.islandDotsFade = Math.round(v / 10) * 10 }
                    }
                }
            }

            // =================================================================
            // 5) شريط الحالة وتصميم الأيقونات
            // =================================================================
            StatusBarSettings {
                isCompactWidth: scrollArea.width < 460
            }

            Item { height: 22 }
        }
    }
}