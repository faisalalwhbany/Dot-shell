import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.themes 1.0

Scope {
    id: root
    property bool active: false
    property var  window: null

    Connections {
        target: Polkit
        function onIsActiveChanged() {
            if (Polkit.isActive) {
                root.active = true
            } else if (root.active && window) {
                window.closeWithAnimation()
            }
        }
    }

    LazyLoader {
        active: root.active

        component: Prompt {
            id: window

            Component.onCompleted:   root.window = window
            Component.onDestruction: root.window = null
            onFadeOutFinished:       root.active = false
            onCancelRequested:       Polkit.flow?.cancelAuthenticationRequest()

            Item {
                id: promptContainer
                property bool showPassword:   Polkit.flow?.responseVisible ?? false
                property bool authenticating: false

                readonly property bool hasError: (Polkit.flow?.failed ?? false)
                                                 && !(Polkit.flow?.isSuccessful ?? false)
                                                 && !authenticating
                readonly property color accent:
                    hasError ? Theme.m3_error
                             : (authenticating ? Theme.m3_tertiary : Theme.m3_primary)
                readonly property string errorText: {
                    const s = Polkit.flow?.supplementaryMessage ?? ""
                    if (s.length > 0 && (Polkit.flow?.supplementaryIsError ?? false)) return s
                    return "Incorrect password. Please try again."
                }

                anchors.centerIn: parent
                width:  cardBg.width
                height: cardBg.height

                function submit() {
                    if (textfield.text.length > 0 && !authenticating && Polkit.flow) {
                        authenticating = true
                        Polkit.flow.submit(textfield.text)
                    }
                }

                MouseArea { anchors.fill: parent }

                // ظل محلي
                Rectangle {
                    anchors.fill: cardBg
                    anchors.topMargin: 16
                    radius: cardBg.radius
                    color: Theme.m3_shadow
                    opacity: 0.45
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: 1.0
                        blurMax: 48
                    }
                }

                // البطاقة
                Rectangle {
                    id: cardBg
                    width:  408
                    height: cardLayout.implicitHeight + 64
                    radius: 36
                    color:  Theme.m3_surfaceContainerHigh
                    clip:   true
                    border.width: 1
                    border.color: promptContainer.hasError
                                  ? Qt.alpha(Theme.m3_error, 0.45)
                                  : Qt.alpha(Theme.m3_outlineVariant, 0.40)

                    Behavior on border.color { ColorAnimation { duration: 250 } }
                    Behavior on height {
                        NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
                    }

                    Rectangle {
                        width: 260; height: 120; radius: 60
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: -62
                        color: promptContainer.accent
                        opacity: 0.24
                        Behavior on color { ColorAnimation { duration: 300 } }

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blur: 1.0
                            blurMax: 64
                        }
                    }
                }

                ColumnLayout {
                    id: cardLayout
                    width: 344
                    spacing: 24
                    anchors.centerIn: cardBg

                    // ----- الرأس -----
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            id: iconBadge
                            Layout.alignment: Qt.AlignHCenter
                            width: 72; height: 72
                            radius: promptContainer.authenticating ? 24
                                  : promptContainer.hasError ? 20 : 36
                            color: promptContainer.hasError ? Theme.m3_errorContainer
                                 : promptContainer.authenticating ? Theme.m3_tertiaryContainer
                                 : Theme.m3_primaryContainer
                            border.width: 1.5
                            border.color: Qt.alpha(promptContainer.accent, 0.30)

                            Behavior on radius { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                            Behavior on color  { ColorAnimation  { duration: 250 } }

                            SequentialAnimation on scale {
                                running: promptContainer.authenticating
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.07; duration: 650; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 0.96; duration: 650; easing.type: Easing.InOutSine }
                                onRunningChanged: if (!running) iconBadge.scale = 1.0
                            }

                            Text {
                                id: badgeIcon
                                anchors.centerIn: parent
                                text: promptContainer.hasError ? "󰌿"
                                    : (promptContainer.authenticating ? "󰑓" : "󰌾")
                                font.pixelSize: 32
                                color: promptContainer.hasError ? Theme.m3_onErrorContainer
                                     : promptContainer.authenticating ? Theme.m3_onTertiaryContainer
                                     : Theme.m3_onPrimaryContainer
                                Behavior on color { ColorAnimation { duration: 250 } }

                                RotationAnimation on rotation {
                                    running: promptContainer.authenticating
                                    loops: Animation.Infinite
                                    from: 0; to: 360; duration: 1000
                                    onRunningChanged: if (!running) badgeIcon.rotation = 0
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Authentication Required"
                            font.family: "Outfit"
                            font.pixelSize: Metrics.fontSize(22)
                            font.weight: Font.Bold
                            font.letterSpacing: -0.3
                            color: Theme.m3_onSurface
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Polkit.flow?.message ?? ""
                            font.pixelSize: Metrics.fontSize(13)
                            lineHeight: 1.3
                            color: Theme.m3_onSurfaceVariant
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                    }

                    // ----- الإدخال + الخطأ -----
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        RowLayout {
                            id: inputRow
                            Layout.fillWidth: true
                            spacing: 10

                            transform: Translate { id: shake; x: 0 }

                            SequentialAnimation {
                                id: shakeAnim
                                NumberAnimation { target: shake; property: "x"; to:  10; duration: 55; easing.type: Easing.OutQuad }
                                NumberAnimation { target: shake; property: "x"; to: -10; duration: 55; easing.type: Easing.OutQuad }
                                NumberAnimation { target: shake; property: "x"; to:   6; duration: 50; easing.type: Easing.OutQuad }
                                NumberAnimation { target: shake; property: "x"; to:  -6; duration: 50; easing.type: Easing.OutQuad }
                                NumberAnimation { target: shake; property: "x"; to:   0; duration: 90; easing.type: Easing.OutBack }
                            }

                            Rectangle {
                                id: inputBox
                                Layout.fillWidth: true
                                height: 56
                                radius: textfield.activeFocus ? 28 : 20
                                color: textfield.activeFocus
                                       ? Theme.m3_surfaceContainerHighest
                                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.72)
                                border.width: (textfield.activeFocus || promptContainer.hasError) ? 2 : 1
                                border.color: promptContainer.hasError ? Theme.m3_error
                                            : textfield.activeFocus ? Theme.m3_primary
                                            : Qt.alpha(Theme.m3_outline, 0.35)

                                Behavior on radius       { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                                Behavior on color        { ColorAnimation  { duration: 180 } }
                                Behavior on border.color { ColorAnimation  { duration: 180 } }
                                Behavior on border.width { NumberAnimation { duration: 140 } }

                                Text {
                                    id: keyIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: 18
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "󰌿"
                                    font.pixelSize: 18
                                    color: promptContainer.hasError ? Theme.m3_error
                                         : textfield.activeFocus ? Theme.m3_primary
                                         : Theme.m3_onSurfaceVariant
                                    Behavior on color { ColorAnimation { duration: 180 } }
                                }

                                TextInput {
                                    id: textfield
                                    anchors {
                                        left: keyIcon.right
                                        right: clearBtn.visible ? clearBtn.left : parent.right
                                        top: parent.top
                                        bottom: parent.bottom
                                        leftMargin: 12
                                        rightMargin: 10
                                    }
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.m3_onSurface
                                    selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                                    selectedTextColor: Theme.m3_onSurface
                                    font.pixelSize: Metrics.fontSize(14)
                                    font.letterSpacing: promptContainer.showPassword ? 0.4 : 3.0
                                    clip: true
                                    enabled: !promptContainer.authenticating
                                    echoMode: promptContainer.showPassword ? TextInput.Normal : TextInput.Password
                                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                    passwordCharacter: "●"
                                    focus: true

                                    Keys.onReturnPressed: promptContainer.submit()
                                    Keys.onEnterPressed:  promptContainer.submit()
                                    Component.onCompleted: forceActiveFocus()

                                    Text {
                                        visible: textfield.text.length === 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                        font.pixelSize: Metrics.fontSize(13)
                                        font.letterSpacing: 0
                                        text: (Polkit.flow?.inputPrompt ?? "Password").replace(/:\s*$/, "")
                                    }
                                }

                                Rectangle {
                                    id: clearBtn
                                    visible: textfield.text.length > 0 && !promptContainer.authenticating
                                    width: 28; height: 28; radius: 14
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: clearArea.containsMouse
                                           ? Qt.alpha(Theme.m3_onSurfaceVariant, 0.18)
                                           : "transparent"
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅖"
                                        font.pixelSize: 14
                                        color: Theme.m3_onSurfaceVariant
                                    }
                                    MouseArea {
                                        id: clearArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            textfield.text = ""
                                            textfield.forceActiveFocus()
                                        }
                                    }
                                }
                            }

                            // زر إظهار/إخفاء كلمة المرور
                            Rectangle {
                                id: visBtn
                                Layout.preferredWidth: 56
                                Layout.preferredHeight: 56
                                radius: promptContainer.showPassword ? 28 : 18
                                color: promptContainer.showPassword
                                       ? Theme.m3_secondaryContainer
                                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)

                                Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
                                Behavior on color  { ColorAnimation  { duration: 160 } }

                                scale: visArea.containsPress ? 0.9 : 1.0
                                Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.3; epsilon: 0.002 } }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Theme.m3_onSurface
                                    opacity: visArea.containsPress ? 0.12 : (visArea.containsMouse ? 0.08 : 0)
                                    Behavior on opacity { NumberAnimation { duration: 120 } }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: promptContainer.showPassword ? "󰈈" : "󰈉"
                                    font.pixelSize: 20
                                    color: promptContainer.showPassword
                                           ? Theme.m3_onSecondaryContainer
                                           : Theme.m3_onSurfaceVariant
                                }

                                MouseArea {
                                    id: visArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        promptContainer.showPassword = !promptContainer.showPassword
                                        textfield.forceActiveFocus()
                                    }
                                }
                            }
                        }

                        // شريط الخطأ
                        Rectangle {
                            id: errorBanner
                            Layout.fillWidth: true
                            Layout.preferredHeight: promptContainer.hasError ? 44 : 0
                            visible: Layout.preferredHeight > 0
                            radius: 16
                            clip: true
                            color: Theme.m3_errorContainer
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_error, 0.35)
                            opacity: promptContainer.hasError ? 1 : 0

                            Behavior on Layout.preferredHeight {
                                NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.9 }
                            }
                            Behavior on opacity { NumberAnimation { duration: 180 } }

                            RowLayout {
                                anchors.centerIn: parent
                                width: parent.width - 28
                                spacing: 8

                                Text {
                                    text: "󰀩"
                                    font.pixelSize: 16
                                    color: Theme.m3_onErrorContainer
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: promptContainer.errorText
                                    font.pixelSize: Metrics.fontSize(12)
                                    font.weight: Font.DemiBold
                                    color: Theme.m3_onErrorContainer
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    // ----- الأزرار -----
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        // Cancel
                        Rectangle {
                            id: cancelBtn
                            Layout.fillWidth: true
                            Layout.preferredWidth: 100
                            implicitHeight: 48
                            radius: cancelArea.containsPress ? 14 : 24
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)

                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                            scale: cancelArea.containsPress ? 0.95 : 1.0
                            Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.002 } }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: Theme.m3_onSurface
                                opacity: cancelArea.containsPress ? 0.12 : (cancelArea.containsMouse ? 0.08 : 0)
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                font.pixelSize: Metrics.fontSize(13)
                                font.weight: Font.DemiBold
                                color: Theme.m3_onSurfaceVariant
                            }

                            MouseArea {
                                id: cancelArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: window.requestCancel()
                            }
                        }

                        // Authenticate
                        Rectangle {
                            id: okButton
                            readonly property bool canSubmit:
                                textfield.text.length > 0 && !promptContainer.authenticating

                            Layout.fillWidth: true
                            Layout.preferredWidth: 140
                            implicitHeight: 48
                            radius: (okArea.containsPress && canSubmit) ? 14 : 24
                            color: promptContainer.authenticating ? Theme.m3_primaryContainer
                                 : !canSubmit ? Qt.alpha(Theme.m3_onSurface, 0.12)
                                 : Theme.m3_primary

                            Behavior on color  { ColorAnimation  { duration: 180 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                            scale: (okArea.containsPress && canSubmit) ? 0.95 : 1.0
                            Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.002 } }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: Theme.m3_onPrimary
                                opacity: !okButton.canSubmit ? 0
                                         : okArea.containsPress ? 0.12
                                         : okArea.containsMouse ? 0.08 : 0
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    id: okIcon
                                    text: promptContainer.authenticating ? "󰑓" : "󰍁"
                                    font.pixelSize: 16
                                    color: promptContainer.authenticating ? Theme.m3_onPrimaryContainer
                                         : okButton.canSubmit ? Theme.m3_onPrimary
                                         : Qt.alpha(Theme.m3_onSurface, 0.38)

                                    RotationAnimation on rotation {
                                        running: promptContainer.authenticating
                                        loops: Animation.Infinite
                                        from: 0; to: 360; duration: 900
                                        onRunningChanged: if (!running) okIcon.rotation = 0
                                    }
                                }
                                Text {
                                    text: promptContainer.authenticating ? "Verifying..." : "Authenticate"
                                    font.pixelSize: Metrics.fontSize(13)
                                    font.weight: Font.Bold
                                    color: promptContainer.authenticating ? Theme.m3_onPrimaryContainer
                                         : okButton.canSubmit ? Theme.m3_onPrimary
                                         : Qt.alpha(Theme.m3_onSurface, 0.38)
                                }
                            }

                            MouseArea {
                                id: okArea
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: okButton.canSubmit
                                cursorShape: okButton.canSubmit ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: promptContainer.submit()
                            }
                        }
                    }
                }

                Connections {
                    target: Polkit.flow

                    function onIsCompletedChanged() {
                        if (Polkit.flow?.isCompleted)
                            promptContainer.authenticating = false
                    }
                    function onFailedChanged() {
                        if (Polkit.flow?.failed) {
                            promptContainer.authenticating = false
                            textfield.text = ""
                            textfield.forceActiveFocus()
                            shakeAnim.restart()
                        }
                    }
                    function onIsCancelledChanged() {
                        if (Polkit.flow?.isCancelled)
                            promptContainer.authenticating = false
                    }
                }
            }
        }
    }
}