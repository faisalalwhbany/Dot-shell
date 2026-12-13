// components/Settings/DesktopIconsConfig.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules
import qs.modules.RoundedPolygon
import "../../modules/RoundedPolygon/material-shapes.js" as MaterialShapes
import "../../modules/RoundedPolygon/PolygonShapes.js" as PolygonShapes
import qs.components.desktop

ContentCard {
    id: root
    cardTitle: Translations.t("desktopsectionicons")
    cardSubtitle: Translations.t("desktopiconsvisibledesc")
    cardIcon: "apps"
    cardBadge: SettingsManager.desktopIconsVisible ? "ON" : "OFF"
    elevated: true
    accentColor: SettingsManager.desktopIconsVisible ? Theme.m3_primary : Theme.m3_outline
    contentSpacing: 12

    readonly property var iconShapes: [
        "circle","square","slanted","arch","fan","arrow","semiCircle","oval","pill",
        "triangle","diamond","hexagon","heptagon","octagon","nonagon","decagon",
        "clamShell","pentagon","gem","sunny","verySunny","cookie4Sided","cookie6Sided",
        "cookie7Sided","cookie9Sided","cookie12Sided","ghostish","clover4Leaf",
        "clover8Leaf","burst","softBurst","boom","softBoom","flower","puffy",
        "puffyDiamond","pixelCircle","pixelTriangle","bun","heart"
    ]

    readonly property var maskColorModes: [
        { key: "icon",  icon: "auto_awesome", label: Translations.t("desktopiconsmaskcoloricon") },
        { key: "theme", icon: "palette",      label: Translations.t("desktopiconsmaskcolortheme") }
    ]

    readonly property var tintModes: [
        { key: "theme",  icon: "contrast",   label: Translations.t("desktopiconstintmodetheme") },
        { key: "custom", icon: "colorize",   label: Translations.t("desktopiconstintmodecustom") }
    ]

    readonly property var tintPresetColors: [
        "#ffffff", "#000000", "#f44336", "#ff9800", "#ffeb3b",
        "#4caf50", "#2196f3", "#3f51b5", "#9c27b0", "#e91e63"
    ]

    function getPolygon(shapeName) {
        return IconShapeRegistry.getPolygon(shapeName)
    }

    function resolvedTintColor() {
        return SettingsManager.desktopIconTintMode === "theme"
            ? Theme.m3_primary
            : Qt.color(SettingsManager.desktopIconTintColor)
    }

    // ═══════════════════════════════════════════════════════════
    // 1. استوديو المعاينة الحية للأيقونات (Live Icon Studio)
    // ═══════════════════════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        height: 112
        radius: 22
        clip: true
        opacity: SettingsManager.desktopIconsVisible ? 1.0 : 0.42
        Behavior on opacity { NumberAnimation { duration: 240 } }

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.48) }
            GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.34) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.48) }
        }
        border.color: Qt.alpha(Theme.m3_primary, 0.28)
        border.width: 1

        // هالات ضوئية ناعمة
        Rectangle {
            width: 130; height: 130; radius: 65
            x: 16; y: -30
            color: Qt.alpha(Theme.m3_primary, 0.24)
        }
        Rectangle {
            width: 120; height: 120; radius: 60
            anchors.right: parent.right; anchors.rightMargin: 24; y: 20
            color: Qt.alpha(Theme.m3_tertiary, 0.24)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    spacing: 6
                    MaterialSymbol {
                        icon: "visibility"
                        size: 16
                        filled: true
                        color: Theme.m3_primary
                    }
                    Text {
                        text: Translations.t("desktopiconstintpreview")
                        font.pixelSize: 13
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                    }
                }

                // شارات الحالة الحية للقناع والتلوين
                RowLayout {
                    spacing: 6

                    Rectangle {
                        height: 22
                        implicitWidth: shapeBadgeTxt.implicitWidth + 12
                        radius: 11
                        color: SettingsManager.desktopIconMaskEnabled
                               ? Theme.m3_primaryContainer
                               : Qt.alpha(Theme.m3_onSurface, 0.08)

                        Text {
                            id: shapeBadgeTxt
                            anchors.centerIn: parent
                            text: SettingsManager.desktopIconMaskEnabled
                                  ? SettingsManager.desktopIconShape
                                  : "No Mask"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: SettingsManager.desktopIconMaskEnabled
                                   ? Theme.m3_onPrimaryContainer
                                   : Theme.m3_onSurfaceVariant
                        }
                    }

                    Rectangle {
                        visible: SettingsManager.desktopIconTintEnabled
                        height: 22
                        implicitWidth: tintBadgeTxt.implicitWidth + 12
                        radius: 11
                        color: Theme.m3_secondaryContainer

                        Text {
                            id: tintBadgeTxt
                            anchors.centerIn: parent
                            text: Math.round((SettingsManager.desktopIconTintAmount || 0) * 100) + "% Tint"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.m3_onSecondaryContainer
                        }
                    }
                }
            }

            // صف أيقونات حية متعددة للمعاينة الواقعية
            RowLayout {
                spacing: 12

                Repeater {
                    model: [
                        "image://icon/folder",
                        "image://icon/utilities-terminal",
                        "image://icon/web-browser"
                    ]
                    delegate: Rectangle {
                        required property string modelData
                        width: 62; height: 62; radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.72)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: 1

                        AdaptiveIcon {
                            anchors.centerIn: parent
                            size: 46
                            maskShape: SettingsManager.desktopIconShape
                            maskEnabled: SettingsManager.desktopIconMaskEnabled
                            showBackground: true
                            backgroundColor: Theme.m3_surfaceContainerHigh
                            iconTintEnabled: SettingsManager.desktopIconTintEnabled
                            iconTintColor: root.resolvedTintColor()
                            iconTintAmount: SettingsManager.desktopIconTintAmount
                            iconItem: Image {
                                source: modelData
                                mipmap: true
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════════════
    // 2. التفعيل الأساسي
    // ═══════════════════════════════════════════════════════════
    SwitchOption {
        title:       Translations.t("desktopiconsvisible")
        description: Translations.t("desktopiconsvisibledesc")
        icon: "󰀻"
        checked: SettingsManager.desktopIconsVisible
        onToggled: (v) => SettingsManager.desktopIconsVisible = v
    }

    // ═══════════════════════════════════════════════════════════
    // 3. بطاقة تخصيص شكل القناع (Icon Mask & Shape Gallery)
    // ═══════════════════════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        implicitHeight: maskSectionCol.implicitHeight + 24
        radius: 22
        opacity: SettingsManager.desktopIconsVisible ? 1.0 : 0.38
        enabled: SettingsManager.desktopIconsVisible
        Behavior on opacity { NumberAnimation { duration: 240 } }

        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.44)
        border.color: SettingsManager.desktopIconMaskEnabled
                      ? Qt.alpha(Theme.m3_primary, 0.28)
                      : Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        ColumnLayout {
            id: maskSectionCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 12

            SwitchOption {
                title:       Translations.t("desktopiconsmaskenabled")
                description: Translations.t("desktopiconsmaskenableddesc")
                icon: "󰗐"
                checked: SettingsManager.desktopIconMaskEnabled
                onToggled: (v) => SettingsManager.desktopIconMaskEnabled = v
            }

            // محتوى خيارات القناع
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12
                opacity: SettingsManager.desktopIconMaskEnabled ? 1.0 : 0.38
                enabled: SettingsManager.desktopIconMaskEnabled
                Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }

                // عنوان معرض الأشكال + شارة الشكل المختار
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    MaterialSymbol {
                        icon: "shapes"
                        size: 17
                        filled: true
                        color: Theme.m3_primary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Translations.t("desktopiconsshape")
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }

                    Rectangle {
                        height: 22
                        implicitWidth: activeShapeName.implicitWidth + 12
                        radius: 11
                        color: Qt.alpha(Theme.m3_primary, 0.14)
                        Text {
                            id: activeShapeName
                            anchors.centerIn: parent
                            text: SettingsManager.desktopIconShape
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: Theme.m3_primary
                        }
                    }
                }

                // شبكة الأشكال الهندسية الـ 40
                Flow {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    Repeater {
                        model: root.iconShapes

                        delegate: Rectangle {
                            id: shapeDelegate
                            required property var modelData
                            readonly property bool isActive: SettingsManager.desktopIconShape === modelData

                            width: 48
                            height: 48
                            radius: shapeMouse.containsPress ? 11 : (isActive ? 18 : 14)

                            HoverHandler { id: shapeHover }

                            color: isActive
                                   ? Theme.m3_primaryContainer
                                   : (shapeHover.hovered ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)
                            border.width: isActive ? 2 : 1
                            border.color: isActive ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)

                            scale: shapeMouse.containsPress ? 0.92 : (shapeHover.hovered && !isActive ? 1.06 : 1.0)

                            Behavior on color        { ColorAnimation  { duration: 200 } }
                            Behavior on border.color { ColorAnimation  { duration: 200 } }
                            Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                            ShapeCanvas {
                                anchors.centerIn: parent
                                width: 26; height: 26
                                color: shapeDelegate.isActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                polygonIsNormalized: true
                                roundedPolygon: root.getPolygon(shapeDelegate.modelData)
                                layer.enabled: false
                                animation: null

                                Behavior on color { ColorAnimation { duration: 200 } }
                            }

                            MouseArea {
                                id: shapeMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Qt.callLater(function() {
                                        SettingsManager.desktopIconShape = shapeDelegate.modelData
                                    })
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                }

                // وضع ألوان القناع
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    MaterialSymbol {
                        icon: "format_color_fill"
                        size: 17
                        filled: true
                        color: Theme.m3_primary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Translations.t("desktopiconsmaskcolormode")
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    Repeater {
                        model: root.maskColorModes

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isActive: SettingsManager.desktopIconMaskColorMode === modelData.key

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 44
                            radius: maskChipMouse.containsPress ? 11 : 22
                            scale: maskChipMouse.containsPress ? 0.96 : 1.0

                            HoverHandler { id: maskColorHover }

                            color: isActive
                                   ? Theme.m3_primaryContainer
                                   : (maskColorHover.hovered ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainer)
                            border.width: isActive ? 1.5 : 1
                            border.color: isActive ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)

                            Behavior on color  { ColorAnimation  { duration: 180 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 7

                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 17
                                    filled: isActive
                                    color: isActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.weight: isActive ? Font.Black : Font.DemiBold
                                    color: isActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: maskChipMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsManager.desktopIconMaskColorMode = modelData.key
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════════════
    // 4. بطاقة تلوين الأيقونات (Icon Tint & Color Picker)
    // ═══════════════════════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        implicitHeight: tintSectionCol.implicitHeight + 24
        radius: 22
        opacity: SettingsManager.desktopIconsVisible ? 1.0 : 0.38
        enabled: SettingsManager.desktopIconsVisible
        Behavior on opacity { NumberAnimation { duration: 240 } }

        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.44)
        border.color: SettingsManager.desktopIconTintEnabled
                      ? Qt.alpha(Theme.m3_secondary, 0.28)
                      : Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        ColumnLayout {
            id: tintSectionCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 12

            SwitchOption {
                title:       Translations.t("desktopiconstintenabled")
                description: Translations.t("desktopiconstintenableddesc")
                icon: "󰃣"
                checked: SettingsManager.desktopIconTintEnabled
                onToggled: (v) => SettingsManager.desktopIconTintEnabled = v
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12
                opacity: SettingsManager.desktopIconTintEnabled ? 1.0 : 0.38
                enabled: SettingsManager.desktopIconTintEnabled
                Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    MaterialSymbol {
                        icon: "palette"
                        size: 17
                        filled: true
                        color: Theme.m3_secondary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Translations.t("desktopiconstintmode")
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    Repeater {
                        model: root.tintModes
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isActive: SettingsManager.desktopIconTintMode === modelData.key

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 44
                            radius: tintChipMouse.containsPress ? 11 : 22
                            scale: tintChipMouse.containsPress ? 0.96 : 1.0

                            HoverHandler { id: tintModeHover }

                            color: isActive
                                   ? Theme.m3_secondaryContainer
                                   : (tintModeHover.hovered ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainer)
                            border.width: isActive ? 1.5 : 1
                            border.color: isActive ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.35)

                            Behavior on color  { ColorAnimation  { duration: 180 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 7

                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 17
                                    filled: isActive
                                    color: isActive ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.weight: isActive ? Font.Black : Font.DemiBold
                                    color: isActive ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: tintChipMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsManager.desktopIconTintMode = modelData.key
                            }
                        }
                    }
                }

                // منتقي الألوان المخصص
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 10
                    visible: SettingsManager.desktopIconTintMode === "custom"

                    Flow {
                        Layout.fillWidth: true
                        spacing: 10

                        Repeater {
                            model: root.tintPresetColors
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool isActive: SettingsManager.desktopIconTintColor.toLowerCase() === modelData.toLowerCase()

                                width: 38; height: 38
                                radius: colorMouse.containsPress ? 10 : 19
                                color: modelData

                                HoverHandler { id: presetHover }

                                scale: colorMouse.containsPress ? 0.90 : (presetHover.hovered && !isActive ? 1.1 : 1.0)
                                border.width: isActive ? 3 : 1
                                border.color: isActive ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.45)

                                Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    visible: isActive
                                    anchors.centerIn: parent
                                    icon: "check"
                                    size: 16
                                    iconWeight: 700
                                    color: modelData === "#ffffff" || modelData === "#ffeb3b" ? "#000000" : "#ffffff"
                                }

                                MouseArea {
                                    id: colorMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: SettingsManager.desktopIconTintColor = modelData
                                }
                            }
                        }

                        // حقل إدخال Hex محسن
                        Rectangle {
                            width: 132; height: 38; radius: 19
                            color: Theme.m3_surfaceContainerHigh
                            border.width: hexInput.activeFocus ? 1.5 : 1
                            border.color: hexInput.activeFocus ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.4)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 8

                                Rectangle {
                                    width: 20; height: 20; radius: 10
                                    color: Qt.color(SettingsManager.desktopIconTintColor)
                                    border.width: 1
                                    border.color: Qt.alpha(Theme.m3_outline, 0.45)
                                }

                                TextInput {
                                    id: hexInput
                                    Layout.fillWidth: true
                                    text: SettingsManager.desktopIconTintColor
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    font.family: "monospace"
                                    color: Theme.m3_onSurface
                                    verticalAlignment: TextInput.AlignVCenter
                                    selectByMouse: true
                                    selectionColor: Theme.m3_secondary
                                    selectedTextColor: Theme.m3_onSecondary

                                    onEditingFinished: {
                                        const v = text.trim()
                                        if (/^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test(v))
                                            SettingsManager.desktopIconTintColor = v
                                        else
                                            text = SettingsManager.desktopIconTintColor
                                    }
                                }
                            }
                        }
                    }
                }

                // شريط السحب لشدة التلوين
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MaterialSymbol {
                            icon: "tonality"
                            size: 16
                            color: Theme.m3_secondary
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Translations.t("desktopiconstintamount")
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                        }

                        Rectangle {
                            height: 22; implicitWidth: tVal.implicitWidth + 12; radius: 11
                            color: Theme.m3_secondaryContainer
                            Text {
                                id: tVal; anchors.centerIn: parent
                                text: Math.round((SettingsManager.desktopIconTintAmount || 0) * 100) + "%"
                                font.pixelSize: 11; font.weight: Font.Black
                                color: Theme.m3_onSecondaryContainer
                            }
                        }
                    }

                    StyleSlider {
                        id: tintSlider
                        size: "s"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        from: 0; to: 100; stepSize: 1
                        value: Math.max(0, Math.min(100, Math.round((SettingsManager.desktopIconTintAmount || 0) * 100)))
                        showToolTip: false; iconText: "󰃣"; scrollEnabled: false
                        onUserMoved:    (v) => SettingsManager.desktopIconTintAmount = v / 100
                        onUserReleased: (v) => SettingsManager.desktopIconTintAmount = v / 100
                    }
                }
            }
        }
    }
}