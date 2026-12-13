import QtQuick
import QtQuick.Effects

import Quickshell
import Quickshell.Wayland
import qs.services
import qs.themes 1.0

PanelWindow {
    id: window

    property bool isClosing: false
    property bool closeOnBackdropClick: true
    default property alias content: contentContainer.data

    signal fadeOutFinished()
    signal cancelRequested()

    anchors { top: true; left: true; right: true; bottom: true }

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace:     "faisal:prompt"

    color: "transparent"

    readonly property int animDuration: Metrics.chronoDuration("normal")

    function closeWithAnimation() {
        if (isClosing) return
        isClosing = true
        fadeInAnim.stop()
        fadeOutAnim.start()
    }

    function requestCancel() {
        if (isClosing) return
        cancelRequested()
        closeWithAnimation()
    }

    Component.onCompleted: fadeInAnim.start()

    Item {
        id: rootItem
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: window.requestCancel()

        // 1. Frosted backdrop (لقطة ثابتة لتقليل الكلفة)
        ScreencopyView {
            id: screencopy
            anchors.fill: parent
            captureSource: window.screen
            live: false
            visible: hasContent
            opacity: 0

            layer.enabled: visible
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 56
                brightness: -0.10
                saturation: 0.15
                colorization: 0.06
                colorizationColor: Theme.m3_primary
            }
        }

        // 2. Scrim
        Rectangle {
            id: scrimLayer
            anchors.fill: parent
            opacity: 0

            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_scrim, 0.58) }
                GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_scrim, 0.42) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_scrim, 0.68) }
            }

            MouseArea {
                anchors.fill: parent
                enabled: window.closeOnBackdropClick && !window.isClosing
                onClicked: window.requestCancel()
            }
        }

        // 3. Enter
        ParallelAnimation {
            id: fadeInAnim

            NumberAnimation {
                target: screencopy; property: "opacity"
                from: 0; to: 1
                duration: window.animDuration; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: scrimLayer; property: "opacity"
                from: 0; to: 1
                duration: window.animDuration; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: contentContainer; property: "scale"
                from: 0.86; to: 1.0
                duration: Math.round(window.animDuration * 1.15)
                easing.type: Easing.OutBack; easing.overshoot: 0.85
            }
            NumberAnimation {
                target: contentContainer; property: "y"
                from: 18; to: 0
                duration: Math.round(window.animDuration * 1.1)
                easing.type: Easing.OutQuint
            }
            NumberAnimation {
                target: contentContainer; property: "opacity"
                from: 0; to: 1
                duration: Math.round(window.animDuration * 0.75)
                easing.type: Easing.OutCubic
            }
        }

        // 4. Exit
        ParallelAnimation {
            id: fadeOutAnim

            NumberAnimation {
                target: screencopy; property: "opacity"; to: 0
                duration: Math.round(window.animDuration * 0.85)
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: scrimLayer; property: "opacity"; to: 0
                duration: Math.round(window.animDuration * 0.85)
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: contentContainer; property: "scale"; to: 0.92
                duration: Math.round(window.animDuration * 0.75)
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: contentContainer; property: "opacity"; to: 0
                duration: Math.round(window.animDuration * 0.70)
                easing.type: Easing.InCubic
            }

            onFinished: {
                window.visible = false
                window.fadeOutFinished()
            }
        }

        // 5. Content (بدون layer — الظل صار داخل البطاقة)
        Item {
            id: contentContainer
            width: parent.width
            height: parent.height
            opacity: 0
            scale: 0.86
        }
    }
}