// LauncherWindow.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.themes 1.0
import qs.services
import qs.Config
import qs.components.AppsLauncher

PanelWindow {
    id: launcherWindow
    visible: false

    WlrLayershell.layer:         WlrLayershell.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrLayershell.OnDemand : WlrLayershell.None
    WlrLayershell.anchors:       WlrLayershell.Top | WlrLayershell.Bottom | WlrLayershell.Left | WlrLayershell.Right
    WlrLayershell.namespace: "quickshell:launcherWindow2"

    implicitWidth:  screen.width
    implicitHeight: screen.height
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        onClicked: (mouse) => {
            const mapped = mapToItem(mainSurface, mouse.x, mouse.y)
            if (mapped.x < 0 || mapped.y < 0 ||
                mapped.x > mainSurface.width ||
                mapped.y > mainSurface.height)
                launcherWindow.visible = false
        }
    }

    Rectangle {
        id: mainSurface

        //anchors.left:       parent.left
        anchors.bottom:        parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        //anchors.leftMargin: 24
        //anchors.topMargin:  80
        anchors.bottomMargin: dockWindow.height - 20
        
        

        width:  900
        height: parent.height - 350

        radius: SettingsManager.launcherRadius
        color:  Qt.alpha(Theme.m3_surfaceContainerLow, SettingsManager.launcherOpacity)

        Behavior on radius { Appearance.NumberSpatialFast {} }
        Behavior on color  { Appearance.ColorFast {} }

        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        scale:   launcherWindow.visible ? 1.0 : 0.88
        opacity: launcherWindow.visible ? 1.0 : 0.0

        Behavior on scale {
            NumberAnimation {
                duration: Appearance.motion.defaultSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.motion.defaultSpatial.curve
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: launcherWindow.visible
                    ? Appearance.motion.fastEffect.duration
                    : Appearance.motion.defaultEffect.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.motion.defaultEffect.curve
            }
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowColor:          Qt.rgba(0, 0, 0, 0.35)
            shadowBlur:           1.0
            shadowVerticalOffset: 16
        }

        MouseArea { anchors.fill: parent; onClicked: {} }

        LauncherGrid { 
            anchors.fill: parent
            useV2Columns: true
            
        }
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape)
            launcherWindow.visible = false
    }

    IpcHandler {
        target: "Launcher"
        function toggleLauncher() {
            if (appsLauncher)
                appsLauncher.visible = !appsLauncher.visible
        }
    }
}