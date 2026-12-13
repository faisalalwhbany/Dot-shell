// components/Settings/DockSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.Config
import qs.services
import qs.components.Settings
import qs.modules

Item {
    id: root
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property bool isCompactWidth: scrollArea.width < 460

    readonly property string activeAlignLabel: {
        if (SettingsManager.dockAlignment === "left")  return Translations.t("dock_align_left")
        if (SettingsManager.dockAlignment === "right") return Translations.t("dock_align_right")
        return Translations.t("dock_align_center")
    }

    // ─── قالب موحد لبطاقات شرائط التمرير (Standard QML Component) ───
    Component {
        id: sliderTileComp

        Rectangle {
            id: tile
            property string title: ""
            property string icon: ""
            property string valueText: ""
            property color accentColor: Theme.m3_primary
            property real sliderValue: 0
            property real from: 0
            property real to: 100
            property real stepSize: 1
            property bool tileEnabled: SettingsManager.dockEnabled
            property bool wide: false
            property var onMovedFn: null
            property var onReleasedFn: null

            anchors.fill: parent
            radius: 20
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            // تخطيط البطاقة العريضة
            RowLayout {
                visible: tile.wide
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    width: 38; height: 38; radius: 13
                    color: Qt.alpha(tile.accentColor, 0.14)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: tile.icon
                        size: 19
                        filled: true
                        color: tile.accentColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: tile.title
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Rectangle {
                            height: 22
                            implicitWidth: _wideVal.implicitWidth + 12
                            radius: 11
                            color: Qt.alpha(tile.accentColor, 0.16)
                            Text {
                                id: _wideVal
                                anchors.centerIn: parent
                                text: tile.valueText
                                font.pixelSize: 11
                                font.weight: Font.Black
                                color: tile.accentColor
                            }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        size: "s"
                        from: tile.from
                        to: tile.to
                        stepSize: tile.stepSize
                        value: tile.sliderValue
                        enabled: tile.tileEnabled
                        showToolTip: false
                        scrollEnabled: false
                        onUserMoved:    function(v) { if (tile.onMovedFn) tile.onMovedFn(v) }
                        onUserReleased: function(v) { if (tile.onReleasedFn) tile.onReleasedFn(v) }
                    }
                }
            }

            // تخطيط البطاقة المدمجة
            ColumnLayout {
                visible: !tile.wide
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 6
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MaterialSymbol {
                        icon: tile.icon
                        size: 16
                        color: tile.accentColor
                    }
                    Text {
                        text: tile.title
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        height: 20
                        implicitWidth: _compactVal.implicitWidth + 10
                        radius: 10
                        color: Qt.alpha(tile.accentColor, 0.14)
                        Text {
                            id: _compactVal
                            anchors.centerIn: parent
                            text: tile.valueText
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: tile.accentColor
                        }
                    }
                }

                StyleSlider {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    size: "s"
                    from: tile.from
                    to: tile.to
                    stepSize: tile.stepSize
                    value: tile.sliderValue
                    enabled: tile.tileEnabled
                    showToolTip: false
                    scrollEnabled: false
                    onUserMoved:    function(v) { if (tile.onMovedFn) tile.onMovedFn(v) }
                    onUserReleased: function(v) { if (tile.onReleasedFn) tile.onReleasedFn(v) }
                }
            }
        }
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth:  width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior:     Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar
            policy: ScrollBar.AsNeeded
            width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: Appearance.fast } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: mainCol
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) القسم العام والمعاينة الحية التفاعلية (General & Live Dock Studio)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("dock_section_general")
                cardSubtitle: Translations.t("dock_enabled_desc")
                cardIcon: "dock_to_bottom"
                cardBadge: SettingsManager.dockEnabled ? "ON" : "OFF"
                elevated: true
                accentColor: SettingsManager.dockEnabled ? Theme.m3_primary : Theme.m3_outline
                contentSpacing: 10

                // ─── معاينة حية تفاعلية لشريط التطبيقات ───
                Rectangle {
                    id: previewCanvas
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 156
                    radius: 22
                    clip: true
                    opacity: SettingsManager.dockEnabled ? 1.0 : 0.45
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.42) }
                        GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.48) }
                    }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    // هالات ضوئية خلف الدوك لإظهار الشفافية
                    Rectangle {
                        width: 140; height: 140; radius: 70
                        x: 30; y: -20
                        color: Qt.alpha(Theme.m3_primary, 0.28)
                    }
                    Rectangle {
                        width: 120; height: 120; radius: 60
                        anchors.right: parent.right
                        anchors.rightMargin: 40
                        y: 25
                        color: Qt.alpha(Theme.m3_tertiary, 0.28)
                    }

                    // بطاقة معاينة النافذة المصغرة
                    Rectangle {
                        id: previewThumbnailCard
                        readonly property bool showCard: SettingsManager.dockEnabled
                                                       && SettingsManager.dockPreviewEnabled
                                                       && dockPreviewBar.hoveredIndex >= 0
                                                       && dockPreviewBar.hoveredIndex < 4
                        readonly property real cardScale: 0.46
                        readonly property int scaledW: Math.round(SettingsManager.dockPreviewCardWidth * cardScale)
                        readonly property int scaledH: Math.round(SettingsManager.dockPreviewCardHeight * cardScale)

                        visible: opacity > 0.01
                        opacity: showCard ? SettingsManager.dockPreviewOpacity : 0.0
                        scale: showCard ? 1.0 : 0.88
                        width: Math.max(76, scaledW)
                        height: Math.max(54, scaledH)
                        radius: 12
                        anchors.bottom: dockPreviewBar.top
                        anchors.bottomMargin: 8
                        anchors.horizontalCenter: dockPreviewBar.horizontalCenter

                        color: Theme.m3_surfaceContainerHigh
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.45)
                        border.width: 1

                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

                            RowLayout {
                                visible: SettingsManager.dockPreviewShowTitle || SettingsManager.dockPreviewCloseButton
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    visible: SettingsManager.dockPreviewShowTitle
                                    text: dockPreviewBar.hoveredAppTitle
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: SettingsManager.dockPreviewCloseButton
                                    width: 12; height: 12; radius: 6
                                    color: Qt.alpha(Theme.m3_error, 0.2)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "close"
                                        size: 8
                                        color: Theme.m3_error
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 7
                                color: SettingsManager.dockPreviewLiveThumbnail
                                       ? Qt.alpha(Theme.m3_primaryContainer, 0.55)
                                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                border.width: 1

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: SettingsManager.dockPreviewLiveThumbnail ? "web_asset" : "apps"
                                    size: 16
                                    filled: true
                                    color: Theme.m3_primary
                                }
                            }
                        }
                    }

                    // شريط الدوك المصغر المحاكي للإعدادات الفعلية
                    Rectangle {
                        id: dockPreviewBar
                        readonly property real scaleFactor: 0.62
                        readonly property int prevIconSize: Math.round(SettingsManager.dockIconSize * scaleFactor)
                        readonly property int prevPad: Math.max(4, Math.round(SettingsManager.dockPadding * scaleFactor))
                        readonly property int prevSpace: Math.max(3, Math.round(SettingsManager.dockSpacing * scaleFactor))

                        property real pointerX: -1
                        property bool pointerActive: false
                        property int hoveredIndex: -1
                        readonly property var appTitles: ["Files", "Terminal", "Browser", "Music"]
                        readonly property string hoveredAppTitle: (hoveredIndex >= 0 && hoveredIndex < appTitles.length)
                                                                  ? appTitles[hoveredIndex] : ""

                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Math.max(6, Math.round(SettingsManager.dockMargin * 0.45))

                        anchors.left: SettingsManager.dockFullWidth || SettingsManager.dockAlignment === "left"
                                      ? parent.left : undefined
                        anchors.right: SettingsManager.dockFullWidth || SettingsManager.dockAlignment === "right"
                                       ? parent.right : undefined
                        anchors.horizontalCenter: (!SettingsManager.dockFullWidth && SettingsManager.dockAlignment === "center")
                                                  ? parent.horizontalCenter : undefined
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16

                        width: SettingsManager.dockFullWidth
                               ? undefined
                               : Math.min(parent.width - 32, prevRow.implicitWidth + prevPad * 2)
                        height: prevIconSize + prevPad * 2 + (SettingsManager.dockShowRunning ? 6 : 0)
                        radius: Math.min(SettingsManager.dockRadius * 0.75, height / 2)

                        color: {
                            const c = Theme.m3_surfaceContainerLow
                            return Qt.rgba(c.r, c.g, c.b, SettingsManager.dockBgOpacity)
                        }
                        border.color: Qt.alpha(Theme.m3_primary, 0.42)
                        border.width: 1.5

                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on color  { ColorAnimation  { duration: 180 } }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: SettingsManager.dockEnabled
                            onPositionChanged: function(mouse) {
                                dockPreviewBar.pointerX = mouse.x
                                dockPreviewBar.pointerActive = true
                            }
                            onPressed: function(mouse) {
                                dockPreviewBar.pointerX = mouse.x
                                dockPreviewBar.pointerActive = true
                            }
                            onExited: {
                                dockPreviewBar.pointerActive = false
                                dockPreviewBar.hoveredIndex = -1
                            }
                            onReleased: {
                                if (!containsMouse) {
                                    dockPreviewBar.pointerActive = false
                                    dockPreviewBar.hoveredIndex = -1
                                }
                            }
                            onClicked: function(mouse) {
                                for (let i = 0; i < appRepeater.count; i++) {
                                    const item = appRepeater.itemAt(i)
                                    if (item) {
                                        const mapped = item.mapToItem(dockPreviewBar, 0, 0)
                                        if (mouse.x >= mapped.x && mouse.x <= mapped.x + item.width) {
                                            if (SettingsManager.dockBounce)
                                                item.triggerBounce()
                                            break
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            id: prevRow
                            anchors.centerIn: parent
                            spacing: dockPreviewBar.prevSpace

                            Repeater {
                                id: appRepeater
                                model: [
                                    { icon: "folder",     color: Theme.m3_primary,   running: true  },
                                    { icon: "terminal",   color: Theme.m3_secondary, running: true  },
                                    { icon: "language",   color: Theme.m3_tertiary,  running: false },
                                    { icon: "music_note", color: Theme.m3_primary,   running: true  }
                                ]
                                delegate: ColumnLayout {
                                    id: appDelegate
                                    required property var modelData
                                    required property int index
                                    spacing: 3

                                    property real bounceOffset: 0

                                    function triggerBounce() {
                                        bounceAnim.restart()
                                    }

                                    SequentialAnimation {
                                        id: bounceAnim
                                        NumberAnimation { target: appDelegate; property: "bounceOffset"; to: -10; duration: 150; easing.type: Easing.OutQuad }
                                        NumberAnimation { target: appDelegate; property: "bounceOffset"; to: 0;   duration: 240; easing.type: Easing.OutBounce }
                                    }

                                    readonly property real magFactor: {
                                        if (!SettingsManager.dockMagnify || !dockPreviewBar.pointerActive)
                                            return 1.0
                                        const centerInBar = appDelegate.x + prevRow.x + appDelegate.width / 2
                                        const distUnits = Math.abs(dockPreviewBar.pointerX - centerInBar) / Math.max(18, dockPreviewBar.prevIconSize + dockPreviewBar.prevSpace)
                                        const spread = Math.max(0.8, SettingsManager.dockMagnifySpread * 0.65)
                                        const influence = Math.exp(-(distUnits * distUnits) / (2 * spread * spread))
                                        if (distUnits < 0.55)
                                            dockPreviewBar.hoveredIndex = index
                                        const previewMaxScale = 1.0 + (SettingsManager.dockMagnifyScale - 1.0) * 0.55
                                        return 1.0 + (previewMaxScale - 1.0) * influence
                                    }

                                    Rectangle {
                                        Layout.alignment: Qt.AlignHCenter
                                        width: dockPreviewBar.prevIconSize
                                        height: dockPreviewBar.prevIconSize
                                        radius: Math.round(dockPreviewBar.prevIconSize * 0.32)
                                        color: Qt.alpha(modelData.color, 0.22)
                                        border.color: Qt.alpha(modelData.color, 0.45)
                                        border.width: 1

                                        scale: appDelegate.magFactor
                                        transformOrigin: Item.Bottom
                                        y: appDelegate.bounceOffset - (appDelegate.magFactor - 1.0) * 4

                                        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: modelData.icon
                                            size: Math.max(12, Math.round(dockPreviewBar.prevIconSize * 0.56))
                                            filled: true
                                            color: modelData.color
                                        }
                                    }

                                    Rectangle {
                                        visible: SettingsManager.dockShowRunning
                                        Layout.alignment: Qt.AlignHCenter
                                        width: modelData.running ? 10 : 4
                                        height: 3
                                        radius: 1.5
                                        color: modelData.running ? modelData.color : "transparent"
                                    }
                                }
                            }

                            // الفاصل
                            Rectangle {
                                visible: SettingsManager.dockShowSep
                                width: 1.5
                                height: dockPreviewBar.prevIconSize * 0.72
                                radius: 1
                                color: Qt.alpha(Theme.m3_outlineVariant, 0.6)
                            }

                            // أيقونة التطبيقات المفتوحة الإضافية
                            ColumnLayout {
                                spacing: 3
                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: dockPreviewBar.prevIconSize
                                    height: dockPreviewBar.prevIconSize
                                    radius: Math.round(dockPreviewBar.prevIconSize * 0.32)
                                    color: Qt.alpha(Theme.m3_secondary, 0.22)
                                    border.color: Qt.alpha(Theme.m3_secondary, 0.45)
                                    border.width: 1

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "apps"
                                        size: Math.max(12, Math.round(dockPreviewBar.prevIconSize * 0.56))
                                        filled: true
                                        color: Theme.m3_secondary
                                    }
                                }
                                Rectangle {
                                    visible: SettingsManager.dockShowRunning
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 4; height: 3; radius: 1.5
                                    color: "transparent"
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title:       Translations.t("dock_enabled")
                    description: Translations.t("dock_enabled_desc")
                    icon: "󰇙"
                    checked: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockEnabled = v }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    opacity: SettingsManager.dockEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    SwitchOption {
                        title:       Translations.t("dock_auto_hide")
                        description: Translations.t("dock_auto_hide_desc")
                        icon: "󰘲"
                        checked: SettingsManager.dockAutoHide
                        enabled: SettingsManager.dockEnabled
                        onToggled: function(v) { SettingsManager.dockAutoHide = v }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 4
                        spacing: 6

                        Layout.maximumHeight: SettingsManager.dockAutoHide && SettingsManager.dockEnabled
                                              ? (floatingOption.implicitHeight + hintBox.implicitHeight + 14)
                                              : 0
                        opacity: SettingsManager.dockAutoHide && SettingsManager.dockEnabled ? 1.0 : 0.0
                        clip: true

                        Behavior on Layout.maximumHeight {
                            NumberAnimation { duration: Appearance.normal; easing.type: Easing.OutCubic }
                        }
                        Behavior on opacity {
                            NumberAnimation { duration: Appearance.normal }
                        }

                        SwitchOption {
                            id: floatingOption
                            Layout.fillWidth: true
                            title:       Translations.t("dock_floating")
                            description: Translations.t("dock_floating_desc")
                            icon: "󱂬"
                            checked: SettingsManager.dockFloating
                            enabled: SettingsManager.dockAutoHide && SettingsManager.dockEnabled
                            onToggled: function(v) { SettingsManager.dockFloating = v }
                        }

                        Rectangle {
                            id: hintBox
                            Layout.fillWidth: true
                            Layout.bottomMargin: 4
                            implicitHeight: hintRow.implicitHeight + 16
                            radius: 16
                            color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
                            border.color: Qt.alpha(Theme.m3_primary, 0.22)
                            border.width: 1

                            RowLayout {
                                id: hintRow
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                MaterialSymbol {
                                    icon: "info"
                                    size: 16
                                    filled: true
                                    color: Theme.m3_primary
                                }

                                Text {
                                    text: Translations.t("dock_auto_hide_hint")
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 2) المظهر والأبعاد (Appearance & Dimensions)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("dock_section_appearance")
                cardIcon: "tune"
                cardBadge: SettingsManager.dockIconSize + "px"
                accentColor: Theme.m3_primary
                contentSpacing: 8

                opacity: SettingsManager.dockEnabled ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                // ─── حجم الأيقونات ───
                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70
                    sourceComponent: sliderTileComp
                    onLoaded: {
                        item.wide = true
                        item.title = Qt.binding(function() { return Translations.t("dock_icon_size") })
                        item.icon = "photo_size_select_large"
                        item.valueText = Qt.binding(function() { return SettingsManager.dockIconSize + "px" })
                        item.accentColor = Qt.binding(function() { return Theme.m3_primary })
                        item.sliderValue = Qt.binding(function() { return (SettingsManager.dockIconSize - 24) / (72 - 24) * 100 })
                        item.onMovedFn = function(v) { SettingsManager.dockIconSize = Math.round(24 + (v / 100) * (72 - 24)) }
                        item.onReleasedFn = function(v) { SettingsManager.dockIconSize = Math.round(24 + (v / 100) * (72 - 24)) }
                    }
                }

                // ─── شبكة متجاوبة: الهامش، الحشوة، التباعد، الاستدارة ───
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: root.isCompactWidth ? 1 : 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.title = Qt.binding(function() { return Translations.t("dock_margin") })
                            item.icon = "margin"
                            item.valueText = Qt.binding(function() { return SettingsManager.dockMargin + "px" })
                            item.accentColor = Qt.binding(function() { return Theme.m3_primary })
                            item.sliderValue = Qt.binding(function() { return SettingsManager.dockMargin / 40 * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockMargin = Math.round((v / 100) * 40) }
                            item.onReleasedFn = function(v) { SettingsManager.dockMargin = Math.round((v / 100) * 40) }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.title = Qt.binding(function() { return Translations.t("dock_padding") })
                            item.icon = "padding"
                            item.valueText = Qt.binding(function() { return SettingsManager.dockPadding + "px" })
                            item.accentColor = Qt.binding(function() { return Theme.m3_primary })
                            item.sliderValue = Qt.binding(function() { return SettingsManager.dockPadding / 32 * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockPadding = Math.round((v / 100) * 32) }
                            item.onReleasedFn = function(v) { SettingsManager.dockPadding = Math.round((v / 100) * 32) }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.title = Qt.binding(function() { return Translations.t("dock_spacing") })
                            item.icon = "space_bar"
                            item.valueText = Qt.binding(function() { return SettingsManager.dockSpacing + "px" })
                            item.accentColor = Qt.binding(function() { return Theme.m3_primary })
                            item.sliderValue = Qt.binding(function() { return SettingsManager.dockSpacing / 24 * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockSpacing = Math.round((v / 100) * 24) }
                            item.onReleasedFn = function(v) { SettingsManager.dockSpacing = Math.round((v / 100) * 24) }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.title = Qt.binding(function() { return Translations.t("dock_radius") })
                            item.icon = "rounded_corner"
                            item.valueText = Qt.binding(function() { return SettingsManager.dockRadius + "px" })
                            item.accentColor = Qt.binding(function() { return Theme.m3_primary })
                            item.sliderValue = Qt.binding(function() { return SettingsManager.dockRadius / 40 * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockRadius = Math.round((v / 100) * 40) }
                            item.onReleasedFn = function(v) { SettingsManager.dockRadius = Math.round((v / 100) * 40) }
                        }
                    }
                }

                // ─── شفافية الخلفية ───
                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70
                    sourceComponent: sliderTileComp
                    onLoaded: {
                        item.wide = true
                        item.title = Qt.binding(function() { return Translations.t("dock_bg_opacity") })
                        item.icon = "opacity"
                        item.valueText = Qt.binding(function() { return Math.round(SettingsManager.dockBgOpacity * 100) + "%" })
                        item.accentColor = Qt.binding(function() { return Theme.m3_primary })
                        item.sliderValue = Qt.binding(function() { return SettingsManager.dockBgOpacity * 100 })
                        item.onMovedFn = function(v) { SettingsManager.dockBgOpacity = v / 100 }
                        item.onReleasedFn = function(v) { SettingsManager.dockBgOpacity = v / 100 }
                    }
                }
            }

            // =================================================================
            // 3) تخطيط الدوك والمحاذاة (Layout & Alignment)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("dock_section_layout")
                cardIcon: "view_quilt"
                cardBadge: SettingsManager.dockFullWidth ? Translations.t("dock_width_full") : Translations.t("dock_width_auto")
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                opacity: SettingsManager.dockEnabled ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "width_full"; size: 17; color: Theme.m3_secondary }
                        Text { text: Translations.t("dock_full_width"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Repeater {
                            model: [
                                { labelKey: "dock_width_auto", icon: "width_normal", value: false },
                                { labelKey: "dock_width_full", icon: "width_full",   value: true  }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: SettingsManager.dockFullWidth === modelData.value

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 58
                                radius: wMouse.containsPress ? 12 : (sel ? 20 : 16)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (wMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: wMouse.containsPress ? 0.96 : 1.0

                                Behavior on color        { ColorAnimation  { duration: 160 } }
                                Behavior on border.color { ColorAnimation  { duration: 160 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 8

                                    MaterialSymbol {
                                        icon: modelData.icon
                                        size: 20
                                        filled: sel
                                        iconWeight: sel ? 600 : 400
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }

                                    Text {
                                        text: Translations.t(modelData.labelKey)
                                        font.pixelSize: 12
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: wMouse
                                    anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: SettingsManager.dockEnabled
                                    onClicked: {
                                        SettingsManager.dockFullWidth = modelData.value
                                        if (!modelData.value)
                                            SettingsManager.dockAlignment = "center"
                                    }
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "align_horizontal_center"; size: 17; color: Theme.m3_secondary }
                        Text { text: Translations.t("dock_alignment"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        Rectangle {
                            height: 22; implicitWidth: _alVal.implicitWidth + 12; radius: 11
                            color: Qt.alpha(Theme.m3_secondary, SettingsManager.dockFullWidth ? 0.16 : 0.08)
                            Text {
                                id: _alVal
                                anchors.centerIn: parent
                                text: root.activeAlignLabel
                                font.pixelSize: 11; font.weight: Font.Black
                                color: SettingsManager.dockFullWidth ? Theme.m3_secondary : Qt.alpha(Theme.m3_secondary, 0.5)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        opacity: SettingsManager.dockFullWidth ? 1.0 : 0.38
                        Behavior on opacity { NumberAnimation { duration: Appearance.normal } }
                        Repeater {
                            model: [
                                { labelKey: "dock_align_left",   icon: "align_horizontal_left",   value: "left"   },
                                { labelKey: "dock_align_center", icon: "align_horizontal_center", value: "center" },
                                { labelKey: "dock_align_right",  icon: "align_horizontal_right",  value: "right"  }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: SettingsManager.dockAlignment === modelData.value

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 58
                                radius: aMouse.containsPress && SettingsManager.dockFullWidth ? 12 : (sel ? 20 : 16)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (aMouse.containsMouse && SettingsManager.dockFullWidth
                                              ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                              : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: aMouse.containsPress && SettingsManager.dockFullWidth ? 0.96 : 1.0

                                Behavior on color        { ColorAnimation  { duration: 160 } }
                                Behavior on border.color { ColorAnimation  { duration: 160 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                ColumnLayout {
                                    anchors.centerIn: parent; spacing: 4
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: modelData.icon
                                        size: 19
                                        filled: sel
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: Translations.t(modelData.labelKey)
                                        font.pixelSize: 11
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: aMouse
                                    anchors.fill: parent; hoverEnabled: true
                                    cursorShape: SettingsManager.dockFullWidth ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    enabled: SettingsManager.dockEnabled && SettingsManager.dockFullWidth
                                    onClicked: SettingsManager.dockAlignment = modelData.value
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: alignHintRow.implicitHeight + 16
                        radius: 16
                        color: SettingsManager.dockFullWidth
                               ? Qt.alpha(Theme.m3_secondaryContainer, 0.35)
                               : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.45)
                        border.color: SettingsManager.dockFullWidth
                                      ? Qt.alpha(Theme.m3_secondary, 0.22)
                                      : Qt.alpha(Theme.m3_outlineVariant, 0.2)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: Appearance.normal } }

                        RowLayout {
                            id: alignHintRow
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            MaterialSymbol {
                                icon: SettingsManager.dockFullWidth ? "info" : "lightbulb"
                                size: 16
                                filled: true
                                color: SettingsManager.dockFullWidth ? Theme.m3_secondary : Theme.m3_onSurfaceVariant
                            }

                            Text {
                                text: SettingsManager.dockFullWidth
                                    ? Translations.t("dock_align_hint_full")
                                    : Translations.t("dock_align_hint_auto")
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 4) السلوك والتفاعل (Behavior & Magnification)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("dock_section_behavior")
                cardIcon: "touch_app"
                accentColor: Theme.m3_secondary
                collapsible: true

                opacity: SettingsManager.dockEnabled ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                SwitchOption {
                    title:       Translations.t("dock_show_running")
                    description: Translations.t("dock_show_running_desc")
                    icon: "󰖯"
                    checked: SettingsManager.dockShowRunning
                    enabled: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockShowRunning = v }
                }

                SwitchOption {
                    title:       Translations.t("dock_show_labels")
                    description: Translations.t("dock_show_labels_desc")
                    icon: "󰈚"
                    checked: SettingsManager.dockShowLabels
                    enabled: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockShowLabels = v }
                }

                SwitchOption {
                    title:       Translations.t("dock_show_sep")
                    description: Translations.t("dock_show_sep_desc")
                    icon: "󰹞"
                    checked: SettingsManager.dockShowSep
                    enabled: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockShowSep = v }
                }

                SwitchOption {
                    title:       Translations.t("dock_bounce")
                    description: Translations.t("dock_bounce_desc")
                    icon: "󰜞"
                    checked: SettingsManager.dockBounce
                    enabled: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockBounce = v }
                }
            }

            // =================================================================
            // 5) تكبير الأيقونات عند التحويم (Magnification)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("dock_section_magnify")
                cardIcon: "zoom_in"
                cardBadge: SettingsManager.dockMagnify ? SettingsManager.dockMagnifyScale.toFixed(1) + "×" : "OFF"
                accentColor: Theme.m3_tertiary
                collapsible: true
                contentSpacing: 8

                opacity: SettingsManager.dockEnabled ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                SwitchOption {
                    title:       Translations.t("dock_magnify")
                    description: Translations.t("dock_magnify_desc")
                    icon: "󰍉"
                    checked: SettingsManager.dockMagnify
                    enabled: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockMagnify = v }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: root.isCompactWidth ? 1 : 2
                    columnSpacing: 8
                    rowSpacing: 8
                    opacity: SettingsManager.dockMagnify && SettingsManager.dockEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.title = Qt.binding(function() { return Translations.t("dock_magnify_scale") })
                            item.icon = "aspect_ratio"
                            item.valueText = Qt.binding(function() { return SettingsManager.dockMagnifyScale.toFixed(1) + "×" })
                            item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                            item.tileEnabled = Qt.binding(function() { return SettingsManager.dockMagnify && SettingsManager.dockEnabled })
                            item.sliderValue = Qt.binding(function() { return (SettingsManager.dockMagnifyScale - 1.1) / (2.5 - 1.1) * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockMagnifyScale = parseFloat((1.1 + (v / 100) * (2.5 - 1.1)).toFixed(1)) }
                            item.onReleasedFn = function(v) { SettingsManager.dockMagnifyScale = parseFloat((1.1 + (v / 100) * (2.5 - 1.1)).toFixed(1)) }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.title = Qt.binding(function() { return Translations.t("dock_magnify_spread") })
                            item.icon = "waves"
                            item.valueText = Qt.binding(function() { return SettingsManager.dockMagnifySpread.toFixed(1) })
                            item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                            item.tileEnabled = Qt.binding(function() { return SettingsManager.dockMagnify && SettingsManager.dockEnabled })
                            item.sliderValue = Qt.binding(function() { return (SettingsManager.dockMagnifySpread - 1.0) / (6.0 - 1.0) * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockMagnifySpread = parseFloat((1.0 + (v / 100) * (6.0 - 1.0)).toFixed(1)) }
                            item.onReleasedFn = function(v) { SettingsManager.dockMagnifySpread = parseFloat((1.0 + (v / 100) * (6.0 - 1.0)).toFixed(1)) }
                        }
                    }
                }
            }

            // =================================================================
            // 6) معاينة النوافذ المصغرة (Window Thumbnails Preview)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("dock_section_preview")
                cardIcon: "picture_in_picture"
                cardBadge: SettingsManager.dockPreviewEnabled ? "ON" : "OFF"
                accentColor: Theme.m3_tertiary
                collapsible: true
                contentSpacing: 8

                opacity: SettingsManager.dockEnabled ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                SwitchOption {
                    title:       Translations.t("dock_preview_enabled")
                    description: Translations.t("dock_preview_enabled_desc")
                    icon: "󰖯"
                    checked: SettingsManager.dockPreviewEnabled
                    enabled: SettingsManager.dockEnabled
                    onToggled: function(v) { SettingsManager.dockPreviewEnabled = v }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    opacity: SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    SwitchOption {
                        title:       Translations.t("dock_preview_live")
                        description: Translations.t("dock_preview_live_desc")
                        icon: "󰄀"
                        checked: SettingsManager.dockPreviewLiveThumbnail
                        enabled: SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled
                        onToggled: function(v) { SettingsManager.dockPreviewLiveThumbnail = v }
                    }

                    SwitchOption {
                        title:       Translations.t("dock_preview_title")
                        description: Translations.t("dock_preview_title_desc")
                        icon: "󰗀"
                        checked: SettingsManager.dockPreviewShowTitle
                        enabled: SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled
                        onToggled: function(v) { SettingsManager.dockPreviewShowTitle = v }
                    }

                    SwitchOption {
                        title:       Translations.t("dock_preview_close_btn")
                        description: Translations.t("dock_preview_close_btn_desc")
                        icon: "󰅖"
                        checked: SettingsManager.dockPreviewCloseButton
                        enabled: SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled
                        onToggled: function(v) { SettingsManager.dockPreviewCloseButton = v }
                    }

                    SwitchOption {
                        title:       Translations.t("dock_preview_hover_peek")
                        description: Translations.t("dock_preview_hover_peek_desc")
                        icon: "󰛐"
                        checked: SettingsManager.dockPreviewHoverPeek
                        enabled: SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled
                        onToggled: function(v) { SettingsManager.dockPreviewHoverPeek = v }
                    }

                    SwitchOption {
                        title:       Translations.t("dock_preview_keyboard_nav")
                        description: Translations.t("dock_preview_keyboard_nav_desc")
                        icon: "󰧑"
                        checked: SettingsManager.dockPreviewKeyboardNav
                        enabled: SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled
                        onToggled: function(v) { SettingsManager.dockPreviewKeyboardNav = v }
                    }

                    // شبكة متجاوبة للتوقيت والأبعاد
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        columns: root.isCompactWidth ? 1 : 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Loader {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                            sourceComponent: sliderTileComp
                            onLoaded: {
                                item.title = Qt.binding(function() { return Translations.t("dock_preview_show_delay") })
                                item.icon = "timer"
                                item.valueText = Qt.binding(function() { return SettingsManager.dockPreviewShowDelay + "ms" })
                                item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                                item.tileEnabled = Qt.binding(function() { return SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled })
                                item.sliderValue = Qt.binding(function() { return SettingsManager.dockPreviewShowDelay / 1500 * 100 })
                                item.onMovedFn = function(v) { SettingsManager.dockPreviewShowDelay = Math.round((v / 100) * 1500) }
                                item.onReleasedFn = function(v) { SettingsManager.dockPreviewShowDelay = Math.round((v / 100) * 1500) }
                            }
                        }

                        Loader {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                            sourceComponent: sliderTileComp
                            onLoaded: {
                                item.title = Qt.binding(function() { return Translations.t("dock_preview_hide_delay") })
                                item.icon = "timer_off"
                                item.valueText = Qt.binding(function() { return SettingsManager.dockPreviewHideDelay + "ms" })
                                item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                                item.tileEnabled = Qt.binding(function() { return SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled })
                                item.sliderValue = Qt.binding(function() { return SettingsManager.dockPreviewHideDelay / 1000 * 100 })
                                item.onMovedFn = function(v) { SettingsManager.dockPreviewHideDelay = Math.round((v / 100) * 1000) }
                                item.onReleasedFn = function(v) { SettingsManager.dockPreviewHideDelay = Math.round((v / 100) * 1000) }
                            }
                        }

                        Loader {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                            sourceComponent: sliderTileComp
                            onLoaded: {
                                item.title = Qt.binding(function() { return Translations.t("dock_preview_card_width") })
                                item.icon = "width"
                                item.valueText = Qt.binding(function() { return SettingsManager.dockPreviewCardWidth + "px" })
                                item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                                item.tileEnabled = Qt.binding(function() { return SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled })
                                item.sliderValue = Qt.binding(function() { return (SettingsManager.dockPreviewCardWidth - 120) / (240 - 120) * 100 })
                                item.onMovedFn = function(v) { SettingsManager.dockPreviewCardWidth = Math.round(120 + (v / 100) * (240 - 120)) }
                                item.onReleasedFn = function(v) { SettingsManager.dockPreviewCardWidth = Math.round(120 + (v / 100) * (240 - 120)) }
                            }
                        }

                        Loader {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
                            sourceComponent: sliderTileComp
                            onLoaded: {
                                item.title = Qt.binding(function() { return Translations.t("dock_preview_card_height") })
                                item.icon = "height"
                                item.valueText = Qt.binding(function() { return SettingsManager.dockPreviewCardHeight + "px" })
                                item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                                item.tileEnabled = Qt.binding(function() { return SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled })
                                item.sliderValue = Qt.binding(function() { return (SettingsManager.dockPreviewCardHeight - 100) / (220 - 100) * 100 })
                                item.onMovedFn = function(v) { SettingsManager.dockPreviewCardHeight = Math.round(100 + (v / 100) * (220 - 100)) }
                                item.onReleasedFn = function(v) { SettingsManager.dockPreviewCardHeight = Math.round(100 + (v / 100) * (220 - 100)) }
                            }
                        }
                    }

                    // شفافية بطاقة المعاينة
                    Loader {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 70
                        sourceComponent: sliderTileComp
                        onLoaded: {
                            item.wide = true
                            item.title = Qt.binding(function() { return Translations.t("dock_preview_opacity") })
                            item.icon = "opacity"
                            item.valueText = Qt.binding(function() { return Math.round(SettingsManager.dockPreviewOpacity * 100) + "%" })
                            item.accentColor = Qt.binding(function() { return Theme.m3_tertiary })
                            item.from = 50
                            item.to = 100
                            item.tileEnabled = Qt.binding(function() { return SettingsManager.dockPreviewEnabled && SettingsManager.dockEnabled })
                            item.sliderValue = Qt.binding(function() { return SettingsManager.dockPreviewOpacity * 100 })
                            item.onMovedFn = function(v) { SettingsManager.dockPreviewOpacity = v / 100 }
                            item.onReleasedFn = function(v) { SettingsManager.dockPreviewOpacity = v / 100 }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }
}