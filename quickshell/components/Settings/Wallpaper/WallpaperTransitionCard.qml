// WallpaperTransitionCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    id: root
    cardTitle: Translations.t("wp_transition_title")
    cardSubtitle: root.isEnabled
                  ? (root.currentTypeObj.label + " • " + SettingsManager.wallpaperTransitionDuration.toFixed(1) + "s")
                  : Translations.t("wp_transition_none")
    cardIcon: "animation"
    cardBadge: root.isEnabled
               ? (SettingsManager.wallpaperTransitionDuration.toFixed(1) + "s")
               : "OFF"
    accentColor: Theme.m3_tertiary
    collapsible: true
    contentSpacing: 10

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    readonly property bool isEnabled: SettingsManager.wallpaperTransition !== "none"

    // خصائص إضافية آمنة مع قيم افتراضية في حال عدم تعريفها مسبقاً في SettingsManager
    property int    localFps:    SettingsManager.wallpaperTransitionFps   !== undefined ? SettingsManager.wallpaperTransitionFps   : 60
    property int    localAngle:  SettingsManager.wallpaperTransitionAngle !== undefined ? SettingsManager.wallpaperTransitionAngle : 45
    property string localPos:    SettingsManager.wallpaperTransitionPos   !== undefined ? SettingsManager.wallpaperTransitionPos   : "center"
    property string localBezier: SettingsManager.wallpaperTransitionBezier !== undefined ? SettingsManager.wallpaperTransitionBezier : "cubic"

    property bool _demoToggle: false

    readonly property var transitionTypes: [
        { val: "grow",   icon: "zoom_out_map",      label: Translations.t("wp_transition_grow")  },
        { val: "outer",  icon: "zoom_in_map",       label: root.tr("انكماش", "Outer")            },
        { val: "fade",   icon: "gradient",          label: Translations.t("wp_transition_fade")  },
        { val: "wave",   icon: "waves",             label: Translations.t("wp_transition_wave")  },
        { val: "slide",  icon: "swipe",             label: Translations.t("wp_transition_slide") },
        { val: "wipe",   icon: "cleaning_services", label: root.tr("مسح", "Wipe")                },
        { val: "random", icon: "shuffle",           label: root.tr("عشوائي", "Random")           },
        { val: "none",   icon: "block",             label: Translations.t("wp_transition_none")  }
    ]

    readonly property var currentTypeObj: {
        for (let i = 0; i < transitionTypes.length; i++) {
            if (transitionTypes[i].val === SettingsManager.wallpaperTransition)
                return transitionTypes[i]
        }
        return transitionTypes[0]
    }

    function triggerDemo() {
        _demoToggle = !_demoToggle
    }

    // ═════════════════════════════════════════════════════════════════════════
    // 1. استوديو المعاينة الحية للانتقال (Live Transition Preview Stage)
    // ═════════════════════════════════════════════════════════════════════════
    Rectangle {
        id: previewStage
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 112
        radius: 22
        clip: true
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
        border.color: root.isEnabled ? Qt.alpha(Theme.m3_tertiary, 0.38) : Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: 1

        // الخلفية الأساسية (A)
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.72) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.65) }
            }
        }

        // الطبقة الانتقالية المتحركة (B)
        Rectangle {
            id: demoLayer
            readonly property int durMs: root.isEnabled ? Math.round(SettingsManager.wallpaperTransitionDuration * 1000) : 0
            readonly property string tType: SettingsManager.wallpaperTransition

            width: (tType === "grow")
                   ? (root._demoToggle ? parent.width * 1.45 : 0)
                   : parent.width
            height: (tType === "grow")
                    ? (root._demoToggle ? parent.height * 1.45 : 0)
                    : parent.height
            radius: (tType === "grow") ? width / 2 : 0

            x: {
                if (tType === "grow") return (parent.width - width) / 2
                if (tType === "slide" || tType === "wipe") return root._demoToggle ? 0 : -parent.width
                return 0
            }
            y: {
                if (tType === "grow") return (parent.height - height) / 2
                if (tType === "wave") return root._demoToggle ? 0 : parent.height
                return 0
            }
            opacity: (tType === "fade" || tType === "random" || tType === "outer")
                     ? (root._demoToggle ? 1.0 : 0.0)
                     : 1.0

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.9) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_primary, 0.45) }
            }

            Behavior on width   { NumberAnimation { duration: demoLayer.durMs; easing.type: Easing.OutCubic } }
            Behavior on height  { NumberAnimation { duration: demoLayer.durMs; easing.type: Easing.OutCubic } }
            Behavior on x       { NumberAnimation { duration: demoLayer.durMs; easing.type: Easing.OutCubic } }
            Behavior on y       { NumberAnimation { duration: demoLayer.durMs; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: demoLayer.durMs; easing.type: Easing.InOutQuad } }
        }

        // شريط معلومات المعاينة وزر التجربة الفورية
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16; anchors.rightMargin: 14
            spacing: 12

            Rectangle {
                width: 44; height: 44; radius: 15
                color: root.isEnabled ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.1)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: root.currentTypeObj.icon
                    size: 22
                    filled: root.isEnabled
                    color: root.isEnabled ? Theme.m3_onTertiary : Theme.m3_onSurfaceVariant
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: root.currentTypeObj.label
                    font.pixelSize: 15
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }

                Text {
                    text: root.isEnabled
                          ? (SettingsManager.wallpaperTransitionDuration.toFixed(1) + "s  •  " + root.localFps + " FPS")
                          : root.tr("يتم تبديل الخلفية فوراً بدون حركة", "Wallpapers switch instantly without animation")
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: Theme.m3_onSurfaceVariant
                }
            }

            // زر تشغيل المعاينة
            Rectangle {
                visible: root.isEnabled
                height: 38
                implicitWidth: testRow.implicitWidth + 22
                radius: testMouse.containsPress ? 11 : 19
                scale: testMouse.containsPress ? 0.94 : 1.0
                color: testMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                border.color: Qt.alpha(Theme.m3_tertiary, 0.45)
                border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: testRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        icon: "play_arrow"
                        size: 17
                        filled: true
                        color: testMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                    }
                    Text {
                        text: root.tr("تجربة", "Preview")
                        font.pixelSize: 12
                        font.weight: Font.Black
                        color: testMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                    }
                }

                MouseArea {
                    id: testMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.triggerDemo()
                }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // 2. شبكة اختيار نوع الانتقال (8 أنماط تعبيرية)
    // ═════════════════════════════════════════════════════════════════════════
    GridLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        columns: 4
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
            model: root.transitionTypes
            delegate: Rectangle {
                required property var modelData
                readonly property bool sel: SettingsManager.wallpaperTransition === modelData.val

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                height: 68
                radius: typeM.containsPress ? 12 : (sel ? 20 : 16)
                scale: typeM.containsPress ? 0.94 : 1.0

                color: sel
                       ? Theme.m3_tertiaryContainer
                       : (typeM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                border.color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                border.width: sel ? 1.5 : 1

                Behavior on color        { ColorAnimation  { duration: 160 } }
                Behavior on border.color { ColorAnimation  { duration: 160 } }
                Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 30; height: 30; radius: 10
                        color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.08)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: modelData.icon
                            size: 16
                            filled: sel
                            color: sel ? Theme.m3_onTertiary : Theme.m3_onSurfaceVariant
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.label
                        font.pixelSize: 11
                        font.weight: sel ? Font.Black : Font.Bold
                        color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: typeM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        SettingsManager.wallpaperTransition = modelData.val
                        if (modelData.val !== "none") root.triggerDemo()
                    }
                }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // 3. المدة الزمنية وسرعة الإطارات (Duration & FPS)
    // ═════════════════════════════════════════════════════════════════════════
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8
        opacity: root.isEnabled ? 1.0 : 0.42
        Behavior on opacity { NumberAnimation { duration: 220 } }

        // شبكة ثنائية: المدة الزمنية + معدل الإطارات (FPS)
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            // منزلق المدة الزمنية
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 78; radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        MaterialSymbol { icon: "timer"; size: 16; filled: true; color: Theme.m3_tertiary }
                        Text {
                            text: Translations.t("wp_transition_duration")
                            font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                            Layout.fillWidth: true; elide: Text.ElideRight
                        }
                        Rectangle {
                            height: 20; implicitWidth: durValTxt.implicitWidth + 10; radius: 10
                            color: Theme.m3_tertiaryContainer
                            Text {
                                id: durValTxt; anchors.centerIn: parent
                                text: SettingsManager.wallpaperTransitionDuration.toFixed(1) + "s"
                                font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer
                            }
                        }
                    }

                    StyleSlider {
                        id: transitionSlider
                        size: "s"
                        Layout.fillWidth: true; Layout.preferredHeight: 32
                        from: 0; to: 100; stepSize: 1
                        value: (SettingsManager.wallpaperTransitionDuration - 0.3) / 2.7 * 100
                        enabled: root.isEnabled
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved:    function(v) { SettingsManager.wallpaperTransitionDuration = parseFloat((0.3 + (v / 100) * 2.7).toFixed(1)) }
                        onUserReleased: function(v) {
                            SettingsManager.wallpaperTransitionDuration = parseFloat((0.3 + (v / 100) * 2.7).toFixed(1))
                            root.triggerDemo()
                        }
                    }
                }
            }

            // منزلق معدل الإطارات (FPS)
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 78; radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        MaterialSymbol { icon: "speed"; size: 16; filled: true; color: Theme.m3_primary }
                        Text {
                            text: root.tr("سلاسة الإطارات", "Frame Rate")
                            font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                            Layout.fillWidth: true; elide: Text.ElideRight
                        }
                        Rectangle {
                            height: 20; implicitWidth: fpsValTxt.implicitWidth + 10; radius: 10
                            color: Theme.m3_primaryContainer
                            Text {
                                id: fpsValTxt; anchors.centerIn: parent
                                text: root.localFps + " FPS"
                                font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }

                    StyleSlider {
                        size: "s"
                        Layout.fillWidth: true; Layout.preferredHeight: 32
                        from: 0; to: 100; stepSize: 1
                        value: (root.localFps - 30) / 135 * 100
                        enabled: root.isEnabled
                        showToolTip: false; iconText: ""; scrollEnabled: false
                        onUserMoved: function(v) {
                            const f = Math.round(30 + (v / 100) * 135)
                            root.localFps = f
                            if (SettingsManager.wallpaperTransitionFps !== undefined)
                                SettingsManager.wallpaperTransitionFps = f
                        }
                        onUserReleased: function(v) {
                            const f = Math.round(30 + (v / 100) * 135)
                            root.localFps = f
                            if (SettingsManager.wallpaperTransitionFps !== undefined)
                                SettingsManager.wallpaperTransitionFps = f
                        }
                    }
                }
            }
        }

        // شرائح الضبط السريع للمدة (Presets)
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [
                    { dur: 0.5, label: root.tr("خاطف (0.5s)", "Snappy 0.5s") },
                    { dur: 1.2, label: root.tr("متوازن (1.2s)", "Balanced 1.2s") },
                    { dur: 2.2, label: root.tr("سينمائي (2.2s)", "Smooth 2.2s") }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool active: Math.abs(SettingsManager.wallpaperTransitionDuration - modelData.dur) < 0.05

                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 34
                    radius: presetM.containsPress ? 10 : 17
                    scale: presetM.containsPress ? 0.95 : 1.0
                    color: active
                           ? Theme.m3_tertiary
                           : (presetM.containsMouse ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65))
                    border.color: active ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        font.pixelSize: 11
                        font.weight: active ? Font.Black : Font.Bold
                        color: active ? Theme.m3_onTertiary : Theme.m3_onSurface
                    }

                    MouseArea {
                        id: presetM; anchors.fill: parent
                        enabled: root.isEnabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            SettingsManager.wallpaperTransitionDuration = modelData.dur
                            root.triggerDemo()
                        }
                    }
                }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // 4. إعدادات متقدمة حسب نمط الانتقال (الزاوية / نقطة الانطلاق / المنحنى)
    // ═════════════════════════════════════════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        visible: root.isEnabled
        headerIcon: "tune"
        headerTitle: root.tr("خيارات الحركة المتقدمة", "Advanced Motion Options")
        headerSubtitle: root.tr("الزاوية، نقطة الانطلاق، ومنحنى التسارع", "Angle, origin point & easing curve")
        accentColor: Theme.m3_tertiary

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10; Layout.rightMargin: 10
            Layout.bottomMargin: 6
            spacing: 10

            // ── أ) زاوية الانتقال (لـ wave / wipe / slide) ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: ["wave", "wipe", "slide"].indexOf(SettingsManager.wallpaperTransition) >= 0

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "explore"; size: 15; color: Theme.m3_tertiary }
                    Text {
                        text: root.tr("زاوية واتجاه الحركة", "Transition Angle")
                        font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                        Layout.fillWidth: true
                    }
                    Text {
                        text: root.localAngle + "°"
                        font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_tertiary
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [0, 45, 90, 135, 180, 270]
                        delegate: Rectangle {
                            required property int modelData
                            readonly property bool sel: root.localAngle === modelData

                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 34; radius: 12
                            color: sel ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                            border.color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: sel ? 1.5 : 1

                            Text {
                                anchors.centerIn: parent
                                text: modelData + "°"
                                font.pixelSize: 11; font.weight: sel ? Font.Black : Font.Bold
                                font.family: "monospace"
                                color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.localAngle = modelData
                                    if (SettingsManager.wallpaperTransitionAngle !== undefined)
                                        SettingsManager.wallpaperTransitionAngle = modelData
                                    root.triggerDemo()
                                }
                            }
                        }
                    }
                }
            }

            // ── ب) نقطة انطلاق التوسع (لـ grow / outer) ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: ["grow", "outer"].indexOf(SettingsManager.wallpaperTransition) >= 0

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "my_location"; size: 15; color: Theme.m3_primary }
                    Text {
                        text: root.tr("نقطة الانطلاق", "Origin Position")
                        font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 6

                    Repeater {
                        model: [
                            { val: "center",       label: root.tr("المنتصف", "Center") },
                            { val: "top-left",     label: root.tr("أعلى اليسار", "Top Left") },
                            { val: "top-right",    label: root.tr("أعلى اليمين", "Top Right") },
                            { val: "bottom-left",  label: root.tr("أسفل اليسار", "Bottom Left") },
                            { val: "bottom-right", label: root.tr("أسفل اليمين", "Bottom Right") },
                            { val: "cursor",       label: root.tr("موضع المؤشر", "Cursor") }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: root.localPos === modelData.val

                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 34; radius: 12
                            color: sel ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                            border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: sel ? 1.5 : 1

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: 11; font.weight: sel ? Font.Black : Font.Bold
                                color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.localPos = modelData.val
                                    if (SettingsManager.wallpaperTransitionPos !== undefined)
                                        SettingsManager.wallpaperTransitionPos = modelData.val
                                    root.triggerDemo()
                                }
                            }
                        }
                    }
                }
            }

            // ── ج) منحنى التسارع (Easing Curve) ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "show_chart"; size: 15; color: Theme.m3_secondary }
                    Text {
                        text: root.tr("منحنى التسارع", "Easing Curve")
                        font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { val: "linear", label: "Linear" },
                            { val: "cubic",  label: "OutCubic" },
                            { val: "spring", label: "Expressive" },
                            { val: "sine",   label: "InOutSine" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: root.localBezier === modelData.val

                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 34; radius: 17
                            color: sel ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                            border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: sel ? 1.5 : 1

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: 11; font.weight: sel ? Font.Black : Font.Bold
                                color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.localBezier = modelData.val
                                    if (SettingsManager.wallpaperTransitionBezier !== undefined)
                                        SettingsManager.wallpaperTransitionBezier = modelData.val
                                    root.triggerDemo()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}