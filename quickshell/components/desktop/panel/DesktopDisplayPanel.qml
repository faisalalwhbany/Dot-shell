// DesktopDisplayPanel.qml
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    property bool enabled: true
    property bool visibleWhen: true

    property bool showOnAllScreens: true
    property int screenIndex: 0
    property string screenName: ""

    property int widgetWidth: 520
    property int widgetHeight: 250
    property real widgetScale: 1.0

    property string placement: "top-right"
    property string marginPreset: "custom"

    property bool anchorTop: false
    property bool anchorBottom: false
    property bool anchorLeft: false
    property bool anchorRight: false

    property int topMargin: 0
    property int bottomMargin: 0
    property int leftMargin: 0
    property int rightMargin: 0

    property string layerPreset: "bottom"
    property int customLayer: WlrLayer.Bottom

    property bool aboveWindows: false
    property bool focusable: false
    property int exclusiveZone: -1

    property string desktopMode: "static"
    property bool overviewVisible: true

    property bool animated: true
    property int animationDuration: 260
    property real hiddenOpacity: 0.0

    property Component widgetComponent: null

    readonly property bool shouldShow: {
        if (!enabled || !visibleWhen)
            return false

        switch (desktopMode) {
        case "hidden":
            return false
        case "overview-only":
            return overviewVisible
        case "static":
        default:
            return true
        }
    }

    readonly property var selectedScreens: {
        if (!enabled || Quickshell.screens.length === 0)
            return []

        if (showOnAllScreens)
            return Quickshell.screens

        if (screenName !== "") {
            for (let i = 0; i < Quickshell.screens.length; ++i) {
                const s = Quickshell.screens[i]
                if (s && s.name === screenName)
                    return [s]
            }
        }

        const idx = Math.max(0, Math.min(screenIndex, Quickshell.screens.length - 1))
        return [Quickshell.screens[idx]]
    }

    readonly property int resolvedLayer: {
        switch (layerPreset) {
        case "background": return WlrLayer.Background
        case "bottom": return WlrLayer.Bottom
        case "top": return WlrLayer.Top
        case "overlay": return WlrLayer.Overlay
        case "custom": return customLayer
        default: return WlrLayer.Bottom
        }
    }

    readonly property int presetMarginValue: {
        switch (marginPreset) {
        case "none": return 0
        case "compact": return 16
        case "comfortable": return 24
        case "floating": return 34
        case "custom":
        default: return -1
        }
    }

    readonly property var resolvedPlacement: {
        const m = presetMarginValue

        function pick(value) {
            return m >= 0 ? m : value
        }

        switch (placement) {
        case "top-right":
            return {
                top: true, bottom: false, left: false, right: true,
                topMargin: pick(topMargin), bottomMargin: 0, leftMargin: 0, rightMargin: pick(rightMargin)
            }
        case "top-left":
            return {
                top: true, bottom: false, left: true, right: false,
                topMargin: pick(topMargin), bottomMargin: 0, leftMargin: pick(leftMargin), rightMargin: 0
            }
        case "bottom-right":
            return {
                top: false, bottom: true, left: false, right: true,
                topMargin: 0, bottomMargin: pick(bottomMargin), leftMargin: 0, rightMargin: pick(rightMargin)
            }
        case "bottom-left":
            return {
                top: false, bottom: true, left: true, right: false,
                topMargin: 0, bottomMargin: pick(bottomMargin), leftMargin: pick(leftMargin), rightMargin: 0
            }
        case "custom":
        default:
            return {
                top: anchorTop, bottom: anchorBottom, left: anchorLeft, right: anchorRight,
                topMargin: topMargin, bottomMargin: bottomMargin, leftMargin: leftMargin, rightMargin: rightMargin
            }
        }
    }

    Variants {
        model: root.selectedScreens

        PanelWindow {
            id: panelWindow
            required property var modelData
            screen: modelData

            color: "transparent"
            surfaceFormat.opaque: false

            aboveWindows: root.aboveWindows
            focusable: root.focusable
            WlrLayershell.layer: root.resolvedLayer

            exclusionMode: root.exclusiveZone >= 0
                ? ExclusionMode.Normal
                : ExclusionMode.Ignore
            exclusiveZone: root.exclusiveZone

            implicitWidth: Math.round(root.widgetWidth * root.widgetScale)
            implicitHeight: Math.round(root.widgetHeight * root.widgetScale)

            anchors {
                top: root.resolvedPlacement.top
                bottom: root.resolvedPlacement.bottom
                left: root.resolvedPlacement.left
                right: root.resolvedPlacement.right
            }

            margins {
                top: root.resolvedPlacement.topMargin
                bottom: root.resolvedPlacement.bottomMargin
                left: root.resolvedPlacement.leftMargin
                right: root.resolvedPlacement.rightMargin
            }

            Loader {
                id: widgetLoader
                anchors.fill: parent
                active: root.shouldShow && root.widgetComponent !== null
                visible: root.shouldShow
                opacity: root.shouldShow ? 1.0 : root.hiddenOpacity
                enabled: root.shouldShow
                sourceComponent: root.widgetComponent
                asynchronous: false

                Behavior on opacity {
                    enabled: root.animated
                    NumberAnimation {
                        duration: root.animationDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}