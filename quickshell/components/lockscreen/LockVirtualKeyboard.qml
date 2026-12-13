// components/lockscreen/LockVirtualKeyboard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules

Rectangle {
    id: lockKb

    required property var context
    property bool open: false
    property string lang: "en"      // "en" | "ar"
    property bool shiftActive: false
    property bool capsLock: false
    property bool symbolsMode: false
    property bool numpadOpen: false // حالة إظهار أو إخفاء لوحة الأرقام Numpad

    signal interacted()
    signal closeRequested()

    width: Math.min(parent.width - 32, numpadOpen ? 560 : 1080)
    height: open ? (kbCol.implicitHeight + 24) : 0
    radius: 30
    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.96)
    border.width: 1.5
    border.color: Qt.alpha(Theme.m3_primary, 0.35)
    clip: true
    visible: height > 2
    opacity: open ? 1.0 : 0.0

    Behavior on width   { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
    Behavior on height  { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
    Behavior on opacity { NumberAnimation { duration: 180 } }

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 1.0
        shadowVerticalOffset: 10
        shadowColor: Qt.rgba(0, 0, 0, 0.55)
    }

    // منع نقرات لوحة المفاتيح من التسرب إلى خلفية شاشة القفل
    MouseArea {
        anchors.fill: parent
        onClicked: lockKb.interacted()
    }

    readonly property var numRow: [
        { n: "1", s: "!" }, { n: "2", s: "@" }, { n: "3", s: "#" }, { n: "4", s: "$" },
        { n: "5", s: "%" }, { n: "6", s: "^" }, { n: "7", s: "&" }, { n: "8", s: "*" },
        { n: "9", s: "(" }, { n: "0", s: ")" }, { n: "-", s: "_" }, { n: "=", s: "+" }
    ]

    readonly property var enRow1: ["q","w","e","r","t","y","u","i","o","p","[","]"]
    readonly property var enRow2: ["a","s","d","f","g","h","j","k","l",";","'"]
    readonly property var enRow3: ["z","x","c","v","b","n","m",",",".","/"]

    readonly property var arRow1: ["ض","ص","ث","ق","ف","غ","ع","ه","خ","ح","ج","د"]
    readonly property var arRow2: ["ش","س","ي","ب","ل","ا","ت","ن","م","ك","ط"]
    readonly property var arRow3: ["ئ","ء","ؤ","ر","لا","ى","ة","و","ز","ظ"]

    readonly property var symRow1: ["!","@","#","$","%","^","&","*","(",")","_","+"]
    readonly property var symRow2: ["~","`","|","\\","{","}","[","]",":","\"","?"]
    readonly property var symRow3: ["<",">","/","=","-",".",",",";","'","€"]

    readonly property var r1: symbolsMode ? symRow1 : (lang === "ar" ? arRow1 : enRow1)
    readonly property var r2: symbolsMode ? symRow2 : (lang === "ar" ? arRow2 : enRow2)
    readonly property var r3: symbolsMode ? symRow3 : (lang === "ar" ? arRow3 : enRow3)

    function appendChar(ch) {
        if (context.unlockInProgress || context.lockoutRemaining > 0 || context.unlockSuccess) return
        const shifted = shiftActive || capsLock
        const out = (!symbolsMode && !numpadOpen && lang === "en" && shifted) ? ch.toUpperCase() : ch
        context.currentText += out
        if (shiftActive && !capsLock) shiftActive = false
        interacted()
    }

    ColumnLayout {
        id: kbCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 8
        LayoutMirroring.enabled: false

        // ══════ الشريط العلوي: اللغة + الرموز + زر إظهار/إخفاء Numpad + المسح والإغلاق ══════
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            // تبديل اللغة
            Rectangle {
                visible: !lockKb.numpadOpen
                height: 34; width: 64; radius: 17
                color: Theme.m3_primaryContainer
                Text {
                    anchors.centerIn: parent
                    text: lockKb.lang === "ar" ? "عربي" : "EN"
                    font.pixelSize: 12; font.weight: Font.Black
                    color: Theme.m3_onPrimaryContainer
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        lockKb.symbolsMode = false
                        lockKb.lang = (lockKb.lang === "ar" ? "en" : "ar")
                        lockKb.interacted()
                    }
                }
            }

            // تبديل الرموز
            Rectangle {
                visible: !lockKb.numpadOpen
                height: 34; width: 68; radius: 17
                color: lockKb.symbolsMode ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.08)
                Text {
                    anchors.centerIn: parent
                    text: lockKb.symbolsMode ? "ABC" : "#+="
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: lockKb.symbolsMode ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { lockKb.symbolsMode = !lockKb.symbolsMode; lockKb.interacted() }
                }
            }

            // ── زر إظهار أو إخفاء لوحة الأرقام (Numpad Toggle Button) ──
            Rectangle {
                height: 34
                width: npToggleRow.implicitWidth + 24
                radius: 17
                color: lockKb.numpadOpen ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_onSurface, 0.08)
                border.width: lockKb.numpadOpen ? 1 : 0
                border.color: Qt.alpha(Theme.m3_tertiary, 0.45)

                Row {
                    id: npToggleRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: lockKb.numpadOpen ? "󰌌" : "󰇄"
                        font.pixelSize: 16
                        color: lockKb.numpadOpen ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: lockKb.numpadOpen
                              ? (lockKb.context.lang === "ar" ? "الأحرف" : "ABC")
                              : "123"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: lockKb.numpadOpen ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        lockKb.numpadOpen = !lockKb.numpadOpen
                        lockKb.interacted()
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: lockKb.context.username
                font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_onSurfaceVariant
            }

            Item { Layout.fillWidth: true }

            // مسح حقل كلمة المرور بالكامل
            Rectangle {
                height: 34; width: 68; radius: 17
                color: Qt.alpha(Theme.m3_error, 0.14)
                Text {
                    anchors.centerIn: parent
                    text: lockKb.context.lang === "ar" ? "مسح" : "Clear"
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: Theme.m3_error
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { lockKb.context.currentText = ""; lockKb.interacted() }
                }
            }

            // زر إخفاء لوحة المفاتيح
            Rectangle {
                height: 34; width: 42; radius: 17
                color: Qt.alpha(Theme.m3_onSurface, 0.10)
                Text {
                    anchors.centerIn: parent
                    text: "󰌐"
                    font.pixelSize: 18
                    color: Theme.m3_onSurface
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: lockKb.closeRequested()
                }
            }
        }

        // ══════ وضع 1: لوحة الأرقام الكبيرة (Numpad View) ══════
        RowLayout {
            visible: lockKb.numpadOpen
            Layout.fillWidth: true
            spacing: 8

            // شبكة الأرقام (0-9 + . و -)
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 8
                rowSpacing: 8

                Repeater {
                    model: ["1","2","3","4","5","6","7","8","9",".","0","-"]
                    delegate: Rectangle {
                        id: npBtn
                        required property string modelData
                        readonly property bool isDigit: "0123456789".indexOf(modelData) !== -1

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 56
                        radius: npMouse.containsPress ? 18 : 14
                        scale: npMouse.containsPress ? 0.94 : 1.0
                        color: npMouse.containsPress
                               ? Theme.m3_primary
                               : (isDigit ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer)

                        Behavior on scale  { NumberAnimation { duration: 120 } }
                        Behavior on radius { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: npBtn.isDigit ? lockKb.context.digits(npBtn.modelData) : npBtn.modelData
                            font.pixelSize: 23
                            font.weight: Font.Bold
                            color: npMouse.containsPress
                                   ? Theme.m3_onPrimary
                                   : (npBtn.isDigit ? Theme.m3_onSurface : Theme.m3_onSecondaryContainer)
                        }

                        MouseArea {
                            id: npMouse
                            anchors.fill: parent
                            onClicked: lockKb.appendChar(npBtn.modelData)
                        }
                    }
                }
            }

            // عمود التحكم الجانبي للـ Numpad (مسح / مسافة / دخول)
            ColumnLayout {
                Layout.preferredWidth: 132
                Layout.fillWidth: false
                spacing: 8

                // Backspace مع تكرار
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: npBsMouse.containsPress ? 18 : 14
                    scale: npBsMouse.containsPress ? 0.94 : 1.0
                    color: npBsMouse.containsPress ? Theme.m3_errorContainer : Theme.m3_secondaryContainer
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰁮"
                        font.pixelSize: 22
                        color: npBsMouse.containsPress ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                    }
                    Timer { interval: 380; running: npBsMouse.containsPress; onTriggered: npBsRep.start() }
                    Timer {
                        id: npBsRep
                        interval: 55; repeat: true
                        onTriggered: {
                            if (npBsMouse.containsPress) lockKb.context.currentText = lockKb.context.currentText.slice(0, -1)
                            else stop()
                        }
                    }
                    MouseArea {
                        id: npBsMouse
                        anchors.fill: parent
                        onClicked: {
                            lockKb.context.currentText = lockKb.context.currentText.slice(0, -1)
                            lockKb.interacted()
                        }
                    }
                }

                // زر Space
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: npSpMouse.containsPress ? 18 : 14
                    scale: npSpMouse.containsPress ? 0.94 : 1.0
                    color: npSpMouse.containsPress ? Theme.m3_primary : Theme.m3_secondaryContainer
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: lockKb.context.lang === "ar" ? "مسافة" : "Space"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: npSpMouse.containsPress ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                    }
                    MouseArea { id: npSpMouse; anchors.fill: parent; onClicked: lockKb.appendChar(" ") }
                }

                // زر الدخول Unlock (ممتد بارتفاع صفين)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 120
                    radius: 26
                    scale: npUnlockMouse.containsPress ? 0.95 : 1.0
                    color: Theme.m3_primary
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰌑"
                            font.pixelSize: 24
                            color: Theme.m3_onPrimary
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: lockKb.context.lang === "ar" ? "دخول" : "Unlock"
                            font.pixelSize: 13
                            font.weight: Font.Black
                            color: Theme.m3_onPrimary
                        }
                    }

                    MouseArea {
                        id: npUnlockMouse
                        anchors.fill: parent
                        onClicked: {
                            lockKb.interacted()
                            lockKb.context.tryUnlock()
                        }
                    }
                }
            }
        }

        // ══════ وضع 2: لوحة المفاتيح الكاملة (QWERTY / Arabic View) ══════
        ColumnLayout {
            visible: !lockKb.numpadOpen
            Layout.fillWidth: true
            spacing: 7

            // صف الأرقام
            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: lockKb.numRow
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool shifted: lockKb.shiftActive || lockKb.capsLock
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: numArea.containsPress ? 14 : 11
                        scale: numArea.containsPress ? 0.94 : 1.0
                        color: numArea.containsPress ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                        Behavior on scale { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: shifted ? modelData.s : modelData.n
                            font.pixelSize: 17; font.weight: Font.Bold
                            color: numArea.containsPress ? Theme.m3_onPrimary : Theme.m3_onSurface
                        }
                        MouseArea {
                            id: numArea
                            anchors.fill: parent
                            onClicked: lockKb.appendChar(shifted ? modelData.s : modelData.n)
                        }
                    }
                }
            }

            // صف الأحرف الأول
            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: lockKb.r1
                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool shifted: lockKb.shiftActive || lockKb.capsLock
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        radius: k1Area.containsPress ? 14 : 11
                        scale: k1Area.containsPress ? 0.94 : 1.0
                        color: k1Area.containsPress ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                        Behavior on scale { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: (!lockKb.symbolsMode && lockKb.lang === "en" && shifted) ? modelData.toUpperCase() : modelData
                            font.pixelSize: 18; font.weight: Font.DemiBold
                            color: k1Area.containsPress ? Theme.m3_onPrimary : Theme.m3_onSurface
                        }
                        MouseArea { id: k1Area; anchors.fill: parent; onClicked: lockKb.appendChar(modelData) }
                    }
                }
            }

            // صف الأحرف الثاني
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 18
                Layout.rightMargin: 18
                spacing: 5
                Repeater {
                    model: lockKb.r2
                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool shifted: lockKb.shiftActive || lockKb.capsLock
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        radius: k2Area.containsPress ? 14 : 11
                        scale: k2Area.containsPress ? 0.94 : 1.0
                        color: k2Area.containsPress ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                        Behavior on scale { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: (!lockKb.symbolsMode && lockKb.lang === "en" && shifted) ? modelData.toUpperCase() : modelData
                            font.pixelSize: 18; font.weight: Font.DemiBold
                            color: k2Area.containsPress ? Theme.m3_onPrimary : Theme.m3_onSurface
                        }
                        MouseArea { id: k2Area; anchors.fill: parent; onClicked: lockKb.appendChar(modelData) }
                    }
                }
            }

            // صف الأحرف الثالث + Shift + Backspace
            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                // Shift / CapsLock
                Rectangle {
                    Layout.preferredWidth: 82
                    Layout.preferredHeight: 46
                    radius: 13
                    color: (lockKb.shiftActive || lockKb.capsLock) ? Theme.m3_primaryContainer : Theme.m3_secondaryContainer
                    Text {
                        anchors.centerIn: parent
                        text: lockKb.capsLock ? "󰪛" : "󰘶"
                        font.pixelSize: 20
                        color: (lockKb.shiftActive || lockKb.capsLock) ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (lockKb.capsLock) { lockKb.capsLock = false; lockKb.shiftActive = false }
                            else { lockKb.shiftActive = !lockKb.shiftActive }
                            lockKb.interacted()
                        }
                        onPressAndHold: {
                            lockKb.capsLock = !lockKb.capsLock
                            lockKb.shiftActive = lockKb.capsLock
                            lockKb.interacted()
                        }
                    }
                }

                Repeater {
                    model: lockKb.r3
                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool shifted: lockKb.shiftActive || lockKb.capsLock
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        radius: k3Area.containsPress ? 14 : 11
                        scale: k3Area.containsPress ? 0.94 : 1.0
                        color: k3Area.containsPress ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                        Behavior on scale { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: (!lockKb.symbolsMode && lockKb.lang === "en" && shifted) ? modelData.toUpperCase() : modelData
                            font.pixelSize: 18; font.weight: Font.DemiBold
                            color: k3Area.containsPress ? Theme.m3_onPrimary : Theme.m3_onSurface
                        }
                        MouseArea { id: k3Area; anchors.fill: parent; onClicked: lockKb.appendChar(modelData) }
                    }
                }

                // Backspace مع تكرار عند الضغط المطول
                Rectangle {
                    Layout.preferredWidth: 82
                    Layout.preferredHeight: 46
                    radius: 13
                    color: bsArea.containsPress ? Theme.m3_errorContainer : Theme.m3_secondaryContainer
                    Text {
                        anchors.centerIn: parent
                        text: "󰁮"
                        font.pixelSize: 20
                        color: bsArea.containsPress ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                    }
                    Timer { interval: 380; running: bsArea.containsPress; onTriggered: bsRep.start() }
                    Timer {
                        id: bsRep
                        interval: 55; repeat: true
                        onTriggered: {
                            if (bsArea.containsPress) lockKb.context.currentText = lockKb.context.currentText.slice(0, -1)
                            else stop()
                        }
                    }
                    MouseArea {
                        id: bsArea
                        anchors.fill: parent
                        onClicked: {
                            lockKb.context.currentText = lockKb.context.currentText.slice(0, -1)
                            lockKb.interacted()
                        }
                    }
                }
            }

            // الصف السفلي: Numpad + مسافة + زر الدخول Enter
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                // زر سريع للتبديل إلى Numpad
                Rectangle {
                    Layout.preferredWidth: 78
                    Layout.preferredHeight: 46
                    radius: 23
                    color: Theme.m3_secondaryContainer
                    Text {
                        anchors.centerIn: parent
                        text: "123"
                        font.pixelSize: 14
                        font.weight: Font.Black
                        color: Theme.m3_onSecondaryContainer
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            lockKb.numpadOpen = true
                            lockKb.interacted()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    radius: 23
                    color: spArea.containsPress ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                    Text {
                        anchors.centerIn: parent
                        text: lockKb.lang === "ar" ? "مسافة" : "Space"
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: spArea.containsPress ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                    }
                    MouseArea { id: spArea; anchors.fill: parent; onClicked: lockKb.appendChar(" ") }
                }

                Rectangle {
                    Layout.preferredWidth: 120
                    Layout.preferredHeight: 46
                    radius: 23
                    color: Theme.m3_primary
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: lockKb.context.lang === "ar" ? "دخول" : "Unlock"
                            font.pixelSize: 13; font.weight: Font.Black
                            color: Theme.m3_onPrimary
                        }
                        Text {
                            text: "󰌑"
                            font.pixelSize: 18
                            color: Theme.m3_onPrimary
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            lockKb.interacted()
                            lockKb.context.tryUnlock()
                        }
                    }
                }
            }
        }
    }
}