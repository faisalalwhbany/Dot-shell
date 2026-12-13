// NotificationQuickSettings.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: root

    property bool open: false
    property string tab: "general"
    property bool confirmReset: false
    signal closeRequested()

    readonly property var tabDefs: [
        { k: "general",  t: qsTr("عام"),       i: "tune" },
        { k: "sound",    t: qsTr("الصوت"),     i: "volume_up" },
        { k: "popups",   t: qsTr("المنبثقات"), i: "picture_in_picture" },
        { k: "filters",  t: qsTr("الفلاتر"),   i: "filter_alt" },
        { k: "advanced", t: qsTr("متقدم"),     i: "settings_suggest" }
    ]

    readonly property var currentTabMeta: {
        for (let i = 0; i < tabDefs.length; i++) {
            if (tabDefs[i].k === tab) return tabDefs[i]
        }
        return tabDefs[0]
    }

    readonly property var ruleLabels: ({
        silence: qsTr("إسكات"), bundle: qsTr("إسكات وتجميع"), highlight: qsTr("إبراز"),
        highlightAlert: qsTr("إبراز وتنبيه"), block: qsTr("حظر")
    })
    readonly property var ruleIcons: [
        { k: "silence", i: "volume_off" }, { k: "bundle", i: "layers" },
        { k: "highlight", i: "star" }, { k: "highlightAlert", i: "notifications_active" },
        { k: "block", i: "block" }
    ]

    // قيم الخيارات
    readonly property var popupValues:   [2, 3, 4, 5, 6]
    readonly property var lowValues:     [2000, 4000, 7000, 10000]
    readonly property var lowLabels:     [qsTr("2 ث"), qsTr("4 ث"), qsTr("7 ث"), qsTr("10 ث")]
    readonly property var normalValues:  [4000, 7000, 10000, 15000]
    readonly property var normalLabels:  [qsTr("4 ث"), qsTr("7 ث"), qsTr("10 ث"), qsTr("15 ث")]
    readonly property var critValues:    [0, 30000, 60000, 300000]
    readonly property var critLabels:    [qsTr("لا ينتهي"), qsTr("30 ث"), qsTr("دقيقة"), qsTr("5 د")]
    readonly property var soundIds:      ["message-new-instant", "bell", "complete", "dialog-information"]
    readonly property var soundLabels:   [qsTr("رسالة"), qsTr("جرس"), qsTr("اكتمال"), qsTr("معلومة")]
    readonly property var levelValues:   [0, -3, -6, -12]
    readonly property var levelLabels:   ["100%", "70%", "50%", "25%"]
    readonly property var histValues:    [50, 100, 200, 500]
    readonly property var clearValues:   [0, 1, 6, 24, 72]
    readonly property var clearLabels:   [qsTr("معطّل"), qsTr("ساعة"), qsTr("6 س"), qsTr("يوم"), qsTr("3 أيام")]

    color: Theme.m3_surfaceContainerLowest || Theme.m3_surfaceContainerLow
    radius: 28
    border.width: 1
    border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.25)

    opacity: open ? 1 : 0
    scale: open ? 1 : 0.95
    visible: opacity > 0.01
    transformOrigin: Item.TopLeft
    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }

    onTabChanged: {
        flick.contentY = 0
        confirmReset = false
        tabAnim.restart()
    }
    onOpenChanged: if (!open) confirmReset = false

    Timer { id: confirmTimer; interval: 3000; onTriggered: root.confirmReset = false }

    // يمنع وصول النقرات للمحتوى الخلفي
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = true }

    // ═════════ مكوّنات M3 Expressive الداخلية ═════════

    // 1. عنوان قسم كبسولي تعبيري
    component SectionLabel: Item {
        property string text: ""
        property string icon: ""
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        Layout.topMargin: 6

        RowLayout {
            anchors.fill: parent
            layoutDirection: Qt.RightToLeft
            spacing: 8

            Rectangle {
                Layout.preferredHeight: 24
                Layout.preferredWidth: secRow.implicitWidth + 16
                radius: 12
                color: Qt.alpha(Theme.m3_primary, 0.14)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_primary, 0.22)

                RowLayout {
                    id: secRow
                    anchors.centerIn: parent
                    layoutDirection: Qt.RightToLeft
                    spacing: 5
                    MaterialSymbol {
                        visible: icon !== ""
                        icon: parent.parent.parent.parent.icon
                        size: 13
                        filled: true
                        color: Theme.m3_primary
                    }
                    Text {
                        text: parent.parent.parent.parent.text
                        font.pixelSize: 11
                        font.weight: Font.ExtraBold
                        color: Theme.m3_primary
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.2)
            }
        }
    }

    // 2. بطاقة إحصائيات سريعة
    component StatCell: Rectangle {
        id: stat
        property string icon: "notifications"
        property int value: 0
        property string label: ""

        Layout.fillWidth: true
        Layout.preferredHeight: 68
        radius: statMouse.containsMouse ? 16 : 22
        color: statMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
        border.width: 1
        border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.18)

        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        Behavior on color  { ColorAnimation  { duration: 150 } }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 2

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                layoutDirection: Qt.RightToLeft
                spacing: 4
                MaterialSymbol {
                    icon: stat.icon
                    size: 16
                    filled: stat.value > 0
                    color: stat.value > 0 ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.55)
                }
                Text {
                    text: stat.value
                    font.pixelSize: 15
                    font.weight: Font.ExtraBold
                    color: stat.value > 0 ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.65)
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: stat.label
                font.pixelSize: 10
                font.weight: Font.Bold
                color: Qt.alpha(Theme.m3_onSurface, 0.65)
            }
        }
        MouseArea { id: statMouse; anchors.fill: parent; hoverEnabled: true }
    }

    // 3. صف مفتاح تبديل M3 Expressive
    component ToggleRow: Rectangle {
        id: row
        property string icon: ""
        property string label: ""
        property string hint: ""
        property bool checked: false
        signal toggled(bool value)

        Layout.fillWidth: true
        Layout.preferredHeight: hint !== "" ? 64 : 56
        radius: rowMouse.pressed ? 14 : (rowMouse.containsMouse ? 18 : 24)
        color: row.checked
               ? Qt.tint(rowMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh,
                         Qt.alpha(Theme.m3_primary, 0.06))
               : (rowMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)
        scale: rowMouse.pressed ? 0.985 : 1.0
        border.width: row.checked ? 1 : 0
        border.color: Qt.alpha(Theme.m3_primary, 0.28)

        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        Behavior on color  { ColorAnimation  { duration: 150 } }
        Behavior on scale  { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            layoutDirection: Qt.RightToLeft
            spacing: 12

            // كبسولة الأيقونة المتشكلة
            Rectangle {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                radius: row.checked ? 12 : 19
                color: row.checked ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_onSurface, 0.07)
                Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation  { duration: 160 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: row.icon
                    size: 20
                    filled: row.checked
                    color: row.checked ? Theme.m3_onPrimaryContainer : Qt.alpha(Theme.m3_onSurface, 0.75)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: row.label
                    horizontalAlignment: Text.AlignRight
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.m3_onSurface
                    elide: Text.ElideLeft
                }
                Text {
                    Layout.fillWidth: true
                    visible: row.hint !== ""
                    text: row.hint
                    horizontalAlignment: Text.AlignRight
                    font.pixelSize: 11
                    color: Qt.alpha(Theme.m3_onSurface, 0.62)
                    elide: Text.ElideLeft
                }
            }

            // مفتاح M3 Expressive Switch مع أيقونة داخلية
            Rectangle {
                Layout.preferredWidth: 50
                Layout.preferredHeight: 30
                radius: 15
                color: row.checked ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                border.width: row.checked ? 0 : 2
                border.color: Theme.m3_outline
                Behavior on color { ColorAnimation { duration: 160 } }

                Rectangle {
                    id: thumb
                    readonly property real baseSize: row.checked ? 24 : 16
                    width: rowMouse.pressed ? 26 : baseSize
                    height: baseSize
                    radius: height / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: row.checked ? parent.width - width - 3 : (rowMouse.pressed ? 4 : 7)
                    color: row.checked ? Theme.m3_onPrimary : Theme.m3_outline

                    Behavior on x      { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    Behavior on width  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation  { duration: 150 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        visible: row.checked
                        icon: "check"
                        size: 14
                        color: Theme.m3_primary
                        scale: row.checked ? 1.0 : 0.4
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    }
                }
            }
        }
        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.toggled(!row.checked)
        }
    }

    // 4. محدد الساعات التعبيري
    component HourStepper: Rectangle {
        id: st
        property string label: ""
        property int value: 0
        signal changed(int v)

        Layout.fillWidth: true
        Layout.preferredHeight: 50
        radius: 22
        color: Theme.m3_surfaceContainerHigh

        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 16 }
            layoutDirection: Qt.RightToLeft
            spacing: 8

            MaterialSymbol {
                icon: "schedule"
                size: 18
                color: Theme.m3_primary
            }

            Text {
                Layout.fillWidth: true
                text: st.label
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 12
                font.weight: Font.Bold
                color: Theme.m3_onSurface
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: stepRow.implicitWidth + 10
                radius: 17
                color: Qt.alpha(Theme.m3_onSurface, 0.06)

                RowLayout {
                    id: stepRow
                    anchors.centerIn: parent
                    layoutDirection: Qt.RightToLeft
                    spacing: 4

                    // ★ M3Button
                    M3Button {
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28
                        variant: "tonal"
                        restBgOverride: Theme.m3_surfaceContainerHighest
                        icon: "add"; iconSize: 16
                        onClicked: st.changed((st.value + 1) % 24)
                    }
                    Text {
                        Layout.preferredWidth: 46
                        horizontalAlignment: Text.AlignHCenter
                        text: (st.value < 10 ? "0" : "") + st.value + ":00"
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                        color: Theme.m3_primary
                    }
                    M3Button {
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28
                        variant: "tonal"
                        restBgOverride: Theme.m3_surfaceContainerHighest
                        icon: "remove"; iconSize: 16
                        onClicked: st.changed((st.value + 23) % 24)
                    }
                }
            }
        }
    }

    // 5. كتلة خيارات M3 Segmented المتصلة
    component OptionBlock: Rectangle {
        id: ob
        property string label: ""
        property var options: []
        property var values: []
        property var icons: []
        property var current
        signal picked(var value)

        Layout.fillWidth: true
        Layout.preferredHeight: 86
        radius: 24
        color: Theme.m3_surfaceContainerHigh

        ColumnLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: ob.label
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 12
                font.weight: Font.Bold
                color: Theme.m3_onSurface
                elide: Text.ElideLeft
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                layoutDirection: Qt.RightToLeft
                spacing: 4

                Repeater {
                    model: ob.options.length
                    delegate: Rectangle {
                        required property int index
                        readonly property bool sel: ob.values[index] === ob.current
                        readonly property bool isFirst: index === 0
                        readonly property bool isLast: index === ob.options.length - 1

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        // حواف M3 Connected Segmented Buttons
                        topRightRadius: sel ? 16 : (isFirst ? 16 : 6)
                        bottomRightRadius: sel ? 16 : (isFirst ? 16 : 6)
                        topLeftRadius: sel ? 16 : (isLast ? 16 : 6)
                        bottomLeftRadius: sel ? 16 : (isLast ? 16 : 6)

                        color: sel ? Theme.m3_primaryContainer
                                   : (segMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Qt.alpha(Theme.m3_onSurface, 0.06))
                        scale: segMouse.pressed ? 0.95 : 1.0

                        Behavior on topRightRadius    { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on topLeftRadius     { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on bottomLeftRadius  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on color             { ColorAnimation  { duration: 150 } }
                        Behavior on scale             { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

                        M3Ripple {
                            id: segRipple
                            color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            duration: 320
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            layoutDirection: Qt.RightToLeft
                            spacing: 4

                            MaterialSymbol {
                                visible: sel || (ob.icons && index < ob.icons.length && ob.icons[index] !== "")
                                icon: (ob.icons && index < ob.icons.length && ob.icons[index] !== "") ? ob.icons[index] : "check"
                                size: 14
                                filled: sel
                                color: sel ? Theme.m3_onPrimaryContainer : Qt.alpha(Theme.m3_onSurface, 0.75)
                            }
                            Text {
                                text: ob.options[index]
                                font.pixelSize: 11
                                font.weight: sel ? Font.ExtraBold : Font.Bold
                                color: sel ? Theme.m3_onPrimaryContainer : Qt.alpha(Theme.m3_onSurface, 0.8)
                            }
                        }

                        MouseArea {
                            id: segMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => segRipple.trigger(m.x, m.y)
                            onClicked: ob.picked(ob.values[index])
                        }
                    }
                }
            }
        }
    }

    // 6. زر إجراء تعبيري  ★ أصبح غلافاً رقيقاً فوق M3Button (نفس الواجهة: icon / label / tone / clicked)
    component ActionButton: M3Button {
        property string tone: "neutral" // primary | danger | neutral
        Layout.fillWidth: true
        Layout.preferredHeight: 46
        variant: tone === "primary" ? "filled" : (tone === "danger" ? "danger" : "tonal")
        iconSize: 18
    }

    // 7. محرر الكلمات المفتاحية التعبيري
    component KeywordEditor: Rectangle {
        id: ke
        property string icon: "label"
        property string title: ""
        property string hint: ""
        property var words: []
        property color chipBg: Theme.m3_secondaryContainer
        property color chipFg: Theme.m3_onSecondaryContainer
        signal addWord(string word)
        signal removeWord(string word)

        Layout.fillWidth: true
        implicitHeight: keCol.implicitHeight + 24
        radius: 24
        color: Theme.m3_surfaceContainerHigh

        function submitWord() {
            const w = kwInput.text.trim()
            if (w !== "") {
                ke.addWord(w)
                kwInput.text = ""
            }
        }

        ColumnLayout {
            id: keCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Qt.RightToLeft
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: 10
                    color: ke.chipBg
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: ke.icon
                        size: 17
                        filled: true
                        color: ke.chipFg
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: ke.title
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: ke.hint !== ""
                        text: ke.hint
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 10
                        color: Qt.alpha(Theme.m3_onSurface, 0.6)
                        elide: Text.ElideLeft
                    }
                }
            }

            // حقل إضافة كلمة جديدة
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: kwInput.activeFocus ? 12 : 19
                color: Theme.m3_surfaceContainerHighest
                border.width: kwInput.activeFocus ? 1.5 : 0
                border.color: Theme.m3_primary
                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                RowLayout {
                    anchors { fill: parent; leftMargin: 6; rightMargin: 12 }
                    layoutDirection: Qt.RightToLeft
                    spacing: 6

                    TextInput {
                        id: kwInput
                        Layout.fillWidth: true
                        font.pixelSize: 12
                        color: Theme.m3_onSurface
                        horizontalAlignment: TextInput.AlignRight
                        clip: true
                        Keys.onReturnPressed: ke.submitWord()

                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !kwInput.text && !kwInput.activeFocus
                            text: qsTr("أضف كلمة ثم اضغط Enter...")
                            font.pixelSize: 11
                            color: Qt.alpha(Theme.m3_onSurface, 0.45)
                        }
                    }

                    // ★ M3Button
                    M3Button {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        variant: "subtle"
                        icon: "add"
                        iconSize: 16
                        active: kwInput.text.trim() !== ""
                        activeBgOverride: Theme.m3_primary
                        activeFgOverride: Theme.m3_onPrimary
                        onClicked: ke.submitWord()
                    }
                }
            }

            // قائمة الكلمات المضافة
            Flow {
                Layout.fillWidth: true
                visible: ke.words && ke.words.length > 0
                layoutDirection: Qt.RightToLeft
                spacing: 6

                Repeater {
                    model: ke.words
                    delegate: Rectangle {
                        required property var modelData
                        height: 28
                        width: kwChipRow.implicitWidth + 16
                        clip: true
                        radius: kwChipMouse.pressed ? 8 : (kwChipMouse.containsMouse ? 9 : 14)
                        color: kwChipMouse.containsMouse ? Theme.m3_errorContainer : ke.chipBg
                        Behavior on radius { SpringAnimation { spring: 4.4; damping: 0.48; epsilon: 0.05 } }
                        Behavior on color  { ColorAnimation  { duration: 140 } }

                        M3Ripple {
                            id: kwChipRipple
                            color: kwChipMouse.containsMouse ? Theme.m3_onErrorContainer : ke.chipFg
                            duration: 300
                        }

                        RowLayout {
                            id: kwChipRow
                            anchors.centerIn: parent
                            layoutDirection: Qt.RightToLeft
                            spacing: 4
                            Text {
                                text: modelData
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: kwChipMouse.containsMouse ? Theme.m3_onErrorContainer : ke.chipFg
                            }
                            MaterialSymbol {
                                icon: "close"
                                size: 13
                                color: kwChipMouse.containsMouse ? Theme.m3_onErrorContainer : ke.chipFg
                            }
                        }
                        MouseArea {
                            id: kwChipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => kwChipRipple.trigger(m.x, m.y)
                            onClicked: ke.removeWord(modelData)
                        }
                    }
                }
            }
        }
    }

    // ═════════ المحتوى الرئيسي ═════════
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // ==================== الترويسة التعبيرية (M3 Expressive Header Card) ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            radius: 24
            color: Theme.m3_surfaceContainerLow || Theme.m3_surfaceContainer
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.16)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 12
                layoutDirection: Qt.RightToLeft
                spacing: 10

                // كبسولة الأيقونة الديناميكية حسب التبويب
                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 12
                    color: Theme.m3_primaryContainer

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: root.currentTabMeta.i
                        size: 20
                        filled: true
                        animateChange: true
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                ColumnLayout {
                    spacing: 1
                    Layout.alignment: Qt.AlignVCenter
                    Text {
                        text: qsTr("إعدادات الإشعارات")
                        font.pixelSize: 15
                        font.weight: Font.ExtraBold
                        color: Theme.m3_onSurface
                        horizontalAlignment: Text.AlignRight
                    }
                    Text {
                        text: root.currentTabMeta.t
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: Theme.m3_primary
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Item { Layout.fillWidth: true }

                // ★ M3Button
                M3Button {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    variant: "subtleDanger"
                    icon: "close"
                    iconSize: 18
                    tooltip: qsTr("إغلاق الإعدادات")
                    tooltipBelow: true
                    onClicked: root.closeRequested()
                }
            }
        }

        // ==================== شريط التبويبات الكبسولي (M3 Segmented Tab Bar) ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 26
            color: Theme.m3_surfaceContainerLow || Theme.m3_surfaceContainer
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.16)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 4
                layoutDirection: Qt.RightToLeft
                spacing: 4

                Repeater {
                    model: root.tabDefs
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool sel: root.tab === modelData.k
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        radius: sel ? 22 : (tabMouse.pressed ? 12 : (tabMouse.containsMouse ? 18 : 16))
                        color: sel ? Theme.m3_secondaryContainer
                                   : (tabMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
                        scale: tabMouse.pressed ? 0.94 : 1.0

                        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on scale  { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }

                        M3Ripple {
                            id: tabRipple
                            color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                            duration: 340
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2
                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                icon: modelData.i
                                size: 20
                                filled: sel
                                color: sel ? Theme.m3_onSecondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.68)
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.t
                                font.pixelSize: 10
                                font.weight: sel ? Font.ExtraBold : Font.Medium
                                color: sel ? Theme.m3_onSecondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.72)
                            }
                        }
                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => tabRipple.trigger(m.x, m.y)
                            onClicked: root.tab = modelData.k
                        }
                    }
                }
            }
        }

        // ==================== منطقة التمرير ====================
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ParallelAnimation {
                id: tabAnim
                NumberAnimation { target: body; property: "opacity"; from: 0.0; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: body; property: "y";       from: 10;  to: 0;   duration: 240; easing.type: Easing.OutQuint }
            }

            ColumnLayout {
                id: body
                width: flick.width
                spacing: 8

                // ───────────── 1. عام ─────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.tab === "general"
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        layoutDirection: Qt.RightToLeft
                        spacing: 6
                        StatCell { icon: "notifications";     value: NotificationService.notifCount;  label: qsTr("حالية") }
                        StatCell { icon: "history";           value: NotificationService.logCount;    label: qsTr("السجل") }
                        StatCell { icon: "mark_email_unread"; value: NotificationService.unreadCount; label: qsTr("غير مقروءة") }
                        StatCell { icon: "keep";              value: NotificationService.pinnedCount || 0; label: qsTr("مثبتة") }
                    }

                    SectionLabel { text: qsTr("السلوك والعرض"); icon: "Auto_awesome" }

                    ToggleRow {
                        icon: "layers"
                        label: qsTr("التجميع التلقائي")
                        hint: qsTr("تجميع الاجتماعي والعروض والأخبار")
                        checked: NotificationService.autoBundle
                        onToggled: (v) => NotificationService.autoBundle = v
                    }
                    ToggleRow {
                        icon: "image"
                        label: qsTr("معاينة الصور")
                        hint: qsTr("عرض المرفقات والصور داخل الإشعار")
                        checked: NotificationService.showImagePreviews
                        onToggled: (v) => NotificationService.showImagePreviews = v
                    }
                    ToggleRow {
                        icon: "password"
                        label: qsTr("كشف رموز التحقق (OTP)")
                        hint: qsTr("إظهار شارة نسخ سريع للرموز")
                        checked: NotificationService.otpDetection
                        onToggled: (v) => NotificationService.otpDetection = v
                    }
                    ToggleRow {
                        icon: "view_compact"
                        label: qsTr("بطاقات مدمجة")
                        hint: qsTr("تقليل ارتفاع بطاقات الإشعارات")
                        checked: NotificationService.compactCards
                        onToggled: (v) => NotificationService.compactCards = v
                    }
                    ToggleRow {
                        icon: "mark_email_read"
                        label: qsTr("تعليم كمقروء عند الفتح")
                        checked: NotificationService.markReadOnOpen
                        onToggled: (v) => NotificationService.markReadOnOpen = v
                    }

                    SectionLabel { text: qsTr("عدم الإزعاج المجدول"); icon: "bedtime" }

                    ToggleRow {
                        icon: "schedule"
                        label: qsTr("تفعيل الجدولة")
                        hint: NotificationService.scheduleActive ? qsTr("نشطة الآن") : qsTr("كتم تلقائي في أوقات محددة")
                        checked: NotificationService.dndScheduleEnabled
                        onToggled: (v) => NotificationService.dndScheduleEnabled = v
                    }
                    HourStepper {
                        visible: NotificationService.dndScheduleEnabled
                        label: qsTr("من الساعة")
                        value: NotificationService.dndScheduleStart
                        onChanged: (v) => NotificationService.dndScheduleStart = v
                    }
                    HourStepper {
                        visible: NotificationService.dndScheduleEnabled
                        label: qsTr("إلى الساعة")
                        value: NotificationService.dndScheduleEnd
                        onChanged: (v) => NotificationService.dndScheduleEnd = v
                    }
                }

                // ───────────── 2. الصوت ─────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.tab === "sound"
                    spacing: 8

                    SectionLabel { text: qsTr("التنبيهات الصوتية"); icon: "music_note" }

                    ToggleRow {
                        icon: "volume_up"
                        label: qsTr("صوت الإشعارات")
                        hint: qsTr("تشغيل نغمة عند وصول إشعار جديد")
                        checked: NotificationService.soundEnabled
                        onToggled: (v) => NotificationService.soundEnabled = v
                    }
                    ToggleRow {
                        icon: "do_not_disturb_on"
                        label: qsTr("تخفيف التكرار الذكي")
                        hint: qsTr("خفض الصوت تدريجياً عند توالي إشعارات التطبيق نفسه")
                        checked: NotificationService.soundCooldown
                        onToggled: (v) => NotificationService.soundCooldown = v
                    }

                    OptionBlock {
                        label: qsTr("نغمة الإشعار")
                        options: root.soundLabels
                        values: root.soundIds
                        current: NotificationService.soundId
                        onPicked: (v) => NotificationService.soundId = v
                    }
                    OptionBlock {
                        label: qsTr("مستوى الصوت")
                        options: root.levelLabels
                        values: root.levelValues
                        current: NotificationService.soundLevelDb
                        onPicked: (v) => NotificationService.soundLevelDb = v
                    }

                    ActionButton {
                        Layout.topMargin: 4
                        icon: "play_arrow"
                        label: qsTr("تجربة النغمة الحالية")
                        tone: "primary"
                        onClicked: NotificationService.previewSound()
                    }
                }

                // ───────────── 3. المنبثقات ─────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.tab === "popups"
                    spacing: 8

                    SectionLabel { text: qsTr("سلوك المنبثقات"); icon: "pip" }

                    ToggleRow {
                        icon: "pause_circle"
                        label: qsTr("إيقاف المنبثقات مؤقتاً")
                        hint: qsTr("تبقى المنبثقات ظاهرة حتى تُستأنف")
                        checked: NotificationService.popupsPaused
                        onToggled: (v) => NotificationService.popupsPaused = v
                    }
                    ToggleRow {
                        icon: "stacks"
                        label: qsTr("دمج منبثقات التطبيق الواحد")
                        checked: NotificationService.groupPopups
                        onToggled: (v) => NotificationService.groupPopups = v
                    }
                    ToggleRow {
                        icon: "timer"
                        label: qsTr("احترام مهلة التطبيق")
                        hint: qsTr("استخدام المدة التي يطلبها التطبيق إن وُجدت")
                        checked: NotificationService.respectAppTimeout
                        onToggled: (v) => NotificationService.respectAppTimeout = v
                    }
                    ToggleRow {
                        icon: "priority_high"
                        label: qsTr("الحرجة تتجاوز الكتم")
                        hint: qsTr("إظهار الإشعارات الحرجة حتى أثناء عدم الإزعاج")
                        checked: NotificationService.criticalBypassDnd
                        onToggled: (v) => NotificationService.criticalBypassDnd = v
                    }

                    SectionLabel { text: qsTr("العدد والمدة الزمنية"); icon: "hourglass_top" }

                    OptionBlock {
                        label: qsTr("أقصى عدد للمنبثقات المتزامنة")
                        options: root.popupValues.map(v => String(v))
                        values: root.popupValues
                        current: NotificationService.maxPopups
                        onPicked: (v) => NotificationService.maxPopups = v
                    }
                    OptionBlock {
                        label: qsTr("مدة الإشعارات منخفضة الأهمية")
                        options: root.lowLabels
                        values: root.lowValues
                        current: NotificationService.timeoutLow
                        onPicked: (v) => NotificationService.timeoutLow = v
                    }
                    OptionBlock {
                        label: qsTr("مدة الإشعارات العادية")
                        options: root.normalLabels
                        values: root.normalValues
                        current: NotificationService.timeoutNormal
                        onPicked: (v) => NotificationService.timeoutNormal = v
                    }
                    OptionBlock {
                        label: qsTr("مدة الإشعارات الحرجة")
                        options: root.critLabels
                        values: root.critValues
                        current: NotificationService.timeoutCritical
                        onPicked: (v) => NotificationService.timeoutCritical = v
                    }
                }

                // ───────────── 4. الفلاتر ─────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.tab === "filters"
                    spacing: 8

                    SectionLabel { text: qsTr("تصفية الكلمات المفتاحية"); icon: "key" }

                    KeywordEditor {
                        icon: "block"
                        title: qsTr("كلمات للإخفاء")
                        hint: qsTr("أي إشعار يحتوي إحداها يُنقل إلى الصامتة أو يُحظر")
                        words: NotificationService.blockedKeywords
                        chipBg: Theme.m3_errorContainer
                        chipFg: Theme.m3_onErrorContainer
                        onAddWord: (w) => NotificationService.addKeyword("block", w)
                        onRemoveWord: (w) => NotificationService.removeKeyword("block", w)
                    }
                    OptionBlock {
                        label: qsTr("إجراء الكلمات المخفية")
                        options: [qsTr("إخفاء بصمت"), qsTr("حظر كامل")]
                        icons: ["notifications_paused", "block"]
                        values: ["silence", "block"]
                        current: NotificationService.keywordBlockMode
                        onPicked: (v) => NotificationService.keywordBlockMode = v
                    }
                    KeywordEditor {
                        icon: "label_important"
                        title: qsTr("كلمات ذات أولوية")
                        hint: qsTr("تُنقل الإشعارات المطابقة إلى المحادثات وتظهر في وضع الأهم فقط")
                        words: NotificationService.priorityKeywords
                        chipBg: Theme.m3_primaryContainer
                        chipFg: Theme.m3_onPrimaryContainer
                        onAddWord: (w) => NotificationService.addKeyword("priority", w)
                        onRemoveWord: (w) => NotificationService.removeKeyword("priority", w)
                    }

                    // قواعد التطبيقات
                    SectionLabel { text: qsTr("قواعد التطبيقات المخصصة"); icon: "rule" }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        radius: 20
                        visible: Object.keys(NotificationService.appRules).length === 0
                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)

                        Text {
                            anchors.centerIn: parent
                            text: qsTr("لا توجد قواعد حالياً. أضفها من تفاصيل أي إشعار.")
                            font.pixelSize: 11
                            color: Qt.alpha(Theme.m3_onSurface, 0.6)
                        }
                    }

                    SegmentedList {
                        id: appRulesList
                        Layout.fillWidth: true
                        visible: Object.keys(NotificationService.appRules).length > 0
                        model: Object.keys(NotificationService.appRules)

                        itemHeight: 58
                        outerRadius: 20
                        innerRadius: 4
                        hoverInner: 12
                        spacing: 2
                        interactive: false
                        Layout.preferredHeight: count > 0 ? (count * itemHeight + (count - 1) * spacing) : 0

                        itemContent: RowLayout {
                            id: ruleRow
                            property var itemData: ""
                            readonly property string cur: NotificationService.appRules[itemData] ?? ""

                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 14
                            layoutDirection: Qt.RightToLeft
                            spacing: 8

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: ruleRow.itemData
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.ruleLabels[ruleRow.cur] ?? ""
                                    horizontalAlignment: Text.AlignRight
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.m3_tertiary
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 34
                                Layout.preferredWidth: ruleSegRow.implicitWidth + 8
                                radius: 17
                                color: Qt.alpha(Theme.m3_onSurface, 0.06)

                                Row {
                                    id: ruleSegRow
                                    anchors.centerIn: parent
                                    layoutDirection: Qt.RightToLeft
                                    spacing: 2

                                    Repeater {
                                        model: root.ruleIcons
                                        delegate: M3Button {
                                            required property var modelData
                                            readonly property bool on: ruleRow.cur === modelData.k
                                            width: 28; height: 28
                                            variant: "ghost"
                                            icon: modelData.i
                                            iconSize: 15
                                            tooltip: root.ruleLabels[modelData.k]
                                            active: on
                                            filledIcon: on
                                            activeBgOverride: modelData.k === "block" ? Theme.m3_errorContainer : Theme.m3_tertiaryContainer
                                            activeFgOverride: modelData.k === "block" ? Theme.m3_onErrorContainer : Theme.m3_onTertiaryContainer
                                            onClicked: NotificationService.setRule(ruleRow.itemData, on ? "" : modelData.k)
                                        }
                                    }
                                }
                            }

                            M3Button {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                variant: "subtleDanger"
                                icon: "delete"
                                iconSize: 16
                                tooltip: qsTr("حذف القاعدة")
                                onClicked: NotificationService.setRule(ruleRow.itemData, "")
                            }
                        }
                    }

                    // التطبيقات المكتومة
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        layoutDirection: Qt.RightToLeft
                        visible: NotificationService.mutedApps.length > 0
                        SectionLabel { Layout.topMargin: 0; text: qsTr("التطبيقات المكتومة"); icon: "notifications_off" }

                        // ★ M3Button
                        M3Button {
                            Layout.preferredHeight: 26
                            variant: "subtleDanger"
                            label: qsTr("إلغاء الكل")
                            onClicked: NotificationService.clearMutedApps()
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        visible: NotificationService.mutedApps.length > 0
                        layoutDirection: Qt.RightToLeft
                        spacing: 6

                        Repeater {
                            model: NotificationService.mutedApps
                            delegate: Rectangle {
                                required property var modelData
                                height: 32
                                width: chipRow.implicitWidth + 18
                                clip: true
                                radius: chipMouse.pressed ? 8 : (chipMouse.containsMouse ? 10 : 16)
                                color: chipMouse.containsMouse ? Theme.m3_errorContainer : Theme.m3_secondaryContainer
                                Behavior on radius { SpringAnimation { spring: 4.4; damping: 0.48; epsilon: 0.05 } }
                                Behavior on color  { ColorAnimation  { duration: 140 } }

                                M3Ripple {
                                    id: chipRipple
                                    color: chipMouse.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                                    duration: 300
                                }

                                RowLayout {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    layoutDirection: Qt.RightToLeft
                                    spacing: 5
                                    MaterialSymbol {
                                        icon: chipMouse.containsMouse ? "notifications" : "notifications_off"
                                        size: 14
                                        color: chipMouse.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                                    }
                                    Text {
                                        text: modelData
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                        color: chipMouse.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                                    }
                                }
                                MouseArea {
                                    id: chipMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => chipRipple.trigger(m.x, m.y)
                                    onClicked: NotificationService.unmuteApp(modelData)
                                }
                            }
                        }
                    }
                }

                // ───────────── 5. متقدم ─────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.tab === "advanced"
                    spacing: 8

                    SectionLabel { text: qsTr("السجل والتنظيف التلقائي"); icon: "auto_delete" }

                    OptionBlock {
                        label: qsTr("أقصى حجم للسجل المحفوظ")
                        options: root.histValues.map(v => String(v))
                        values: root.histValues
                        current: NotificationService.maxHistory
                        onPicked: (v) => NotificationService.maxHistory = v
                    }
                    OptionBlock {
                        label: qsTr("حذف الإشعارات القديمة تلقائياً (غير المثبتة)")
                        options: root.clearLabels
                        values: root.clearValues
                        current: NotificationService.autoClearHours
                        onPicked: (v) => NotificationService.autoClearHours = v
                    }

                    SectionLabel { text: qsTr("اختبار ومعاينة"); icon: "science" }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8
                        layoutDirection: Qt.RightToLeft

                        ActionButton {
                            icon: "notifications_active"
                            label: qsTr("إشعار تجريبي")
                            tone: "primary"
                            onClicked: NotificationService.sendTestNotification(false)
                        }
                        ActionButton {
                            icon: "warning"
                            label: qsTr("إشعار حرج")
                            onClicked: NotificationService.sendTestNotification(true)
                        }
                    }

                    SectionLabel { text: qsTr("إدارة البيانات والضبط"); icon: "build" }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8
                        layoutDirection: Qt.RightToLeft

                        ActionButton {
                            icon: "mark_email_read"
                            label: qsTr("تعليم الكل كمقروء")
                            onClicked: NotificationService.markAllRead()
                        }
                        ActionButton {
                            icon: "delete_sweep"
                            label: qsTr("مسح السجل")
                            tone: "danger"
                            onClicked: NotificationService.clearHistoryLog()
                        }
                        ActionButton {
                            icon: "rule"
                            label: qsTr("مسح كل القواعد")
                            tone: "danger"
                            onClicked: NotificationService.clearRules()
                        }
                        ActionButton {
                            icon: root.confirmReset ? "warning" : "restart_alt"
                            label: root.confirmReset ? qsTr("اضغط للتأكيد") : qsTr("استعادة الإعدادات")
                            tone: "danger"
                            active: root.confirmReset
                            onClicked: {
                                if (root.confirmReset) {
                                    NotificationService.resetPrefs()
                                    root.confirmReset = false
                                    confirmTimer.stop()
                                } else {
                                    root.confirmReset = true
                                    confirmTimer.restart()
                                }
                            }
                        }
                    }
                }

                Item { Layout.preferredHeight: 10 }
            }
        }
    }
}