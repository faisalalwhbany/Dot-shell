// components/Settings/StatusBarSettings.qml — Material 3 Expressive
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules

ContentCard {
    id: root

    property bool isCompactWidth: width < 460

    readonly property string activeStyleId: SettingsManager.statusBarIconStyle ?? StatusBarIconStyles.defaultStyleId
    readonly property string activePackId:  SettingsManager.statusBarIconPack  ?? StatusBarIconStyles.defaultIconPack
    readonly property var    activePreset:  StatusBarIconStyles.getPreset(root.activeStyleId)

    readonly property var toggleModel: [
        {
            key:         "statusBarShowMetrics",
            title:       qsTr("إظهار النسب المئوية"),
            description: qsTr("عرض الأرقام بجانب أيقونات البطارية والصوت والسطوع"),
            icon:        "percent"
        },
        {
            key:         "statusBarShowNetwork",
            title:       qsTr("أيقونة الشبكة"),
            description: qsTr("إظهار حالة الواي فاي أو الإيثرنت"),
            icon:        "wifi"
        },
        {
            key:         "statusBarShowBluetooth",
            title:       qsTr("أيقونة البلوتوث"),
            description: qsTr("إظهار حالة البلوتوث والأجهزة المتصلة"),
            icon:        "bluetooth"
        },
        {
            key:         "statusBarShowBattery",
            title:       qsTr("مؤشر البطارية"),
            description: qsTr("عرض مستوى الشحن وحالة البطارية"),
            icon:        "battery_5_bar"
        },
        {
            key:         "statusBarShowVolume",
            title:       qsTr("مؤشر الصوت"),
            description: qsTr("التحكم بالصوت والكتم عبر النقر وعجلة الفأرة"),
            icon:        "volume_up"
        },
        {
            key:         "statusBarShowBrightness",
            title:       qsTr("مؤشر السطوع"),
            description: qsTr("عرض مستوى سطوع الشاشة والتحكم به"),
            icon:        "brightness_high"
        }
    ]

    readonly property var sliderModel: [
        {
            id:       "opacity",
            label:    qsTr("شفافية الخلفية"),
            icon:     "opacity",
            unit:     "%",
            minV:     0,
            maxV:     100,
            getVal:   function() { return Math.round((SettingsManager.statusBarBgOpacity ?? 0.92) * 100) },
            setVal:   function(v) { SettingsManager.statusBarBgOpacity = v / 100 }
        },
        {
            id:       "radius",
            label:    qsTr("استدارة الحواف"),
            icon:     "rounded_corner",
            unit:     "px",
            minV:     0,
            maxV:     24,
            getVal:   function() { return SettingsManager.statusBarRadius ?? 18 },
            setVal:   function(v) { SettingsManager.statusBarRadius = v }
        },
        {
            id:       "iconSize",
            label:    qsTr("حجم الأيقونات"),
            icon:     "photo_size_select_large",
            unit:     "px",
            minV:     12,
            maxV:     22,
            getVal:   function() { return SettingsManager.statusBarIconSize ?? 16 },
            setVal:   function(v) { SettingsManager.statusBarIconSize = v }
        }
    ]

    cardTitle:      qsTr("شريط الحالة وتصميم الأيقونات")
    cardSubtitle:   qsTr("التحكم في شكل الأيقونات ونمط الحاويات والعناصر الظاهرة")
    cardIcon:       "palette"
    cardBadge:      root.activePreset.nameAr
    accentColor:    Theme.m3_primary
    collapsible:    true
    contentSpacing: 12

    // ── قالب عنوان القسم (M3E Section Header) ──
    Component {
        id: sectionHeaderComp

        RowLayout {
            property string title: ""
            property string icon:  "tune"
            property string badge: ""

            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.topMargin: 2
            spacing: 8

            Rectangle {
                width: 24; height: 24; radius: 8
                color: Qt.alpha(Theme.m3_primary, 0.14)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: parent.parent.icon
                    size: 14
                    iconWeight: 600
                    color: Theme.m3_primary
                }
            }

            Text {
                text: parent.title
                font.pixelSize: 12
                font.weight: Font.Black
                color: Theme.m3_onSurface
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Rectangle {
                visible: parent.badge.length > 0
                height: 20
                implicitWidth: badgeLbl.implicitWidth + 14
                radius: 10
                color: Qt.alpha(Theme.m3_secondaryContainer, 0.8)
                Text {
                    id: badgeLbl
                    anchors.centerIn: parent
                    text: parent.parent.badge
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Theme.m3_onSecondaryContainer
                }
            }
        }
    }

    // ─── 1) معاينة حية لشريط الحالة (M3E Hero Preview) ───
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 104
        radius: 24
        clip: true

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.45) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.32) }
        }
        border.color: Qt.alpha(Theme.m3_primary, 0.24)
        border.width: 1

        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 6

            Rectangle {
                height: 18
                implicitWidth: liveRow.implicitWidth + 12
                radius: 9
                color: Qt.alpha(Theme.m3_surface, 0.72)

                RowLayout {
                    id: liveRow
                    anchors.centerIn: parent
                    spacing: 4
                    Rectangle {
                        width: 6; height: 6; radius: 3
                        color: Theme.m3_primary
                    }
                    Text {
                        text: qsTr("معاينة حية")
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.activePreset.nameAr
                font.pixelSize: 10
                font.weight: Font.Bold
                color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.85)
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            width: Math.min(parent.width - 24, statusPreviewRow.implicitWidth + 24)
            height: Math.max(34, root.activePreset.metricHeight + 12)
            radius: Math.min(SettingsManager.statusBarRadius ?? 18, height / 2)
            color: {
                const c = Theme.m3_surfaceContainerLow
                return Qt.rgba(c.r, c.g, c.b, SettingsManager.statusBarBgOpacity ?? 0.92)
            }
            border.color: Qt.alpha(Theme.m3_primary, 0.36)
            border.width: 1.2

            Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
            Behavior on color  { ColorAnimation  { duration: 160; easing.type: Easing.OutCubic } }

            RowLayout {
                id: statusPreviewRow
                anchors.centerIn: parent
                spacing: root.activePreset.rowSpacing

                Repeater {
                    model: [
                        { glyph: "wifi",                on: true, onColor: Theme.m3_primary,   visible: SettingsManager.statusBarShowNetwork   ?? true },
                        { glyph: "bluetooth_connected", on: true, onColor: Theme.m3_primary,   visible: SettingsManager.statusBarShowBluetooth ?? true },
                        { glyph: "bedtime",             on: true, onColor: Theme.m3_secondary, visible: true }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        visible: modelData.visible
                        Layout.preferredWidth: root.activePreset.chipWidth
                        Layout.preferredHeight: root.activePreset.chipHeight
                        radius: root.activePreset.chipRadius
                        border.width: root.activePreset.chipBorderWidth
                        border.color: StatusBarIconStyles.resolveChipBorder(
                            root.activePreset, modelData.on, modelData.onColor, Theme.m3_outlineVariant
                        )
                        color: StatusBarIconStyles.resolveChipBg(
                            root.activePreset, modelData.on, modelData.onColor, false, Theme.m3_onSurfaceVariant
                        )

                        MaterialSymbol {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: root.activePreset.showAccentBar ? -1 : 0
                            icon: modelData.glyph
                            size: root.activePreset.iconSize
                            iconWeight: root.activePreset.iconWeight
                            filled: StatusBarIconStyles.resolveFilled(root.activePreset, modelData.on)
                            color: StatusBarIconStyles.resolveChipIconColor(
                                root.activePreset, modelData.on, modelData.onColor,
                                Theme.m3_onSurface, Theme.m3_onSurfaceVariant,
                                Theme.m3_onPrimary, false
                            )
                        }

                        Rectangle {
                            visible: root.activePreset.showAccentBar && modelData.on
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 1
                            width: 10; height: 2; radius: 1
                            color: modelData.onColor
                        }
                    }
                }

                Rectangle {
                    visible: root.activePreset.dividerStyle !== "none"
                    Layout.preferredWidth: root.activePreset.dividerStyle === "dot" ? root.activePreset.dividerHeight : 1
                    Layout.preferredHeight: root.activePreset.dividerHeight
                    Layout.leftMargin: 2; Layout.rightMargin: 2
                    radius: root.activePreset.dividerStyle === "dot" ? root.activePreset.dividerHeight / 2 : 0
                    color: Qt.alpha(Theme.m3_outlineVariant ?? Theme.m3_onSurface, root.activePreset.dividerOpacity)
                }

                Repeater {
                    model: [
                        { icon: "battery_5_bar",   val: "84%", tint: "#5FD068",        visible: SettingsManager.statusBarShowBattery    ?? true },
                        { icon: "volume_up",       val: "65%", tint: Theme.m3_primary, visible: SettingsManager.statusBarShowVolume     ?? true },
                        { icon: "brightness_high", val: "72%", tint: Theme.m3_primary, visible: SettingsManager.statusBarShowBrightness ?? true }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property color effTint: StatusBarIconStyles.resolveMetricTint(
                            root.activePreset, modelData.tint, Theme.m3_onSurface, false
                        )
                        visible: modelData.visible
                        Layout.preferredWidth: _stMRow.implicitWidth + (root.activePreset.metricBgOpacity > 0 || root.activePreset.metricBorderWidth > 0 ? root.activePreset.metricPaddingH : 4)
                        Layout.preferredHeight: root.activePreset.metricHeight
                        radius: root.activePreset.metricRadius
                        border.width: root.activePreset.metricBorderWidth
                        border.color: StatusBarIconStyles.resolveMetricBorder(root.activePreset, effTint)
                        color: StatusBarIconStyles.resolveMetricBg(root.activePreset, effTint, false)

                        RowLayout {
                            id: _stMRow
                            anchors.centerIn: parent
                            spacing: root.activePreset.metricSpacing

                            MaterialSymbol {
                                icon: modelData.icon
                                size: root.activePreset.iconSize
                                iconWeight: root.activePreset.iconWeight
                                filled: StatusBarIconStyles.resolveFilled(root.activePreset, true)
                                color: effTint
                            }
                            Text {
                                visible: SettingsManager.statusBarShowMetrics ?? true
                                text: modelData.val
                                font.pixelSize: root.activePreset.fontSize
                                font.weight: root.activePreset.fontWeight
                                color: Theme.m3_onSurface
                            }
                        }
                    }
                }
            }
        }
    }

    // ─── 2) اختيار شكل الأيقونات عبر VerticalOptions ───
    VerticalOptions {
        title:   qsTr("شكل الأيقونات")
        icon:    "󰀻"
        options: StatusBarIconStyles.iconPacks.map(p => p.nameAr)
        values:  StatusBarIconStyles.iconPacks.map(p => p.id)
        icons:   StatusBarIconStyles.iconPacks.map(p => p.previewIcon)
        current: root.activePackId
        onPicked: function(v) {
            SettingsManager.statusBarIconPack = v
        }
    }

    // ─── 3) معرض اختيار تصميم الحاويات ───
    Loader {
        Layout.fillWidth: true
        sourceComponent: sectionHeaderComp
        onLoaded: {
            item.title = Qt.binding(() => qsTr("تصميم الحاويات"))
            item.icon  = "dashboard_customize"
            item.badge = Qt.binding(() => root.activePreset.nameAr)
        }
    }

    GridLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        columns: root.isCompactWidth ? 1 : 2
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
            model: StatusBarIconStyles.presets

            delegate: Rectangle {
                id: styleCard
                required property var modelData
                readonly property bool selected: root.activeStyleId === modelData.id

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 92
                radius: styleMouse.containsPress ? 14 : (selected ? 22 : 16)
                color: selected
                       ? Theme.m3_primaryContainer
                       : (styleMouse.containsMouse
                          ? Theme.m3_surfaceContainerHighest
                          : Theme.m3_surfaceContainerHigh)
                border.color: selected
                              ? Qt.alpha(Theme.m3_primary, 0.55)
                              : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                border.width: selected ? 1.5 : 1
                scale: styleMouse.containsPress ? 0.975 : 1.0

                Behavior on color        { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on border.color { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on radius       { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
                Behavior on scale        { SpringAnimation { spring: 5.0; damping: 0.4; epsilon: 0.001 } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: modelData.nameAr
                            font.pixelSize: 12
                            font.weight: selected ? Font.Black : Font.Bold
                            color: selected ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            visible: selected
                            width: 20; height: 20; radius: 10
                            color: Theme.m3_primary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "check"
                                size: 13; iconWeight: 700
                                color: Theme.m3_onPrimary
                            }
                        }
                    }

                    RowLayout {
                        spacing: modelData.rowSpacing

                        Rectangle {
                            width: modelData.chipWidth
                            height: modelData.chipHeight
                            radius: modelData.chipRadius
                            border.width: modelData.chipBorderWidth
                            border.color: StatusBarIconStyles.resolveChipBorder(
                                modelData, true, Theme.m3_primary, Theme.m3_outlineVariant
                            )
                            color: StatusBarIconStyles.resolveChipBg(
                                modelData, true, Theme.m3_primary, false, Theme.m3_onSurfaceVariant
                            )
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "wifi"
                                size: modelData.iconSize - 1
                                iconWeight: modelData.iconWeight
                                filled: StatusBarIconStyles.resolveFilled(modelData, true)
                                color: StatusBarIconStyles.resolveChipIconColor(
                                    modelData, true, Theme.m3_primary,
                                    Theme.m3_onSurface, Theme.m3_onSurfaceVariant,
                                    Theme.m3_onPrimary, false
                                )
                            }
                            Rectangle {
                                visible: modelData.showAccentBar
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 1
                                width: 9; height: 2; radius: 1
                                color: Theme.m3_primary
                            }
                        }

                        Rectangle {
                            readonly property color mTint: StatusBarIconStyles.resolveMetricTint(
                                modelData, Theme.m3_primary, Theme.m3_onSurface, false
                            )
                            implicitWidth: _miniMet.implicitWidth + 10
                            height: modelData.metricHeight
                            radius: modelData.metricRadius
                            border.width: modelData.metricBorderWidth
                            border.color: StatusBarIconStyles.resolveMetricBorder(modelData, mTint)
                            color: StatusBarIconStyles.resolveMetricBg(modelData, mTint, false)

                            RowLayout {
                                id: _miniMet
                                anchors.centerIn: parent
                                spacing: modelData.metricSpacing
                                MaterialSymbol {
                                    icon: "volume_up"
                                    size: modelData.iconSize - 1
                                    iconWeight: modelData.iconWeight
                                    filled: StatusBarIconStyles.resolveFilled(modelData, true)
                                    color: parent.parent.mTint
                                }
                                Text {
                                    text: "70%"
                                    font.pixelSize: modelData.fontSize
                                    font.weight: modelData.fontWeight
                                    color: Theme.m3_onSurface
                                }
                            }
                        }
                    }

                    Text {
                        text: modelData.descriptionAr
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: selected ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.85) : Theme.m3_onSurfaceVariant
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: styleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsManager.statusBarIconStyle = modelData.id
                }
            }
        }
    }

    // ─── 4) مفاتيح العناصر الظاهرة عبر SegmentedList ───
    Loader {
        Layout.fillWidth: true
        sourceComponent: sectionHeaderComp
        onLoaded: {
            item.title = Qt.binding(() => qsTr("العناصر الظاهرة"))
            item.icon  = "visibility"
            item.badge = Qt.binding(() => root.toggleModel.length + "")
        }
    }

    SegmentedList {
        id: togglesList
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        Layout.preferredHeight: count * itemHeight + Math.max(0, count - 1) * spacing

        model: root.toggleModel
        itemHeight: 66
        outerRadius: 20
        innerRadius: 4
        hoverInner: 12
        pressedOuter: 18
        pressedInner: 14
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds

        onItemClicked: function(index, itemData) {
            if (!itemData) return
            const cur = Boolean(SettingsManager[itemData.key] ?? true)
            SettingsManager[itemData.key] = !cur
        }

        itemContent: Component {
            Item {
                property var  itemData
                property bool isHovered: false

                readonly property bool isChecked: itemData ? Boolean(SettingsManager[itemData.key] ?? true) : false

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    spacing: 12

                    Rectangle {
                        width: 36; height: 36
                        radius: isChecked ? 18 : 12
                        color: isChecked
                               ? Qt.alpha(Theme.m3_primary, 0.16)
                               : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)

                        Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
                        Behavior on color  { ColorAnimation  { duration: 150 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: itemData ? itemData.icon : "tune"
                            size: 18
                            iconWeight: isChecked ? 600 : 400
                            filled: isChecked
                            color: isChecked ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: itemData ? itemData.title : ""
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: itemData ? itemData.description : ""
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        width: 46; height: 26; radius: 13
                        color: isChecked ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                        border.color: isChecked ? Theme.m3_primary : Theme.m3_outline
                        border.width: isChecked ? 0 : 1.5

                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: isChecked ? 20 : 14
                            height: width
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: isChecked ? (parent.width - width - 3) : 5
                            color: isChecked ? Theme.m3_onPrimary : Theme.m3_outline

                            Behavior on x     { SpringAnimation { spring: 5.0; damping: 0.45; epsilon: 0.1 } }
                            Behavior on width { SpringAnimation { spring: 5.0; damping: 0.45; epsilon: 0.1 } }
                            Behavior on color { ColorAnimation  { duration: 150 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: isChecked
                                icon: "check"
                                size: 12
                                iconWeight: 700
                                color: Theme.m3_primary
                            }
                        }
                    }
                }
            }
        }
    }

    // ─── 5) منزلقات الشفافية والاستدارة والحجم عبر SegmentedList ───
    Loader {
        Layout.fillWidth: true
        sourceComponent: sectionHeaderComp
        onLoaded: {
            item.title = Qt.binding(() => qsTr("القياسات والشفافية"))
            item.icon  = "tune"
            item.badge = ""
        }
    }

    SegmentedList {
        id: slidersList
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        Layout.preferredHeight: count * itemHeight + Math.max(0, count - 1) * spacing

        model: root.sliderModel
        itemHeight: 80
        outerRadius: 20
        innerRadius: 6
        spacing: 3
        interactive: false
        boundsBehavior: Flickable.StopAtBounds

        itemContent: Component {
            Item {
                id: sliderRow
                property var itemData

                readonly property real curV: itemData ? itemData.getVal() : 0
                readonly property real minV: itemData ? itemData.minV : 0
                readonly property real maxV: itemData ? itemData.maxV : 100

                function _map(p) {
                    return Math.round(minV + (p / 100) * (maxV - minV))
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    anchors.topMargin: 10; anchors.bottomMargin: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MaterialSymbol {
                            icon: itemData ? itemData.icon : "tune"
                            size: 16
                            color: Theme.m3_primary
                        }

                        Text {
                            text: itemData ? itemData.label : ""
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            height: 22
                            implicitWidth: valTxt.implicitWidth + 14
                            radius: 11
                            color: Qt.alpha(Theme.m3_primary, 0.16)

                            Text {
                                id: valTxt
                                anchors.centerIn: parent
                                text: sliderRow.curV + (itemData ? itemData.unit : "")
                                font.pixelSize: 10
                                font.weight: Font.Black
                                color: Theme.m3_primary
                            }
                        }
                    }

                    StyleSlider {
                        size: "s"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        from: 0; to: 100; stepSize: 1
                        value: (sliderRow.maxV > sliderRow.minV)
                               ? ((sliderRow.curV - sliderRow.minV) / (sliderRow.maxV - sliderRow.minV) * 100)
                               : 0
                        showToolTip: false
                        scrollEnabled: false
                        onUserMoved:    function(v) { if (itemData) itemData.setVal(sliderRow._map(v)) }
                        onUserReleased: function(v) { if (itemData) itemData.setVal(sliderRow._map(v)) }
                    }
                }
            }
        }
    }
}