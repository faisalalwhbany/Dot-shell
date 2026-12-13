// ControlCenterSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules
import qs.Config
import qs.components.controlcenter

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property var ccPositions: [
        { label: "أعلى اليمين",   value: "top-right" },
        { label: "أعلى الوسط",    value: "top-center" },
        { label: "أعلى اليسار",    value: "top-left" },
        { label: "يمين",           value: "right" },
        { label: "الوسط",          value: "center" },
        { label: "يسار",           value: "left" },
        { label: "أسفل اليمين",    value: "bottom-right" },
        { label: "أسفل الوسط",     value: "bottom-center" },
        { label: "أسفل اليسار",    value: "bottom-left" }
    ]

    function ccPositionLabel(value) {
        for (let i = 0; i < ccPositions.length; ++i) {
            if (ccPositions[i].value === value)
                return ccPositions[i].label
        }
        return ccPositions[0].label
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
            id: vBar
            policy: ScrollBar.AsNeeded
            width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: mainCol
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) المظهر العام والمعاينة الحية لموضع وأبعاد مركز التحكم
            // =================================================================
            ContentCard {
                cardTitle: "المظهر العام"
                cardSubtitle: "اضبط موضع وأبعاد مركز التحكم على الشاشة"
                cardIcon: "tune"
                cardBadge: root.ccPositionLabel(SettingsManager.ccPosition)
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ─── مسرح المعاينة الحية لموضع اللوحة ───
                Rectangle {
                    id: previewStage
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 176
                    radius: 22
                    clip: true

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.45) }
                        GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.45) }
                    }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    // هالات ضوئية خلفية لإظهار الشفافية والضبابية
                    Rectangle {
                        width: 150; height: 150; radius: 75
                        x: 24; y: -25
                        color: Qt.alpha(Theme.m3_primary, 0.28)
                    }
                    Rectangle {
                        width: 130; height: 130; radius: 65
                        anchors.right: parent.right; anchors.rightMargin: 30; y: 35
                        color: Qt.alpha(Theme.m3_tertiary, 0.28)
                    }

                    // طبقة التعتيم (Scrim) المحاكية
                    Rectangle {
                        anchors.fill: parent
                        color: "black"
                        opacity: SettingsManager.ccShowScrim ? SettingsManager.ccScrimOpacity * 0.45 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }

                    // مجسم لوحة مركز التحكم داخل الشاشة (إحداثيات صريحة لمنع تعارض القيود)
                    Rectangle {
                        id: ccPreviewPanel
                        readonly property string pos: SettingsManager.ccPosition
                        readonly property int m: Math.max(8, Math.round(SettingsManager.ccMargin * 0.4))

                        width: Math.round(78 + ((SettingsManager.ccWidth - 360) / 240) * 56)
                        height: 92
                        radius: 16

                        x: {
                            if (pos.indexOf("left") >= 0) return m
                            if (pos.indexOf("right") >= 0) return previewStage.width - width - m
                            return Math.round((previewStage.width - width) / 2)
                        }

                        y: {
                            if (pos.indexOf("top") === 0) return m
                            if (pos.indexOf("bottom") === 0) return previewStage.height - height - m
                            return Math.round((previewStage.height - height) / 2)
                        }

                        color: {
                            const c = Theme.m3_surfaceContainerHigh
                            return Qt.rgba(c.r, c.g, c.b, Math.max(0.25, SettingsManager.ccSurfaceOpacity))
                        }
                        border.color: Qt.alpha(Theme.m3_primary, 0.55)
                        border.width: 1.5

                        Behavior on x      { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 0.4 } }
                        Behavior on y      { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 0.4 } }
                        Behavior on width  { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on color  { ColorAnimation  { duration: 180 } }

                        // وهج الزجاج العلوي
                        Rectangle {
                            visible: SettingsManager.ccGlassShimmer
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: parent.height * 0.45
                            radius: parent.radius
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.14) }
                                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.00) }
                            }
                        }

                        // محتوى مصغر داخل المعاينة
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 5

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Rectangle {
                                    Layout.fillWidth: true; height: 18; radius: 6
                                    color: Theme.m3_primary
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 18; radius: 6
                                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; height: 24; radius: 7
                                color: Qt.alpha(Theme.m3_tertiaryContainer, 0.75)
                            }

                            Rectangle {
                                Layout.fillWidth: true; height: 8; radius: 4
                                color: Qt.alpha(Theme.m3_primary, 0.25)
                                Rectangle {
                                    width: parent.width * 0.65
                                    height: parent.height
                                    radius: 4
                                    color: Theme.m3_primary
                                }
                            }
                        }
                    }
                }

                // ─── مكون VerticalOptions لاختيار موضع اللوحة ───
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    VerticalOptions {
                        title: "موضع اللوحة"
                        icon: "󰩗"
                        options: root.ccPositions.map(function(item) { return item.label })
                        values: root.ccPositions.map(function(item) { return item.value })
                        current: SettingsManager.ccPosition
                        onPicked: function(v) { SettingsManager.ccPosition = v }
                    }
                }

                // ─── شبكة ثنائية: عرض اللوحة + هامش اللوحة ───
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // عرض اللوحة
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                MaterialSymbol { icon: "width"; size: 16; color: Theme.m3_primary }
                                Text {
                                    text: "عرض اللوحة"
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: Theme.m3_onSurface; Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 20; implicitWidth: _wVal.implicitWidth + 10; radius: 10
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _wVal; anchors.centerIn: parent
                                        text: SettingsManager.ccWidth + "px"
                                        font.pixelSize: 10; font.weight: Font.Black
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: (SettingsManager.ccWidth - 360) / (600 - 360) * 100
                                showToolTip: false; iconText: ""; scrollEnabled: false
                                onUserMoved: function(v) { SettingsManager.ccWidth = Math.round(360 + (v / 100) * (600 - 360)) }
                                onUserReleased: function(v) { SettingsManager.ccWidth = Math.round(360 + (v / 100) * (600 - 360)) }
                            }
                        }
                    }

                    // هامش اللوحة
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                MaterialSymbol { icon: "margin"; size: 16; color: Theme.m3_primary }
                                Text {
                                    text: "هامش اللوحة"
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: Theme.m3_onSurface; Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 20; implicitWidth: _mVal.implicitWidth + 10; radius: 10
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _mVal; anchors.centerIn: parent
                                        text: SettingsManager.ccMargin + "px"
                                        font.pixelSize: 10; font.weight: Font.Black
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: SettingsManager.ccMargin / 48 * 100
                                showToolTip: false; iconText: ""; scrollEnabled: false
                                onUserMoved: function(v) { SettingsManager.ccMargin = Math.round((v / 100) * 48) }
                                onUserReleased: function(v) { SettingsManager.ccMargin = Math.round((v / 100) * 48) }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 2) تأثيرات الزجاج المثلج والشفافية (Frosted Glass & Surface)
            // =================================================================
            ContentCard {
                cardTitle: "تأثيرات الزجاج المثلج"
                cardSubtitle: "الضبابية وشفافية السطح والوهج العلوي"
                cardIcon: "blur_on"
                cardBadge: SettingsManager.ccBlurEnabled ? (SettingsManager.ccBlurStrength + "%") : "OFF"
                accentColor: Theme.m3_tertiary
                contentSpacing: 8

                SwitchOption {
                    title: "تفعيل Blur الخلفية"
                    description: "يمنح اللوحة مظهر الزجاج المثلج"
                    icon: "󱡓"
                    checked: SettingsManager.ccBlurEnabled
                    onToggled: function(v) { SettingsManager.ccBlurEnabled = v }
                }

                // شبكة ثنائية: شدة الضبابية + شفافية السطح
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // شدة الضبابية
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: 20
                        opacity: SettingsManager.ccBlurEnabled ? 1.0 : 0.42
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                MaterialSymbol { icon: "blur_circular"; size: 16; color: Theme.m3_tertiary }
                                Text {
                                    text: "شدة الضبابية"
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: Theme.m3_onSurface; Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 20; implicitWidth: _bVal.implicitWidth + 10; radius: 10
                                    color: Theme.m3_tertiaryContainer
                                    Text {
                                        id: _bVal; anchors.centerIn: parent
                                        text: SettingsManager.ccBlurStrength + "%"
                                        font.pixelSize: 10; font.weight: Font.Black
                                        color: Theme.m3_onTertiaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 5
                                value: SettingsManager.ccBlurStrength
                                enabled: SettingsManager.ccBlurEnabled
                                showToolTip: false; iconText: ""; scrollEnabled: false
                                onUserMoved: function(v) { SettingsManager.ccBlurStrength = Math.round(v / 5) * 5 }
                                onUserReleased: function(v) { SettingsManager.ccBlurStrength = Math.round(v / 5) * 5 }
                            }
                        }
                    }

                    // شفافية السطح
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                MaterialSymbol { icon: "opacity"; size: 16; color: Theme.m3_tertiary }
                                Text {
                                    text: "شفافية السطح"
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: Theme.m3_onSurface; Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 20; implicitWidth: _opVal.implicitWidth + 10; radius: 10
                                    color: Theme.m3_tertiaryContainer
                                    Text {
                                        id: _opVal; anchors.centerIn: parent
                                        text: Math.round(SettingsManager.ccSurfaceOpacity * 100) + "%"
                                        font.pixelSize: 10; font.weight: Font.Black
                                        color: Theme.m3_onTertiaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 5
                                value: SettingsManager.ccSurfaceOpacity * 100
                                showToolTip: false; iconText: ""; scrollEnabled: false
                                onUserMoved: function(v) { SettingsManager.ccSurfaceOpacity = v / 100 }
                                onUserReleased: function(v) { SettingsManager.ccSurfaceOpacity = v / 100 }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "وهج الزجاج العلوي"
                    description: "يضيف تدرجاً ناعماً أعلى اللوحة"
                    icon: "󰠸"
                    checked: SettingsManager.ccGlassShimmer
                    onToggled: function(v) { SettingsManager.ccGlassShimmer = v }
                }
            }

            // =================================================================
            // 3) الحركة والانيميشن (Motion & Spring Physics)
            // =================================================================
            /*ContentCard {
                cardTitle: "الحركة والانيميشن"
                cardSubtitle: "فيزياء الحركة النابضية وسرعة الانتقالات"
                cardIcon: "animation"
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    Repeater {
                        model: [
                            { label: "بطيء", value: "slow",   icon: "slow_motion_video" },
                            { label: "عادي", value: "normal", icon: "play_circle" },
                            { label: "سريع", value: "fast",   icon: "bolt" },
                            { label: "معطّل", value: "off",    icon: "motion_photos_off" }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isSelected: SettingsManager.ccAnimationSpeed === modelData.value

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 68
                            radius: animChipMouse.containsPress ? 12 : (isSelected ? 22 : 16)
                            scale: animChipMouse.containsPress ? 0.94 : 1.0

                            color: isSelected
                                ? Theme.m3_secondaryContainer
                                : (animChipMouse.containsMouse
                                   ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                            border.color: isSelected
                                ? Theme.m3_secondary
                                : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: isSelected ? 1.5 : 1

                            Behavior on color        { ColorAnimation  { duration: 180 } }
                            Behavior on border.color { ColorAnimation  { duration: 180 } }
                            Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 5

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 30; height: 30; radius: 11
                                    color: isSelected ? Theme.m3_secondary : Qt.alpha(Theme.m3_onSurface, 0.07)

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: modelData.icon
                                        size: 17
                                        filled: isSelected
                                        color: isSelected ? Theme.m3_onSecondary : Theme.m3_onSurfaceVariant
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    font.pixelSize: 11
                                    font.weight: isSelected ? Font.Black : Font.DemiBold
                                    color: isSelected ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: animChipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsManager.ccAnimationSpeed = modelData.value
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "Spring Motion للبطاقات"
                    description: "حركة فيزيائية مرنة عند فتح وإغلاق اللوحة"
                    icon: "󱎊"
                    checked: SettingsManager.ccSpringMotion
                    onToggled: function(v) { SettingsManager.ccSpringMotion = v }
                }

                SwitchOption {
                    title: "تأثير Scale عند الفتح"
                    description: "تكبير وتصغير اللوحة عند الظهور والاختفاء"
                    icon: "󰆾"
                    checked: SettingsManager.ccScaleEffect
                    onToggled: function(v) { SettingsManager.ccScaleEffect = v }
                }
            }*/

            // =================================================================
            // 4) السلوك العام والتعتيم (General Behavior & Scrim)
            // =================================================================
            ContentCard {
                cardTitle: "السلوك العام"
                cardSubtitle: "خيارات الإغلاق التلقائي والتركيز وتعتيم الخلفية"
                cardIcon: "settings_applications"
                accentColor: Theme.m3_primary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title: "إغلاق عند النقر خارجاً"
                    description: "إغلاق اللوحة عند النقر على الخلفية"
                    icon: "󰖭"
                    checked: SettingsManager.ccCloseOnOutsideClick
                    onToggled: function(v) { SettingsManager.ccCloseOnOutsideClick = v }
                }

                SwitchOption {
                    title: "إغلاق عند الضغط على Escape"
                    description: "إغلاق اللوحة بمفتاح Esc"
                    icon: "󰌒"
                    checked: SettingsManager.ccCloseOnEscape
                    onToggled: function(v) { SettingsManager.ccCloseOnEscape = v }
                }

                SwitchOption {
                    title: "التركيز التلقائي"
                    description: "التقاط لوحة المفاتيح عند فتح اللوحة"
                    icon: "󰴹"
                    checked: SettingsManager.ccAutoFocus
                    onToggled: function(v) { SettingsManager.ccAutoFocus = v }
                }

                SwitchOption {
                    title: "Scrim الخلفية"
                    description: "تعتيم خلفية الشاشة عند فتح اللوحة"
                    icon: "󰹿"
                    checked: SettingsManager.ccShowScrim
                    onToggled: function(v) { SettingsManager.ccShowScrim = v }
                }

                // شدة التعتيم
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 70
                    radius: 20
                    opacity: SettingsManager.ccShowScrim ? 1.0 : 0.4
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "contrast"
                                size: 19
                                filled: true
                                color: Theme.m3_primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "شدة التعتيم"
                                    font.pixelSize: 13; font.weight: Font.Bold
                                    color: Theme.m3_onSurface; Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 22; implicitWidth: _scVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _scVal; anchors.centerIn: parent
                                        text: Math.round(SettingsManager.ccScrimOpacity * 100) + "%"
                                        font.pixelSize: 11; font.weight: Font.Black
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 5
                                value: SettingsManager.ccScrimOpacity * 100
                                enabled: SettingsManager.ccShowScrim
                                showToolTip: false; iconText: ""; scrollEnabled: false
                                onUserMoved: function(v) { SettingsManager.ccScrimOpacity = v / 100 }
                                onUserReleased: function(v) { SettingsManager.ccScrimOpacity = v / 100 }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 5) إعادة الضبط (Reset Options)
            // =================================================================
            ContentCard {
                cardTitle: "إعادة الضبط"
                cardSubtitle: "استعادة القيم الافتراضية لمركز التحكم"
                cardIcon: "restart_alt"
                accentColor: Theme.m3_error
                collapsible: true
                contentSpacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    implicitHeight: warnRow.implicitHeight + 18
                    radius: 16
                    color: Qt.alpha(Theme.m3_errorContainer, 0.38)
                    border.color: Qt.alpha(Theme.m3_error, 0.25)
                    border.width: 1

                    RowLayout {
                        id: warnRow
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        MaterialSymbol {
                            icon: "warning"
                            size: 18
                            filled: true
                            color: Theme.m3_error
                        }

                        Text {
                            text: "ستُعاد إعدادات مركز التحكم المختارة أدناه إلى القيم الافتراضية"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: [
                            { label: "إعادة ضبط المظهر",   icon: "palette",     scope: "appearance", color: Theme.m3_tertiary },
                            { label: "إعادة ضبط الأقسام",  icon: "dashboard",   scope: "sections",   color: Theme.m3_secondary },
                            { label: "إعادة ضبط الحركة",   icon: "animation",   scope: "motion",     color: Theme.m3_primary },
                            { label: "إعادة الضبط الكامل", icon: "restart_alt", scope: "all",        color: Theme.m3_error }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isFullReset: modelData.scope === "all"

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 48
                            radius: resetMouse.containsPress ? 12 : 24
                            scale: resetMouse.containsPress ? 0.95 : 1.0

                            color: isFullReset
                                ? (resetMouse.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14))
                                : (resetMouse.containsMouse
                                   ? Qt.alpha(modelData.color, 0.18)
                                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5))
                            border.color: Qt.alpha(modelData.color, resetMouse.containsMouse ? 0.45 : 0.28)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 17
                                    filled: isFullReset
                                    color: (isFullReset && resetMouse.containsMouse)
                                        ? Theme.m3_onError
                                        : modelData.color
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.weight: isFullReset ? Font.Black : Font.Bold
                                    color: (isFullReset && resetMouse.containsMouse)
                                        ? Theme.m3_onError
                                        : (isFullReset ? Theme.m3_error : Theme.m3_onSurface)
                                }
                            }

                            MouseArea {
                                id: resetMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsManager.resetCCSettings(modelData.scope)
                            }
                        }
                    }
                }
            }

            Item { height: 24 }
        }
    }
}