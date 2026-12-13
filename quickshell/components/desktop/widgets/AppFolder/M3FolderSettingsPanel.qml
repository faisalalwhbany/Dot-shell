// M3FolderSettingsPanel.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import qs.themes 1.0
import qs.modules
import qs.modules.RoundedPolygon

ColumnLayout {
    id: settingsPanel

    required property var root

    anchors.fill: parent
    anchors.topMargin: 30
    anchors.leftMargin: 24; anchors.rightMargin: 24; anchors.bottomMargin: 22
    spacing: 20

    visible: root.showSettingsPanel
    opacity: visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 200 } }

    // مجموعة الأشكال المعروضة في لوحة الإعدادات (من أصل 40 شكلاً متاحاً في
    // IconShapeRegistry.shapeGetters). تم استبدال "heart" بمجموعة أوسع من
    // أشكال cookie/sunny/softBurst/clover حسب الطلب.
    readonly property var _shapeChoices: [
        "circle", "square", "hexagon", "pill",
        "cookie4Sided", "cookie6Sided", "cookie7Sided", "cookie9Sided", "cookie12Sided", 
        "sunny", "verySunny", "burst",
        "softBurst",
        "clover4Leaf", "clover8Leaf"
    ]

    // ──────────────────────────────────────────────
    // مكوّنات داخلية موحّدة (scoped لهذا الملف فقط)
    // ──────────────────────────────────────────────

    component SettingsCard: Rectangle {
        default property alias cardContent: inner.data
        property alias contentSpacing: inner.spacing

        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 32
        radius: 16
        color: Theme.m3_surfaceContainerLow
        border.width: 1
        border.color: Theme.m3_outlineVariant

        ColumnLayout {
            id: inner
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
        }
    }

    component SettingsCheckBox: CheckBox {
        id: cb
        Layout.fillWidth: true
        contentItem: Text {
            text: cb.text
            color: Theme.m3_onSurface
            font.pixelSize: 13
            leftPadding: cb.indicator.width + 8
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
        }
    }

    component ActionButton: Rectangle {
        id: actionBtn

        property color idleColor: Theme.m3_surfaceContainerHigh
        property color hoverColor: Theme.m3_secondaryContainer
        property color idleTextColor: Theme.m3_onSurfaceVariant
        property color hoverTextColor: idleTextColor
        property string iconText: ""
        property string label: ""
        property bool bold: false

        signal clicked()

        readonly property bool hovered: btnMouse.containsMouse

        Layout.fillWidth: true
        Layout.preferredHeight: 40
        radius: 20
        color: hovered ? hoverColor : idleColor
        Behavior on color { ColorAnimation { duration: 150 } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 8
            Text {
                visible: actionBtn.iconText.length > 0
                text: actionBtn.iconText
                font.pixelSize: 16
                color: actionBtn.hovered ? actionBtn.hoverTextColor : actionBtn.idleTextColor
            }
            Text {
                text: actionBtn.label
                font.pixelSize: 13
                font.weight: actionBtn.bold ? Font.Bold : Font.Normal
                color: actionBtn.hovered ? actionBtn.hoverTextColor : actionBtn.idleTextColor
            }
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: actionBtn.clicked()
        }
    }

    // زر اختيار شكل واحد: يعرض مصغّرة ShapeCanvas الفعلية للشكل المطلوب،
    // أو أيقونة "بلوب" تعبيرية بسيطة عند shapeKey === "organic".
    component ShapeChoiceButton: Rectangle {
        id: shapeBtn

        property string shapeKey: "circle"
        property bool selected: false
        signal clicked()

        readonly property bool hovered: shapeMouse.containsMouse

        width: 44; height: 44; radius: 14
        color: selected ? Qt.alpha(Theme.m3_primary, 0.16) : Theme.m3_surfaceContainerHigh
        border.width: selected ? 2 : 0
        border.color: Theme.m3_primary
        Behavior on color { ColorAnimation { duration: 120 } }
        scale: hovered ? 1.08 : 1.0
        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutBack } }

        Rectangle {
            visible: shapeBtn.shapeKey === "organic"
            anchors.centerIn: parent
            width: 26; height: 26
            radius: shapeBtn.selected ? 8 : 13
            color: shapeBtn.selected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
        }

        ShapeCanvas {
            id: thumbMask
            visible: false
            anchors.centerIn: parent
            implicitWidth: 26; implicitHeight: 26
            color: "white"
            roundedPolygon: shapeBtn.shapeKey !== "organic" ? IconShapeRegistry.getPolygon(shapeBtn.shapeKey) : null
        }
        Rectangle {
            visible: shapeBtn.shapeKey !== "organic"
            anchors.centerIn: parent
            width: 26; height: 26
            color: shapeBtn.selected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
            layer.enabled: shapeBtn.shapeKey !== "organic"
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: thumbMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 0.05
            }
        }

        MouseArea {
            id: shapeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: shapeBtn.clicked()
        }
    }

    // ── شريط الرأس (Header) ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        Rectangle {
            Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
            color: backFromSettingsM.containsMouse ? Theme.m3_secondaryContainer : Theme.m3_surfaceContainerHigh
            Behavior on color { ColorAnimation { duration: 150 } }
            Text { anchors.centerIn: parent; text: "󰁍"; font.pixelSize: 18; color: Theme.m3_onSurfaceVariant }
            MouseArea {
                id: backFromSettingsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.showSettingsPanel = false
            }
        }

        Text {
            Layout.fillWidth: true
            text: "إعدادات المجلد"
            font.pixelSize: 22; font.weight: Font.Bold
            color: Theme.m3_onSurface
        }

        Rectangle {
            Layout.preferredWidth: saveIndicatorRow.implicitWidth + 24
            Layout.preferredHeight: 34; radius: 17
            color: Theme.m3_surfaceContainerHigh
            border.width: 1
            border.color: root.isSaving ? Theme.m3_tertiary : Theme.m3_outlineVariant

            RowLayout {
                id: saveIndicatorRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    text: !root.directoriesCreated ? "󰀦" : (root.isSaving ? "󰦖" : "󰄬")
                    font.pixelSize: 14
                    color: !root.directoriesCreated ? Theme.m3_error : (root.isSaving ? Theme.m3_tertiary : Theme.m3_primary)
                }
                Text {
                    text: !root.directoriesCreated ? "غير جاهز" : (root.isSaving ? "جارِ الحفظ…" : "محفوظ")
                    font.pixelSize: 11; font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
            color: resetSettingsM.containsMouse ? Theme.m3_errorContainer : Theme.m3_surfaceContainerHigh
            Behavior on color { ColorAnimation { duration: 150 } }
            Text { anchors.centerIn: parent; text: "󰑓"; font.pixelSize: 18; color: resetSettingsM.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant }
            MouseArea {
                id: resetSettingsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.resetSettingsToDefault()
                ToolTip.visible: containsMouse; ToolTip.text: "استعادة الافتراضي"; ToolTip.delay: 500
            }
        }
    }

    // ── شريط التبويبات الموحد (Segmented Control) ──
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 44
        radius: 22
        color: Theme.m3_surfaceContainerHigh

        RowLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4
            Repeater {
                model: ["مظهر", "سلوك", "ترتيب", "متقدم"]
                delegate: Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 18
                    color: root.settingsTabIndex === index ? Theme.m3_primaryContainer : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.pixelSize: 13; font.weight: root.settingsTabIndex === index ? Font.Bold : Font.Medium
                        color: root.settingsTabIndex === index ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                    }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.settingsTabIndex = index
                    }
                }
            }
        }
    }

    // ── منطقة المحتوى القابلة للتمرير ──
    ScrollView {
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        topPadding: 4; bottomPadding: 20

        ColumnLayout {
            width: parent.width - 12
            spacing: 20

            Loader {
                Layout.fillWidth: true
                active: root.settingsTabIndex === 0 || appearanceVisited
                visible: root.settingsTabIndex === 0
                asynchronous: true
                property bool appearanceVisited: false
                onActiveChanged: if (active) appearanceVisited = true
                sourceComponent: appearanceTabComponent
            }

            Loader {
                Layout.fillWidth: true
                active: root.settingsTabIndex === 1 || behaviorVisited
                visible: root.settingsTabIndex === 1
                asynchronous: true
                property bool behaviorVisited: false
                onActiveChanged: if (active) behaviorVisited = true
                sourceComponent: behaviorTabComponent
            }

            Loader {
                Layout.fillWidth: true
                active: root.settingsTabIndex === 2 || sortVisited
                visible: root.settingsTabIndex === 2
                asynchronous: true
                property bool sortVisited: false
                onActiveChanged: if (active) sortVisited = true
                sourceComponent: sortTabComponent
            }

            Loader {
                Layout.fillWidth: true
                active: root.settingsTabIndex === 3 || advancedVisited
                visible: root.settingsTabIndex === 3
                asynchronous: true
                property bool advancedVisited: false
                onActiveChanged: if (active) advancedVisited = true
                sourceComponent: advancedTabComponent
            }
        }
    }

    // ==========================================
    // ── تبويب المظهر ──
    // ==========================================
    Component {
        id: appearanceTabComponent

        ColumnLayout {
            Layout.fillWidth: true; spacing: 16

            SettingsCard {
                Text { text: "لون التمييز (Accent)"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface }

                Flow {
                    Layout.fillWidth: true; spacing: 12
                    Repeater {
                        model: [
                            Theme.m3_primaryContainer, Theme.m3_secondaryContainer,
                            Theme.m3_tertiaryContainer, Theme.m3_errorContainer,
                            Theme.m3_surfaceContainerHighest, "#f2b8b5", "#a8c8ff", "#c8e6a0"
                        ]
                        delegate: Rectangle {
                            width: 36; height: 36
                            radius: (!root.useCustomColor && root.folderAccentColor === modelData) ? 12 : 18
                            color: modelData
                            border.width: (!root.useCustomColor && root.folderAccentColor === modelData) ? 3 : 1
                            border.color: (!root.useCustomColor && root.folderAccentColor === modelData) ? Theme.m3_onSurface : Theme.m3_outlineVariant
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }
                            MouseArea {
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { root.useCustomColor = false; root.folderAccentColor = modelData }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 12
                    SettingsCheckBox {
                        text: "استخدام لون مخصص"
                        checked: root.useCustomColor
                        onToggled: root.useCustomColor = checked
                    }
                    Rectangle {
                        Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 16
                        color: root.customAccentColor
                        border.width: 2; border.color: Theme.m3_outline
                        visible: root.useCustomColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    visible: root.useCustomColor
                    Text { text: "درجة اللون (Hue)"; font.pixelSize: 12; color: Theme.m3_onSurfaceVariant }
                    Slider {
                        Layout.fillWidth: true
                        from: 0; to: 1.0
                        value: root.customHue
                        onMoved: { root.customHue = value; root.customAccentColor = Qt.hsva(value, 0.55, 0.85, 1.0) }
                    }
                }
            }

            // ── بطاقة شكل المجلد ──
            SettingsCard {
                Text { text: "شكل المجلد المطوي"; color: Theme.m3_onSurface; font.pixelSize: 14; font.weight: Font.Bold }

                Text {
                    Layout.fillWidth: true
                    text: "يتغيّر الشكل بانتقال سلس (Morph) في الحالة المطوية فقط."
                    font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                    wrapMode: Text.WordWrap
                }

                Flow {
                    Layout.fillWidth: true; spacing: 10

                    ShapeChoiceButton {
                        shapeKey: "organic"
                        selected: root.folderShape === "organic"
                        onClicked: root.folderShape = "organic"
                    }

                    Repeater {
                        model: settingsPanel._shapeChoices
                        delegate: ShapeChoiceButton {
                            shapeKey: modelData
                            selected: root.folderShape === modelData
                            onClicked: root.folderShape = modelData
                        }
                    }
                }
            }

            SettingsCard {
                Text { text: "الشبكة والخلفية"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface }

                SettingsCheckBox {
                    text: "خلفية متدرجة للبطاقة"
                    checked: root.useGradientBackground
                    onToggled: root.useGradientBackground = checked
                }

                SettingsCheckBox {
                    text: "جعل الأيقونات تطفو فوق شكل المجلد (بدون قصّ)"
                    checked: root.iconsFloatOverFolder
                    onToggled: root.iconsFloatOverFolder = checked
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.iconsFloatOverFolder
                    text: "ستظهر الأيقونات كاملة متجاوزة حدود الشكل، بدلاً من أن تُقصّ تحته."
                    font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 12
                    Text { text: "حجم الأيقونات:"; font.pixelSize: 13; color: Theme.m3_onSurfaceVariant; Layout.alignment: Qt.AlignVCenter }
                    Repeater {
                        model: ["صغير", "متوسط", "كبير"]
                        delegate: Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 36
                            radius: 18
                            color: root.iconSizeMode === index ? Theme.m3_secondaryContainer : Theme.m3_surfaceContainerHigh
                            Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 13; color: root.iconSizeMode === index ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant; font.weight: root.iconSizeMode === index ? Font.Bold : Font.Normal }
                            MouseArea {
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.iconSizeMode = index
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "عدد الأعمدة"; font.pixelSize: 13; color: Theme.m3_onSurfaceVariant; Layout.fillWidth: true }
                        Text { text: root.gridColumns; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_primary }
                    }
                    Slider { Layout.fillWidth: true; from: 2; to: 6; stepSize: 1; value: root.gridColumns; onMoved: root.gridColumns = value }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "شفافية بطاقة المجلد"; font.pixelSize: 13; color: Theme.m3_onSurfaceVariant; Layout.fillWidth: true }
                        Text { text: Math.round(root.folderOpacity * 100) + "%"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_primary }
                    }
                    Slider { Layout.fillWidth: true; from: 0.4; to: 1.0; value: root.folderOpacity; onMoved: root.folderOpacity = value }
                }
            }
        }
    }

    // ==========================================
    // ── تبويب السلوك ──
    // ==========================================
    Component {
        id: behaviorTabComponent

        ColumnLayout {
            Layout.fillWidth: true; spacing: 16

            SettingsCard {
                contentSpacing: 8

                Text { text: "التفاعل والتشغيل"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.bottomMargin: 8 }

                SettingsCheckBox {
                    text: "فتح بنقرة واحدة (بدلاً من نقرتين)"
                    checked: root.openOnSingleClick
                    onToggled: root.openOnSingleClick = checked
                }
                SettingsCheckBox {
                    text: "إغلاق المجلد تلقائياً عند تشغيل تطبيق"
                    checked: root.closeOnLaunch
                    onToggled: root.closeOnLaunch = checked
                }
                SettingsCheckBox {
                    text: "طلب تأكيد قبل حذف تطبيق من المجلد"
                    checked: root.confirmBeforeDelete
                    onToggled: root.confirmBeforeDelete = checked
                }
            }

            SettingsCard {
                contentSpacing: 8

                Text { text: "العرض والمعلومات"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.bottomMargin: 8 }

                SettingsCheckBox {
                    text: "إظهار أسماء التطبيقات في الشبكة"
                    checked: root.showAppNamesInGrid
                    onToggled: root.showAppNamesInGrid = checked
                }
                SettingsCheckBox {
                    text: "إظهار تلميحات (Tooltips) عند تمرير الماوس"
                    checked: root.showGenericNameTooltips
                    onToggled: root.showGenericNameTooltips = checked
                }
                SettingsCheckBox {
                    text: "إظهار شارة العدد (Badge) في الحالة المصغّرة"
                    checked: root.showCountBadgeCompact
                    onToggled: root.showCountBadgeCompact = checked
                }
                SettingsCheckBox {
                    text: "تقليل الحركة والأنيميشن (لتحسين الأداء)"
                    checked: root.reduceMotion
                    onToggled: root.reduceMotion = checked
                }
            }
        }
    }

    // ==========================================
    // ── تبويب الترتيب ──
    // ==========================================
    Component {
        id: sortTabComponent

        ColumnLayout {
            Layout.fillWidth: true; spacing: 16

            SettingsCard {
                Text { text: "طريقة فرز التطبيقات"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 8
                    Repeater {
                        model: [
                            { label: "يدوي (بالسحب والإفلات)", val: 0 },
                            { label: "أبجدي", val: 1 },
                            { label: "الأحدث استخدامًا", val: 2 },
                            { label: "الأكثر استخدامًا", val: 3 }
                        ]
                        delegate: Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 44
                            radius: 12
                            color: root.sortMode === modelData.val ? Theme.m3_primaryContainer : Theme.m3_surfaceContainerHigh
                            border.width: root.sortMode === modelData.val ? 1 : 0
                            border.color: Theme.m3_primary

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    font.pixelSize: 13; font.weight: root.sortMode === modelData.val ? Font.Bold : Font.Normal
                                    color: root.sortMode === modelData.val ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }
                                Text {
                                    visible: root.sortMode === modelData.val
                                    text: "󰄬"; font.pixelSize: 16; color: Theme.m3_primary
                                }
                            }
                            MouseArea {
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { root.sortMode = modelData.val; root.syncFolderApps() }
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.m3_outlineVariant; Layout.topMargin: 8; Layout.bottomMargin: 8 }

                SettingsCheckBox {
                    text: "عكس ترتيب العرض"
                    checked: root.reverseOrder
                    onToggled: { root.reverseOrder = checked; root.syncFolderApps() }
                }
            }
        }
    }

    // ==========================================
    // ── تبويب متقدم ──
    // ==========================================
    Component {
        id: advancedTabComponent

        ColumnLayout {
            Layout.fillWidth: true; spacing: 16

            SettingsCard {
                Text { text: "معلومات الحفظ والملفات"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface }

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 46
                    radius: 12; color: Theme.m3_surfaceContainer; border.width: 1; border.color: Theme.m3_outlineVariant
                    Text {
                        anchors.fill: parent; anchors.margins: 12
                        text: root.configPath
                        font.pixelSize: 11; color: Theme.m3_onSurfaceVariant; elide: Text.ElideMiddle; verticalAlignment: Text.AlignVCenter
                    }
                }

                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                    text: "معرّف المجلد الحالي: \"" + root.safeFolderId + "\""
                }

                ActionButton {
                    idleColor: Theme.m3_primaryContainer
                    hoverColor: Theme.m3_primary
                    idleTextColor: Theme.m3_onPrimaryContainer
                    hoverTextColor: Theme.m3_onPrimary
                    iconText: "󰆓"
                    label: "حفظ الإعدادات فوراً"
                    bold: true
                    onClicked: { root.forceSaveNow(); root.showStatus("تم الحفظ الفوري على القرص") }
                }
            }

            SettingsCard {
                Text { text: "تصدير واستيراد الإعدادات (JSON)"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface }

                RowLayout {
                    Layout.fillWidth: true; spacing: 12
                    ActionButton {
                        iconText: "󰈔"
                        label: "استخراج النص"
                        onClicked: { settingsTextArea.text = root.exportSettings(); root.showStatus("تم إنشاء النص بالأسفل") }
                    }
                    ActionButton {
                        iconText: "󰆒"
                        label: "تطبيق النص"
                        onClicked: root.importSettings(settingsTextArea.text)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 120
                    radius: 12; color: Theme.m3_surfaceContainer; border.width: 1; border.color: Theme.m3_outlineVariant
                    ScrollView {
                        anchors.fill: parent; anchors.margins: 10; clip: true
                        TextArea {
                            id: settingsTextArea
                            wrapMode: TextArea.Wrap; font.pixelSize: 11; color: Theme.m3_onSurface
                            selectByMouse: true; background: Item {}
                            placeholderText: "الصق إعدادات JSON هنا للاستيراد، أو انقر 'استخراج النص' للتصدير"
                        }
                    }
                }
            }

            SettingsCard {
                Text { text: "إحصائيات الاستخدام"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSurface }

                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 12; color: Theme.m3_onSurfaceVariant
                    text: {
                        const keys = Object.keys(root.appUsageCounts)
                        if (keys.length === 0) return "لا توجد بيانات استخدام مسجّلة بعد."
                        let total = 0
                        for (const k of keys) total += root.appUsageCounts[k]
                        return "عدد مرات التشغيل الكلي: " + total + " عبر " + keys.length + " تطبيق."
                    }
                }

                ActionButton {
                    hoverColor: Theme.m3_errorContainer
                    iconText: "󰃢"
                    label: "مسح الإحصائيات"
                    onClicked: { root.appUsageCounts = ({}); root.appLastUsed = ({}); root.showStatus("تم مسح الإحصائيات") }
                }
            }

            Rectangle {
                Layout.fillWidth: true; implicitHeight: advDangerCol.implicitHeight + 32
                radius: 16; color: Theme.m3_errorContainer; border.width: 1; border.color: Theme.m3_error
                ColumnLayout {
                    id: advDangerCol
                    anchors.fill: parent; anchors.margins: 16; spacing: 12

                    Text { text: "منطقة الخطر"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onErrorContainer }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 44; radius: 22
                        color: deleteFileM.containsMouse ? Theme.m3_error : "transparent"
                        border.width: 2; border.color: Theme.m3_error
                        Behavior on color { ColorAnimation { duration: 150 } }
                        RowLayout {
                            anchors.centerIn: parent; spacing: 8
                            Text { text: "󰆴"; font.pixelSize: 16; color: deleteFileM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                            Text { text: "حذف ملف الحفظ نهائياً"; font.pixelSize: 13; font.weight: Font.Bold; color: deleteFileM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                        }
                        MouseArea {
                            id: deleteFileM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.deleteSavedFile()
                        }
                    }
                }
            }
        } // نهاية تبويب متقدم
    }
}