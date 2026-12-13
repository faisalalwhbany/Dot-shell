// AppFolderCustomizeDialog.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes
import qs.modules
import qs.modules.RoundedPolygon
import qs.components.desktop.components

M3Popup {
    id: root

    required property var logic

    property string folderName: ""

    // ── حالة اللون ──
    // colorMode: none | auto | solid | gradient
    property string colorMode: "none"
    property real currentHue: 0.6
    property real currentHue2: 0.9

    // ── حالة المظهر الإضافية ──
    property string cornerStyle: "rounded"   // square / rounded / circle (قديم - للتوافق الرجعي)
    property string currentShape: "circle"   // اسم شكل من IconShapeRegistry.shapeGetters
    property real bgOpacity: 1.0
    property bool glowEnabled: false

    // ── حالة التخطيط ──
    property int currentColumns: 4
    property string currentIconScale: "m"    // s / m / l
    property string currentSortMode: "manual" // manual / name / dateAdded
    property string spacingMode: "normal"    // compact / normal / relaxed

    property int activeTab: 0 // 0 = المظهر، 1 = التخطيط والترتيب

    signal folderColorPicked(real hue)
    signal colorReset()
    signal gradientColorsPicked(real hue1, real hue2)
    signal cornerStylePicked(string styleKey)
    signal shapePicked(string shapeKey)
    signal bgOpacityPicked(real value)
    signal glowPicked(bool enabled)
    signal spacingModePicked(string mode)
    signal columnsPicked(int columns)
    signal iconScalePicked(string scaleKey)
    signal sortModePicked(string mode)
    signal resetAllRequested()

    width: 420
    readonly property real naturalHeight: mainColumn.implicitHeight + 16
    height: naturalHeight

    function _centerOnScreen() {
        if (!root.parent) return
        x = Math.max(12, (root.parent.width - width) / 2)
        y = Math.max(12, (root.parent.height - height) / 2)
    }

    function openFor(name, hue, columns, iconScale, sortMode, extra) {
        folderName = name
        const e = extra || {}

        colorMode = e.colorMode || (hue === -2 ? "auto" : (hue === -1 || hue === undefined ? "none" : "solid"))
        currentHue = (hue !== undefined && hue !== null && hue >= 0) ? hue : 0.6
        currentHue2 = e.colorHue2 !== undefined ? e.colorHue2 : 0.9

        cornerStyle = e.cornerStyle || "rounded"
        currentShape = (e.shape && e.shape.length > 0) ? e.shape
            : (cornerStyle === "square" ? "square" : (cornerStyle === "circle" ? "circle" : "square"))
        bgOpacity = e.bgOpacity !== undefined ? e.bgOpacity : 1.0
        glowEnabled = e.glowEnabled === true
        spacingMode = e.spacingMode || "normal"

        currentColumns = columns || 4
        currentIconScale = iconScale || "m"
        currentSortMode = sortMode || "manual"
        activeTab = 0

        _centerOnScreen()
        open()
        Qt.callLater(_centerOnScreen)
    }

    // ── لون المعاينة المصغّرة (يعكس كل التغييرات فوراً) ──
    readonly property color _previewColor: {
        if (colorMode === "auto") return Theme.m3_primary
        if (colorMode === "solid" || colorMode === "gradient") return Qt.hsla(currentHue, 0.55, 0.5, 1.0)
        return Theme.m3_surfaceContainerHigh
    }
    readonly property color _previewColor2: Qt.hsla(currentHue2, 0.55, 0.5, 1.0)

    readonly property var _hueOptions: [
        0.0, 0.08, 0.15, 0.33, 0.5, 0.6, 0.75, 0.9
    ]

    // ── كل الأشكال المتاحة من السجل المركزي ──
    readonly property var _shapeKeys: Object.keys(IconShapeRegistry.shapeGetters)

    contentItem: Column {
        id: mainColumn
        width: root.width
        topPadding: 16
        bottomPadding: 16
        spacing: 14

        onImplicitHeightChanged: root._centerOnScreen()

        // ── رأس النافذة: العنوان + زر إعادة الضبط ──
        RowLayout {
            width: parent.width
            Layout.leftMargin: 18
            Layout.rightMargin: 18

            Text {
                text: "تخصيص المجلد"
                color: Theme.m3_onSurface
                font.pixelSize: 17
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }

            Rectangle {
                width: 30; height: 30; radius: 15
                color: resetHover.hovered ? Qt.alpha(Theme.m3_error, 0.14) : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                HoverHandler { id: resetHover }
                Text { anchors.centerIn: parent; text: "↺"; color: Theme.m3_error; font.pixelSize: 16 }
                TapHandler { onTapped: root.resetAllRequested() }
            }
        }

        // ── معاينة مباشرة مصغّرة للمجلد (تعكس الشكل الفعلي عبر قناع) ──
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 84; height: 84
            opacity: root.bgOpacity

            Behavior on opacity { NumberAnimation { duration: 160 } }

            ShapeCanvas {
                id: previewShapeMask
                anchors.fill: parent
                color: "white"
                roundedPolygon: IconShapeRegistry.getPolygon(root.currentShape)
            }

            Rectangle {
                id: previewFill
                anchors.fill: parent
                gradient: root.colorMode === "gradient" ? previewGradient : null
                color: root.colorMode === "gradient" ? "transparent" : root._previewColor

                Behavior on color { ColorAnimation { duration: 160 } }

                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: previewShapeMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 0.05
                }

                Gradient {
                    id: previewGradient
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: root._previewColor }
                    GradientStop { position: 1.0; color: root._previewColor2 }
                }
            }

            // توهج دائم حول المعاينة إن كان مفعَّلاً (يتبع نفس شكل المجلد)
            Item {
                visible: root.glowEnabled
                anchors.fill: parent
                anchors.margins: -6
                z: -1

                ShapeCanvas {
                    id: previewGlowMask
                    anchors.fill: parent
                    color: "white"
                    roundedPolygon: IconShapeRegistry.getPolygon(root.currentShape)
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -3
                    color: "transparent"
                    border.width: 3
                    border.color: Qt.alpha(root._previewColor, 0.45)
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: previewGlowMask
                        maskThresholdMin: 0.35
                        maskSpreadAtMin: 0.12
                    }
                }
            }

            GridLayout {
                anchors.fill: parent
                anchors.margins: parent.width * 0.14
                columns: 2
                rowSpacing: parent.width * 0.07
                columnSpacing: parent.width * 0.07
                scale: previewFill.scale
                Repeater {
                    model: 4
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 3
                        color: Qt.alpha("white", 0.55)
                    }
                }
            }
        }

        // ── تبويبات: المظهر / التخطيط والترتيب ──
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Repeater {
                model: ["المظهر", "التخطيط والترتيب"]
                delegate: Rectangle {
                    id: tabBtn
                    required property string modelData
                    required property int index
                    width: 168; height: 36; radius: 12
                    color: root.activeTab === index ? Theme.m3_primary : Theme.m3_surfaceContainerHigh

                    Behavior on color { ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: tabBtn.modelData
                        color: root.activeTab === tabBtn.index ? Theme.m3_onPrimary : Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    TapHandler { onTapped: root.activeTab = tabBtn.index }
                }
            }
        }

        // ══════════════════════════════════════════════
        // ── تبويب المظهر ──
        // ══════════════════════════════════════════════
        Column {
            width: parent.width
            spacing: 16
            visible: root.activeTab === 0

            // نمط اللون
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18

                Text { text: "نمط لون المجلد"; color: Theme.m3_onSurfaceVariant; font.pixelSize: 12 }

                Row {
                    spacing: 8
                    Repeater {
                        model: [
                            { key: "none", label: "بلا لون" },
                            { key: "auto", label: "تلقائي" },
                            { key: "solid", label: "لون ثابت" },
                            { key: "gradient", label: "تدرّج" }
                        ]
                        delegate: Rectangle {
                            id: modeBtn
                            required property var modelData
                            width: 88; height: 32; radius: 11
                            color: root.colorMode === modelData.key ? Theme.m3_primary : Theme.m3_surfaceContainerHigh
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: modeBtn.modelData.label
                                color: root.colorMode === modeBtn.modelData.key ? Theme.m3_onPrimary : Theme.m3_onSurface
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            TapHandler {
                                onTapped: {
                                    root.colorMode = modeBtn.modelData.key
                                    if (modeBtn.modelData.key === "none") root.colorReset()
                                    else if (modeBtn.modelData.key === "auto") root.folderColorPicked(-2)
                                    else if (modeBtn.modelData.key === "solid") root.folderColorPicked(root.currentHue)
                                    else root.gradientColorsPicked(root.currentHue, root.currentHue2)
                                }
                            }
                        }
                    }
                }
            }

            // لوحة اختيار اللون الأول (تظهر لوضعي solid و gradient)
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18
                visible: root.colorMode === "solid" || root.colorMode === "gradient"

                Text {
                    text: root.colorMode === "gradient" ? "اللون الأول" : "اللون"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }

                Flow {
                    width: parent.width - 36
                    spacing: 8
                    Repeater {
                        model: root._hueOptions
                        delegate: Rectangle {
                            id: swatch1
                            required property real modelData
                            width: 30; height: 30; radius: 15
                            color: Qt.hsla(modelData, 0.55, 0.55, 1.0)
                            border.width: Math.abs(root.currentHue - modelData) < 0.001 ? 3 : 0
                            border.color: Theme.m3_onSurface
                            Behavior on border.width { NumberAnimation { duration: 100 } }

                            HoverHandler { id: h1 }
                            scale: h1.hovered ? 1.12 : 1.0
                            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutBack } }

                            TapHandler {
                                onTapped: {
                                    root.currentHue = swatch1.modelData
                                    if (root.colorMode === "gradient") root.gradientColorsPicked(root.currentHue, root.currentHue2)
                                    else root.folderColorPicked(root.currentHue)
                                }
                            }
                        }
                    }
                }
            }

            // لوحة اختيار اللون الثاني (تظهر فقط لوضع gradient)
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18
                visible: root.colorMode === "gradient"

                Text { text: "اللون الثاني"; color: Theme.m3_onSurfaceVariant; font.pixelSize: 12 }

                Flow {
                    width: parent.width - 36
                    spacing: 8
                    Repeater {
                        model: root._hueOptions
                        delegate: Rectangle {
                            id: swatch2
                            required property real modelData
                            width: 30; height: 30; radius: 15
                            color: Qt.hsla(modelData, 0.55, 0.55, 1.0)
                            border.width: Math.abs(root.currentHue2 - modelData) < 0.001 ? 3 : 0
                            border.color: Theme.m3_onSurface
                            Behavior on border.width { NumberAnimation { duration: 100 } }

                            HoverHandler { id: h2 }
                            scale: h2.hovered ? 1.12 : 1.0
                            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutBack } }

                            TapHandler {
                                onTapped: {
                                    root.currentHue2 = swatch2.modelData
                                    root.gradientColorsPicked(root.currentHue, root.currentHue2)
                                }
                            }
                        }
                    }
                }
            }

            M3MenuDivider { width: parent.width }

            // ── شكل المجلد: شبكة تعرض كل الأشكال المتاحة من IconShapeRegistry ──
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18

                Text { text: "شكل المجلد"; color: Theme.m3_onSurfaceVariant; font.pixelSize: 12 }

                Flow {
                    width: parent.width - 36
                    spacing: 8
                    Repeater {
                        model: root._shapeKeys
                        delegate: Rectangle {
                            id: shapeBtn
                            required property string modelData
                            width: 42; height: 42; radius: 12
                            color: root.currentShape === modelData ? Qt.alpha(Theme.m3_primary, 0.16) : Theme.m3_surfaceContainerHigh
                            border.width: root.currentShape === modelData ? 2 : 0
                            border.color: Theme.m3_primary
                            Behavior on color { ColorAnimation { duration: 120 } }

                            ShapeCanvas {
                                id: thumbMask
                                anchors.centerIn: parent
                                implicitWidth: 26; implicitHeight: 26
                                color: "white"
                                roundedPolygon: IconShapeRegistry.getPolygon(shapeBtn.modelData)
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 26; height: 26
                                color: root.currentShape === shapeBtn.modelData ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    maskEnabled: true
                                    maskSource: thumbMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 0.05
                                }
                            }

                            HoverHandler { id: shapeHover }
                            scale: shapeHover.hovered ? 1.08 : 1.0
                            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutBack } }

                            TapHandler {
                                onTapped: {
                                    root.currentShape = shapeBtn.modelData
                                    root.shapePicked(shapeBtn.modelData)
                                }
                            }
                        }
                    }
                }
            }

            M3MenuDivider { width: parent.width }

            // شفافية الخلفية
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18

                Text {
                    text: "شفافية الخلفية (" + Math.round(root.bgOpacity * 100) + "%)"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }

                StyleSlider {
                    size: "xs"
                    width: parent.width - 36
                    from: 0.35; to: 1.0
                    stepModeValue: root.bgOpacity
                    showToolTip: false
                    onUserMoved: (v) => {
                        root.bgOpacity = v
                        root.bgOpacityPicked(v)
                    }
                }
            }

            M3MenuDivider { width: parent.width }

            // توهّج دائم
            Row {
                width: parent.width - 36
                leftPadding: 18
                rightPadding: 18
                spacing: 10

                Text {
                    text: "توهّج دائم حول المجلد"
                    color: Theme.m3_onSurface
                    font.pixelSize: 13
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 70
                }

                M3MenuToggleItem {
                    width: 50
                    text: ""
                    isChecked: root.glowEnabled
                    onToggleRequested: {
                        root.glowEnabled = !root.glowEnabled
                        root.glowPicked(root.glowEnabled)
                    }
                }
            }
        }

        // ══════════════════════════════════════════════
        // ── تبويب التخطيط والترتيب ──
        // ══════════════════════════════════════════════
        Column {
            width: parent.width
            spacing: 16
            visible: root.activeTab === 1

            // عدد الأعمدة
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18

                Text {
                    text: "عدد أعمدة الشبكة (" + root.currentColumns + ")"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }

                Row {
                    spacing: 10
                    Repeater {
                        model: [2, 3, 4]
                        delegate: Rectangle {
                            id: colBtn
                            required property int modelData
                            width: 44; height: 34; radius: 12
                            color: root.currentColumns === modelData ? Theme.m3_primary : Theme.m3_surfaceContainerHigh
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: colBtn.modelData.toString()
                                color: root.currentColumns === colBtn.modelData ? Theme.m3_onPrimary : Theme.m3_onSurface
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }

                            TapHandler {
                                onTapped: {
                                    root.currentColumns = colBtn.modelData
                                    root.columnsPicked(colBtn.modelData)
                                }
                            }
                        }
                    }
                }
            }

            M3MenuDivider { width: parent.width }

            // حجم الأيقونات
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18

                Text { text: "حجم أيقونات التطبيقات"; color: Theme.m3_onSurfaceVariant; font.pixelSize: 12 }

                Row {
                    spacing: 10
                    Repeater {
                        model: [
                            { key: "s", label: "صغير" },
                            { key: "m", label: "متوسط" },
                            { key: "l", label: "كبير" }
                        ]
                        delegate: Rectangle {
                            id: scaleBtn
                            required property var modelData
                            width: 76; height: 34; radius: 12
                            color: root.currentIconScale === modelData.key ? Theme.m3_primary : Theme.m3_surfaceContainerHigh
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: scaleBtn.modelData.label
                                color: root.currentIconScale === scaleBtn.modelData.key ? Theme.m3_onPrimary : Theme.m3_onSurface
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            TapHandler {
                                onTapped: {
                                    root.currentIconScale = scaleBtn.modelData.key
                                    root.iconScalePicked(scaleBtn.modelData.key)
                                }
                            }
                        }
                    }
                }
            }

            M3MenuDivider { width: parent.width }

            // كثافة التباعد
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18

                Text { text: "كثافة تباعد الشبكة"; color: Theme.m3_onSurfaceVariant; font.pixelSize: 12 }

                Row {
                    spacing: 10
                    Repeater {
                        model: [
                            { key: "compact", label: "مضغوط" },
                            { key: "normal", label: "عادي" },
                            { key: "relaxed", label: "مريح" }
                        ]
                        delegate: Rectangle {
                            id: spaceBtn
                            required property var modelData
                            width: 76; height: 34; radius: 12
                            color: root.spacingMode === modelData.key ? Theme.m3_primary : Theme.m3_surfaceContainerHigh
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: spaceBtn.modelData.label
                                color: root.spacingMode === spaceBtn.modelData.key ? Theme.m3_onPrimary : Theme.m3_onSurface
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            TapHandler {
                                onTapped: {
                                    root.spacingMode = spaceBtn.modelData.key
                                    root.spacingModePicked(spaceBtn.modelData.key)
                                }
                            }
                        }
                    }
                }
            }

            M3MenuDivider { width: parent.width }

            // نمط الترتيب
            Column {
                width: parent.width
                spacing: 8
                leftPadding: 18
                rightPadding: 18
                bottomPadding: 4

                Text { text: "ترتيب التطبيقات داخل المجلد"; color: Theme.m3_onSurfaceVariant; font.pixelSize: 12 }

                Column {
                    width: parent.width - 36
                    spacing: 2

                    M3MenuItem {
                        text: "يدوي (كما تم إضافته)"
                        iconGlyph: root.currentSortMode === "manual" ? "check" : "drag_indicator"
                        onClicked: { root.currentSortMode = "manual"; root.sortModePicked("manual") }
                    }
                    M3MenuItem {
                        text: "أبجدياً بالاسم"
                        iconGlyph: root.currentSortMode === "name" ? "check" : "sort_by_alpha"
                        onClicked: { root.currentSortMode = "name"; root.sortModePicked("name") }
                    }
                    M3MenuItem {
                        text: "تاريخ الإضافة"
                        iconGlyph: root.currentSortMode === "dateAdded" ? "check" : "schedule"
                        onClicked: { root.currentSortMode = "dateAdded"; root.sortModePicked("dateAdded") }
                    }
                }
            }
        }
    }
}