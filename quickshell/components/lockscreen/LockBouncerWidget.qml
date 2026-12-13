// components/lockscreen/LockBouncerWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.services 1.0

Rectangle {
    id: bouncerRoot

    // ===== الخصائص العامة =====
    required property var context
    property bool active: false          // حالة التوسع (bouncerActive)
    property bool keypadOpen: false      // حالة فتح لوحة مفاتيح PIN

    // ثوابت فيزياء الحركة (M3 Expressive Spring Tokens)
    readonly property int springFast: 240
    readonly property int springMedium: 400
    readonly property real springOvershoot: 1.32

    signal activateRequested()
    signal deactivateRequested()
    signal keypadToggled()
    signal interacted()

    property bool fullKeyboardOpen: false
    signal fullKeyboardToggled()

    function focusInput() {
        passwordBox.forceActiveFocus()
    }

    implicitWidth: active ? parent.width : (unlockPillRow.implicitWidth + 32)
    implicitHeight: active ? (bouncerColumn.implicitHeight + 54) : 68
    radius: active ? 40 : (unlockPillMouse.containsPress ? 20 : 34)
    scale: (!active && unlockPillMouse.containsPress) ? 0.94 : ((!active && unlockPillMouse.containsMouse) ? 1.025 : 1.0)

    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop {
            position: 0.0
            color: bouncerRoot.active
                   ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.94)
                   : (unlockPillMouse.containsMouse
                      ? Qt.tint(Qt.alpha(Theme.m3_surfaceContainerHigh, 0.92), Qt.alpha(Theme.m3_primary, 0.16))
                      : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.82))
        }
        GradientStop {
            position: 1.0
            color: bouncerRoot.active
                   ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.94)
                   : (unlockPillMouse.containsMouse
                      ? Qt.tint(Qt.alpha(Theme.m3_surfaceContainerHighest, 0.92), Qt.alpha(Theme.m3_tertiary, 0.14))
                      : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.82))
        }
    }

    border.color: bouncerRoot.context.showFailure ? Theme.m3_error
                  : (bouncerRoot.active ? Qt.alpha(Theme.m3_primary, 0.70)
                     : (unlockPillMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.65) : Qt.alpha(Theme.m3_outlineVariant, 0.45)))
    border.width: bouncerRoot.active || bouncerRoot.context.showFailure || unlockPillMouse.containsMouse ? 2 : 1

    Behavior on implicitWidth  { NumberAnimation { duration: bouncerRoot.springMedium; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }
    Behavior on implicitHeight { NumberAnimation { duration: bouncerRoot.springMedium; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }
    Behavior on radius         { NumberAnimation { duration: bouncerRoot.springMedium; easing.type: Easing.OutBack } }
    Behavior on scale          { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
    Behavior on border.color   { ColorAnimation { duration: 220 } }

    // إطار داخلي مضيء لإبراز الحواف الزجاجية في وضع الكبسولة
    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: parent.radius - 2
        color: "transparent"
        border.color: Qt.alpha(Theme.m3_onSurface, bouncerRoot.active ? 0.04 : 0.10)
        border.width: 1
        visible: !bouncerRoot.active
    }

    // اهتزاز عند فشل المصادقة
    SequentialAnimation on x {
        running: LockSettingsService.shakeOnError && bouncerRoot.context.showFailure && bouncerRoot.context.lockoutRemaining === 0
        NumberAnimation { to:  16; duration: 48; easing.type: Easing.OutQuad }
        NumberAnimation { to: -16; duration: 48; easing.type: Easing.OutQuad }
        NumberAnimation { to:  10; duration: 44; easing.type: Easing.OutQuad }
        NumberAnimation { to: -10; duration: 44; easing.type: Easing.OutQuad }
        NumberAnimation { to:   0; duration: 60; easing.type: Easing.OutBack }
    }

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 1.0
        shadowVerticalOffset: bouncerRoot.active ? 22 : 14
        shadowColor: Qt.rgba(0, 0, 0, bouncerRoot.active ? 0.62 : 0.48)
    }

    // =====================================================================
    // الحالة 1: الكبسولة العصرية المدمجة في الوضع الطبيعي
    // =====================================================================
    RowLayout {
        id: unlockPillRow
        anchors.centerIn: parent
        visible: !bouncerRoot.active
        opacity: bouncerRoot.active ? 0.0 : 1.0
        spacing: 14

        Behavior on opacity { NumberAnimation { duration: 180 } }

        // شارة القفل بتحول Squircle ودوران تفاعلي
        Rectangle {
            width: 44; height: 44
            radius: unlockPillMouse.containsPress ? 12 : (unlockPillMouse.containsMouse ? 16 : 22)
            rotation: unlockPillMouse.containsMouse ? -8 : 0
            color: Theme.m3_primary

            Behavior on radius   { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
            Behavior on rotation { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }

            Text {
                anchors.centerIn: parent
                text: unlockPillMouse.containsMouse ? "󰿆" : "󰌾"
                font.pixelSize: 20
                color: Theme.m3_onPrimary
            }
        }

        // النصوص ثنائية التسلسل
        ColumnLayout {
            spacing: 1
            Text {
                text: bouncerRoot.context.username
                font.pixelSize: 11
                font.weight: Font.Black
                color: Theme.m3_primary
            }
            Text {
                text: bouncerRoot.context.tr("startType")
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.m3_onSurface
            }
        }

        // كبسولة سهم التوجيه الجانبية
        Rectangle {
            width: 34; height: 34
            radius: 17
            color: unlockPillMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.08)
            Behavior on color { ColorAnimation { duration: 180 } }

            Text {
                anchors.centerIn: parent
                text: bouncerRoot.context.lang === "ar" ? "󰁍" : "󰁔"
                font.pixelSize: 16
                color: unlockPillMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                transform: Translate {
                    x: unlockPillMouse.containsMouse ? (bouncerRoot.context.lang === "ar" ? -3 : 3) : 0
                    Behavior on x { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                }
            }
        }
    }

    MouseArea {
        id: unlockPillMouse
        anchors.fill: parent
        visible: !bouncerRoot.active
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            bouncerRoot.activateRequested()
            bouncerRoot.interacted()
            passwordBox.forceActiveFocus()
        }
    }

    // =====================================================================
    // الحالة 2: بطاقة إدخال كلمة المرور الموسعة عند التفعيل
    // =====================================================================
    ColumnLayout {
        id: bouncerColumn
        anchors.centerIn: parent
        width: parent.width - 48
        visible: bouncerRoot.active
        opacity: bouncerRoot.active ? 1.0 : 0.0
        spacing: 18

        Behavior on opacity { NumberAnimation { duration: 240 } }

        // رأس البطاقة
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                width: 48; height: 48
                radius: bouncerRoot.context.unlockInProgress ? 24 : 16
                color: bouncerRoot.context.unlockSuccess ? Theme.m3_primary : Theme.m3_primaryContainer
                Behavior on radius { NumberAnimation { duration: bouncerRoot.springMedium; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: bouncerRoot.context.unlockSuccess ? "󰄬" : bouncerRoot.context.username.charAt(0).toUpperCase()
                    font.pixelSize: 20
                    font.weight: Font.Black
                    color: bouncerRoot.context.unlockSuccess ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: bouncerRoot.context.username
                    font.pixelSize: 17
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }
                Text {
                    text: bouncerRoot.context.statusMessage
                    font.pixelSize: 13
                    font.weight: bouncerRoot.context.showFailure ? Font.Bold : Font.Medium
                    color: bouncerRoot.context.showFailure ? Theme.m3_error : Theme.m3_onSurfaceVariant
                }
            }

            // أشكال M3 Expressive الحيوية التي تتفاعل مع كتابة كلمة المرور
            RowLayout {
                visible: LockSettingsService.expressiveShapes && bouncerRoot.context.currentText.length > 0 && !bouncerRoot.context.showPassword
                spacing: 7
                Repeater {
                    model: Math.min(bouncerRoot.context.currentText.length, 6)
                    Rectangle {
                        width: index % 2 === 0 ? 12 : 10
                        height: 12
                        radius: index % 3 === 0 ? 6 : (index % 3 === 1 ? 3 : 4)
                        rotation: index % 2 === 1 ? 45 : 0
                        color: index === Math.min(bouncerRoot.context.currentText.length, 6) - 1
                               ? Theme.m3_tertiary : Theme.m3_primary
                        NumberAnimation on scale { from: 0.25; to: 1.0; duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                    }
                }
            }

            // زر إظهار/إخفاء لوحة PIN
            Rectangle {
                id: kpToggleBtn
                width: 44; height: 44
                radius: kpMouse.containsPress ? 11 : (kpMouse.containsMouse ? 16 : 22)
                scale: kpMouse.containsPress ? 0.90 : (kpMouse.containsMouse ? 1.04 : 1.0)
                color: bouncerRoot.keypadOpen ? Theme.m3_secondaryContainer : Theme.m3_surfaceContainerHighest
                border.color: kpMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.45) : Qt.alpha(Theme.m3_outlineVariant, 0.38)
                border.width: 1

                Behavior on radius { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: bouncerRoot.springOvershoot } }
                Behavior on scale  { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: bouncerRoot.keypadOpen ? "󰌌" : "󰇄"
                    font.pixelSize: 19
                    color: bouncerRoot.keypadOpen ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                }
                MouseArea {
                    id: kpMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        bouncerRoot.keypadToggled()
                        bouncerRoot.interacted()
                        passwordBox.forceActiveFocus()
                    }
                }
            }

            // زر إظهار/إخفاء لوحة المفاتيح الكاملة
            Rectangle {
                id: fullKbToggleBtn
                width: 44; height: 44
                radius: fullKbMouse.containsPress ? 11 : (fullKbMouse.containsMouse ? 16 : 22)
                scale: fullKbMouse.containsPress ? 0.90 : (fullKbMouse.containsMouse ? 1.04 : 1.0)
                color: bouncerRoot.fullKeyboardOpen ? Theme.m3_primaryContainer : Theme.m3_surfaceContainerHighest
                border.color: fullKbMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.45) : Qt.alpha(Theme.m3_outlineVariant, 0.38)
                border.width: 1

                Behavior on radius { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: bouncerRoot.springOvershoot } }
                Behavior on scale  { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: "󰌌"
                    font.pixelSize: 19
                    color: bouncerRoot.fullKeyboardOpen ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                }
                MouseArea {
                    id: fullKbMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        bouncerRoot.fullKeyboardToggled()
                        bouncerRoot.interacted()
                        passwordBox.forceActiveFocus()
                    }
                }
            }
        }

        // حقل الإدخال وزر التأكيد
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.fillWidth: true
                height: 66
                radius: passwordBox.activeFocus ? 33 : 22
                color: Theme.m3_surfaceContainerHighest
                border.color: bouncerRoot.context.showFailure ? Theme.m3_error
                              : (passwordBox.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.50))
                border.width: passwordBox.activeFocus ? 2 : 1

                Behavior on radius       { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                Behavior on border.color { ColorAnimation { duration: 200 } }

                Rectangle {
                    id: lockBadge
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 42; height: 42; radius: 21
                    color: bouncerRoot.context.showFailure ? Qt.alpha(Theme.m3_error, 0.16)
                           : (passwordBox.activeFocus ? Qt.alpha(Theme.m3_primary, 0.15) : "transparent")
                    Behavior on color { ColorAnimation { duration: 200 } }

                    Text {
                        anchors.centerIn: parent
                        text: bouncerRoot.context.lockoutRemaining > 0 ? "󰦝" : (bouncerRoot.context.showFailure ? "󰌿" : "󰌆")
                        font.pixelSize: 21
                        color: bouncerRoot.context.showFailure ? Theme.m3_error
                               : (passwordBox.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                    }
                }

                TextInput {
                    id: passwordBox
                    anchors.fill: parent
                    anchors.leftMargin: 62
                    anchors.rightMargin: 86
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.m3_onSurface
                    selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                    font.pixelSize: bouncerRoot.context.showPassword ? 17 : 19
                    font.weight: Font.Medium
                    font.letterSpacing: bouncerRoot.context.showPassword ? 0 : 4
                    focus: true
                    enabled: !bouncerRoot.context.unlockInProgress && bouncerRoot.context.lockoutRemaining === 0 && !bouncerRoot.context.unlockSuccess
                    echoMode: bouncerRoot.context.showPassword ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData
                    passwordCharacter: "●"
                    clip: true

                    Component.onCompleted: forceActiveFocus()
                    onEnabledChanged: if (enabled) forceActiveFocus()
                    onTextChanged: { bouncerRoot.context.currentText = text; bouncerRoot.interacted() }
                    onAccepted: bouncerRoot.context.tryUnlock()
                    Keys.onPressed: event => { bouncerRoot.interacted(); event.accepted = false }
                    Keys.onEscapePressed: {
                        bouncerRoot.context.currentText = ""
                        bouncerRoot.deactivateRequested()
                    }

                    Text {
                        visible: passwordBox.text.length === 0
                        text: bouncerRoot.context.tr("typePw")
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.65)
                        font.pixelSize: 15
                        font.weight: Font.Medium
                        font.letterSpacing: 0
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Connections {
                        target: bouncerRoot.context
                        function onCurrentTextChanged() {
                            if (passwordBox.text !== bouncerRoot.context.currentText)
                                passwordBox.text = bouncerRoot.context.currentText
                        }
                    }
                }

                RowLayout {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Rectangle {
                        visible: bouncerRoot.context.currentText.length > 0 && !bouncerRoot.context.unlockInProgress
                        width: 34; height: 34; radius: 17
                        color: clearArea.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.14) : "transparent"
                        Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 16; color: Theme.m3_onSurfaceVariant }
                        MouseArea {
                            id: clearArea
                            anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { bouncerRoot.context.currentText = ""; passwordBox.forceActiveFocus() }
                        }
                    }
                    Rectangle {
                        visible: bouncerRoot.context.currentText.length > 0
                        width: 36; height: 36; radius: 18
                        color: eyeArea.containsMouse ? Qt.alpha(Theme.m3_primary, 0.18) : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: bouncerRoot.context.showPassword ? "󰈈" : "󰈉"
                            font.pixelSize: 18
                            color: bouncerRoot.context.showPassword ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }
                        MouseArea {
                            id: eyeArea
                            anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { bouncerRoot.context.showPassword = !bouncerRoot.context.showPassword; passwordBox.forceActiveFocus() }
                        }
                    }
                }
            }

            // زر الدخول
            Rectangle {
                id: submitPill
                property bool ready: !bouncerRoot.context.unlockInProgress && bouncerRoot.context.currentText.length > 0 && bouncerRoot.context.lockoutRemaining === 0
                Layout.preferredWidth: ready ? 84 : 66
                Layout.preferredHeight: 66
                radius: submitMouse.containsPress ? 16 : (ready ? 24 : 33)
                scale: submitMouse.containsPress ? 0.92 : 1.0
                color: ready ? Theme.m3_primary : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.60)

                Behavior on Layout.preferredWidth { NumberAnimation { duration: bouncerRoot.springMedium; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
                Behavior on radius { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation { duration: 180 } }

                Text {
                    visible: bouncerRoot.context.unlockInProgress
                    anchors.centerIn: parent
                    text: "󰑓"; font.pixelSize: 24; color: Theme.m3_onPrimary
                    RotationAnimation on rotation {
                        running: bouncerRoot.context.unlockInProgress
                        loops: Animation.Infinite
                        from: 0; to: 360; duration: 850
                    }
                }
                Text {
                    visible: !bouncerRoot.context.unlockInProgress
                    anchors.centerIn: parent
                    text: bouncerRoot.context.lang === "ar" ? "󰁍" : "󰁔"
                    font.pixelSize: 24
                    color: submitPill.ready ? Theme.m3_onPrimary : Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                }
                MouseArea {
                    id: submitMouse
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: submitPill.ready ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: submitPill.ready
                    onClicked: bouncerRoot.context.tryUnlock()
                }
            }
        }

        // لوحة PIN الموسعة
        GridLayout {
            id: keypad
            Layout.fillWidth: true
            visible: bouncerRoot.active && bouncerRoot.keypadOpen
            columns: 3
            rowSpacing: 10
            columnSpacing: 10
            LayoutMirroring.enabled: false

            Repeater {
                model: ["1","2","3","4","5","6","7","8","9","C","0","⌫"]
                delegate: Rectangle {
                    id: keyRect
                    required property string modelData
                    readonly property bool isAction: modelData === "⌫" || modelData === "C"

                    Layout.fillWidth: true
                    Layout.preferredHeight: 60
                    radius: keyMouse.containsPress ? 14 : (keyMouse.containsMouse ? 22 : 30)
                    scale: keyMouse.containsPress ? 0.92 : 1.0
                    color: keyMouse.containsPress
                           ? (isAction ? Theme.m3_tertiaryContainer : Theme.m3_primary)
                           : (isAction ? Qt.alpha(Theme.m3_secondaryContainer, 0.80)
                                       : Theme.m3_surfaceContainerHighest)

                    Behavior on radius { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                    Behavior on scale  { NumberAnimation { duration: bouncerRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation { duration: 110 } }

                    Text {
                        anchors.centerIn: parent
                        text: keyRect.modelData === "⌫" ? "󰁮"
                              : (keyRect.modelData === "C" ? "󰆴" : bouncerRoot.context.digits(keyRect.modelData))
                        font.pixelSize: keyRect.isAction ? 22 : 25
                        font.weight: Font.Bold
                        color: keyMouse.containsPress
                               ? (keyRect.isAction ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimary)
                               : (keyRect.isAction ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface)
                    }
                    MouseArea {
                        id: keyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (keyRect.modelData === "⌫") bouncerRoot.context.currentText = bouncerRoot.context.currentText.slice(0, -1)
                            else if (keyRect.modelData === "C") bouncerRoot.context.currentText = ""
                            else bouncerRoot.context.currentText += keyRect.modelData
                            bouncerRoot.interacted()
                        }
                    }
                }
            }
        }
    }
}