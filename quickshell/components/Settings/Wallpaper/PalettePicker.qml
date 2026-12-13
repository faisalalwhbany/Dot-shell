// PalettePicker.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: root
    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    implicitHeight: mainPaletteCol.implicitHeight + 24
    radius: 22
    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
    border.width: 1

    // ── اللون المخصص يدوياً ──
    property color _customColor:    Theme.m3_primary
    property bool  _hasCustomColor: false

    Component.onCompleted: {
        if (MaterialColors.savedCustomColor !== "") {
            const c = Qt.color(MaterialColors.savedCustomColor)
            if (c.valid) {
                root._customColor    = c
                root._hasCustomColor = true
            }
        }
    }

    // ── ألوان المعاينة ──
    readonly property var _previewColors: ({
        "":            Theme.m3_primary,
        "blackwhite":  MaterialColors.isDark ? "#c6c6c6" : "#1a1a1a",
        "blue":        MaterialColors.isDark ? "#9ecaff" : "#0062a1",
        "yellow":      MaterialColors.isDark ? "#ddc940" : "#695f00",
        "red":         MaterialColors.isDark ? "#ffb3ab" : "#9c0606",
        "purple":      MaterialColors.isDark ? "#d0bcff" : "#6750a4",
        "bluevariant": MaterialColors.isDark ? "#a8c8ff" : "#1a5ea8",
        "cyan":        MaterialColors.isDark ? "#52d7e7" : "#006874",
        "grey":        MaterialColors.isDark ? "#c5c6ca" : "#5d5e61",
        "green":       MaterialColors.isDark ? "#97d4a8" : "#1a6b3c",
        "greyvariant": MaterialColors.isDark ? "#a4c9dc" : "#4b5f6f",
        "orange":      MaterialColors.isDark ? "#ffb68e" : "#8c4000",
        "pink":        MaterialColors.isDark ? "#ffabde" : "#8e1572"
    })

    function getPreviewColor(id) {
        if (id === "custom") return root._customColor
        return root._previewColors[id] ?? Theme.m3_primary
    }

    readonly property string _currentLabel: {
        if (StaticPalettes.selectedPalette === "custom")
            return Translations.t("palette_custom")
        const found = StaticPalettes.paletteList.find(
            p => p.id === StaticPalettes.selectedPalette
        )
        return found ? found.label : Translations.t("palette_dynamic")
    }

    ColumnLayout {
        id: mainPaletteCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        spacing: 12

        // ══════════════════════════════════════
        // ── رأس القسم ──
        // ══════════════════════════════════════
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                width: 34; height: 34; radius: 11
                color: Theme.m3_secondaryContainer
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "palette"
                    size: 18
                    filled: true
                    color: Theme.m3_onSecondaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: Translations.t("palette_title")
                    font.pixelSize: 13
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }
                Text {
                    text: Translations.t("palette_desc")
                    font.pixelSize: 11
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // شارة اللوحة النشطة
            Rectangle {
                height: 24
                implicitWidth: badgeRow.implicitWidth + 16
                radius: 12
                color: Theme.m3_tertiaryContainer
                border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                border.width: 1

                RowLayout {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        width: 8; height: 8; radius: 4
                        color: root.getPreviewColor(StaticPalettes.selectedPalette)
                        border.color: Qt.rgba(1, 1, 1, 0.35)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }

                    Text {
                        id: _badgeText
                        text: root._currentLabel
                        font.pixelSize: 10
                        font.weight: Font.Black
                        color: Theme.m3_onTertiaryContainer
                    }
                }
            }
        }

        // ══════════════════════════════════════
        // ── شبكة دوائر الألوان ──
        // ══════════════════════════════════════
        Flow {
            id: _colorsFlow
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: StaticPalettes.paletteList
                delegate: Item {
                    id: _chipRoot
                    required property var modelData
                    required property int index

                    readonly property bool  selected: StaticPalettes.selectedPalette === modelData.id
                    readonly property color dotColor: root._previewColors[modelData.id] ?? Theme.m3_primary

                    width: 54; height: 68

                    Rectangle {
                        id: _chip
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        width: 52; height: 52
                        radius: _btn.containsPress ? 13 : (_chipRoot.selected ? 18 : 26)
                        scale: _btn.containsPress ? 0.88 : (_btn.containsMouse ? 1.06 : 1.0)

                        color: _chipRoot.selected
                            ? Theme.m3_primaryContainer
                            : (_btn.containsMouse
                                ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.92)
                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65))
                        border.color: _chipRoot.selected
                            ? Theme.m3_primary
                            : Qt.alpha(Theme.m3_outlineVariant, 0.32)
                        border.width: _chipRoot.selected ? 2 : 1

                        Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                        Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                        Behavior on color        { ColorAnimation  { duration: 180 } }
                        Behavior on border.color { ColorAnimation  { duration: 180 } }

                        Rectangle {
                            id: _colorDot
                            anchors.centerIn: parent
                            width: _chipRoot.selected ? 28 : 32
                            height: width; radius: width / 2
                            color: _chipRoot.dotColor
                            border.color: Qt.rgba(1, 1, 1, 0.25)
                            border.width: 1
                            Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation  { duration: 250 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: _chipRoot.selected
                                icon: "check"
                                size: 16
                                iconWeight: 700
                                color: "white"
                            }

                            // حلقة دوارة للوضع التلقائي (Dynamic)
                            Rectangle {
                                visible: _chipRoot.modelData.id === ""
                                anchors.centerIn: parent
                                width: parent.width + 6
                                height: width; radius: width / 2
                                color: "transparent"
                                border.width: 2
                                border.color: Qt.alpha(_chipRoot.dotColor, 0.55)
                                RotationAnimator on rotation {
                                    running: _chipRoot.modelData.id === "" && _chipRoot.selected
                                    from: 0; to: 360; duration: 3200
                                    loops: Animation.Infinite
                                }
                            }
                        }

                        MouseArea {
                            id: _btn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: StaticPalettes.selectedPalette = _chipRoot.modelData.id
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        text: _chipRoot.modelData.label
                        font.pixelSize: 10
                        font.weight: _chipRoot.selected ? Font.Black : Font.DemiBold
                        color: _chipRoot.selected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        elide: Text.ElideRight
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            // ── زر اللون المخصص (Custom Color Chip) ──
            Item {
                id: _customChip
                readonly property bool selected: StaticPalettes.selectedPalette === "custom"
                width: 54; height: 68

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    width: 52; height: 52
                    radius: _customMouse.containsPress ? 13 : (_customChip.selected ? 18 : 26)
                    scale: _customMouse.containsPress ? 0.88 : (_customMouse.containsMouse ? 1.06 : 1.0)

                    color: _customChip.selected
                        ? Theme.m3_primaryContainer
                        : (_customMouse.containsMouse
                            ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.92)
                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65))
                    border.color: _customChip.selected
                        ? Theme.m3_primary
                        : Qt.alpha(Theme.m3_outlineVariant, 0.32)
                    border.width: _customChip.selected ? 2 : 1

                    Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    Behavior on color        { ColorAnimation  { duration: 180 } }
                    Behavior on border.color { ColorAnimation  { duration: 180 } }

                    Item {
                        anchors.centerIn: parent
                        width: _customChip.selected ? 28 : 32
                        height: width
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            visible: !root._hasCustomColor
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.00; color: "#ff3b30" }
                                GradientStop { position: 0.25; color: "#ffcc00" }
                                GradientStop { position: 0.50; color: "#34c759" }
                                GradientStop { position: 0.75; color: "#007aff" }
                                GradientStop { position: 1.00; color: "#af52de" }
                            }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "colorize"
                                size: 15
                                color: "white"
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            visible: root._hasCustomColor
                            color: root._customColor
                            border.color: Qt.rgba(1, 1, 1, 0.25)
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: 250 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: _customChip.selected ? "check" : "colorize"
                                size: 15
                                iconWeight: 700
                                color: "white"
                            }
                        }
                    }

                    MouseArea {
                        id: _customMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: _colorPicker.openWith(root._customColor)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    text: Translations.t("palette_custom")
                    font.pixelSize: 10
                    font.weight: _customChip.selected ? Font.Black : Font.DemiBold
                    color: _customChip.selected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── ColorPickerPopup ──
    // ══════════════════════════════════════
    ColorPickerPopup {
        id: _colorPicker

        onAccepted: (pickedColor) => {
            root._customColor    = pickedColor
            root._hasCustomColor = true
            MaterialColors.setCustomColor(pickedColor)
            StaticPalettes.selectedPalette = "custom"
        }

        onCancelled: {}
    }
}