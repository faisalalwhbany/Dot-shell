// DockWindowPreview.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.themes 1.0
import qs.Config
import qs.services

PopupWindow {
    id: root

    required property Item callerItem
    property var    toplevels: []
    property string appIcon:   ""
    property string appName:   ""

    property int showDelay: SettingsManager.dockPreviewShowDelay
    property int hideDelay: SettingsManager.dockPreviewHideDelay

    signal focusRequested(var toplevel)
    signal closeRequested(var toplevel)

    readonly property bool hasWindows: SettingsManager.dockPreviewEnabled && toplevels.length > 0
    property bool isOpen: false
    property real animProgress: 0.0
    property int  currentIndex: -1

    readonly property int _cardHeight: SettingsManager.dockPreviewCardHeight + 24
    readonly property int _bridgeGap:  12

    implicitWidth:  _previewRow.implicitWidth + 24
    implicitHeight: _cardHeight + _bridgeGap
    visible: isOpen || closeAnim.running
    color: "transparent"

    anchor.item: callerItem
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.margins.bottom: 0

    property string _peekPrevAddress: ""
    property bool   _peeking: false
    property int    _hoverRefCount: 0

    // عدّاد الهوفر لا يفتح النافذة مباشرة حتى يحترم showDelay
    function hoverEnter() {
        _hoverRefCount++
        _hideTimer.stop()
    }

    function hoverLeave() {
        _hoverRefCount = Math.max(0, _hoverRefCount - 1)
        if (_hoverRefCount === 0) {
            _showTimer.stop()
            _hideTimer.restart()
        }
    }

    function _fmtAddr(raw) {
        if (!raw) return ""
        return raw.startsWith("0x") ? raw : ("0x" + raw)
    }

    function _focusCmd(address) {
        return "hl.dsp.focus({ window = \"address:" + address + "\" })"
    }

    function startPeek(address) {
        if (!SettingsManager.dockPreviewHoverPeek) return
        if (!address) return
        const cur = root._fmtAddr(Hyprland.activeToplevel?.address ?? "")
        if (!_peeking) {
            _peekPrevAddress = cur
            _peeking = true
        }
        if (cur === address) return
        Hyprland.dispatch(root._focusCmd(address))
    }

    function endPeek() {
        if (!_peeking) return
        _peeking = false
        if (_peekPrevAddress !== "")
            Hyprland.dispatch(root._focusCmd(_peekPrevAddress))
        _peekPrevAddress = ""
    }

    Timer {
        id: _peekDebounce
        interval: 120
        repeat: false
        property string pendingAddress: ""
        onTriggered: root.startPeek(pendingAddress)
    }

    function requestPeek(address) {
        if (!SettingsManager.dockPreviewHoverPeek) return
        _peekDebounce.pendingAddress = address
        _peekDebounce.restart()
    }

    function cancelPeekRequest() {
        _peekDebounce.stop()
    }

    onIsOpenChanged: {
        if (isOpen) {
            closeAnim.stop()
            openAnim.start()
            root.currentIndex = -1
            if (SettingsManager.dockPreviewKeyboardNav)
                _keyNav.forceActiveFocus()
        } else {
            openAnim.stop()
            closeAnim.start()
            cancelPeekRequest()
            endPeek()
            root.currentIndex = -1
            root._hoverRefCount = 0
        }
    }

    function _addressAt(index) {
        if (index < 0 || index >= root.toplevels.length) return ""
        return root._fmtAddr(root.toplevels[index]?.address)
    }

    function moveSelection(delta) {
        if (!root.hasWindows) return
        const count = root.toplevels.length
        let idx = root.currentIndex
        idx = (idx < 0) ? (delta > 0 ? 0 : count - 1) : (idx + delta + count) % count
        root.currentIndex = idx
        root.cancelPeekRequest()
        root.startPeek(root._addressAt(idx))
        _hideTimer.stop()
    }

    function selectCurrent() {
        if (root.currentIndex < 0 || root.currentIndex >= root.toplevels.length) return
        const tl = root.toplevels[root.currentIndex]
        root.cancelPeekRequest()
        root._peeking = false
        root._peekPrevAddress = ""
        root.isOpen = false
        root.focusRequested(tl)
    }

    function closeCurrent() {
        if (root.currentIndex < 0 || root.currentIndex >= root.toplevels.length) return
        root.closeRequested(root.toplevels[root.currentIndex])
    }

    function requestShow() {
        _hideTimer.stop()
        if (root.hasWindows && !root.isOpen)
            _showTimer.restart()
    }

    function cancelShow() {
        _showTimer.stop()
    }

    function requestHide() {
        _showTimer.stop()
        if (root._hoverRefCount === 0)
            _hideTimer.restart()
    }

    function forceHide() {
        _showTimer.stop()
        _hideTimer.stop()
        root._hoverRefCount = 0
        root.isOpen = false
    }

    Timer {
        id: _showTimer
        interval: root.showDelay
        repeat: false
        onTriggered: {
            if (root.hasWindows)
                root.isOpen = true
        }
    }

    Timer {
        id: _hideTimer
        interval: root.hideDelay
        repeat: false
        onTriggered: {
            if (root._hoverRefCount === 0)
                root.isOpen = false
        }
    }

    onHasWindowsChanged: {
        if (!hasWindows) forceHide()
    }

    HoverHandler {
        id: _callerHoverHandler
        target: root.callerItem
        enabled: SettingsManager.dockPreviewEnabled
        onHoveredChanged: {
            if (hovered) {
                root.hoverEnter()
                root.requestShow()
            } else {
                root.hoverLeave()
            }
        }
    }

    SpringAnimation {
        id: openAnim
        target: root
        property: "animProgress"
        to: 1.0
        spring: 5.0
        damping: 0.75
        epsilon: 0.001
    }

    NumberAnimation {
        id: closeAnim
        target: root
        property: "animProgress"
        to: 0.0
        duration: 150
        easing.type: Easing.InCubic
    }

    // الجسر في الأسفل بين بطاقة المعاينة وأيقونة الدوك لمنع انقطاع الهوفر
    MouseArea {
        id: _bridgeArea
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: root._bridgeGap
        hoverEnabled: true
        onEntered: root.hoverEnter()
        onExited:  root.hoverLeave()
    }

    Item {
        id: _keyNav
        anchors.fill: parent
        focus: root.isOpen && SettingsManager.dockPreviewKeyboardNav
        Keys.onLeftPressed:   root.moveSelection(-1)
        Keys.onRightPressed:  root.moveSelection(1)
        Keys.onReturnPressed: root.selectCurrent()
        Keys.onEnterPressed:  root.selectCurrent()
        Keys.onDeletePressed: root.closeCurrent()
        Keys.onEscapePressed: root.isOpen = false
    }

    Rectangle {
        id: _card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root._cardHeight
        radius: 24
        color: Qt.alpha(Theme.m3_surfaceContainer, SettingsManager.dockPreviewOpacity)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
        border.width: 1

        transformOrigin: Item.Bottom
        scale: 0.90 + root.animProgress * 0.10
        opacity: root.animProgress

        transform: Translate {
            y: (1.0 - root.animProgress) * 15
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.25)
            shadowBlur: 24.0
            shadowVerticalOffset: 8
        }

        HoverHandler {
            id: _cardHover
            onHoveredChanged: {
                if (hovered) root.hoverEnter()
                else         root.hoverLeave()
            }
        }

        WheelHandler {
            target: null
            onWheel: (event) => {
                if (event.angleDelta.y > 0 || event.angleDelta.x > 0)
                    root.moveSelection(-1)
                else
                    root.moveSelection(1)
                event.accepted = true
            }
        }

        Row {
            id: _previewRow
            anchors.centerIn: parent
            spacing: 12
            z: 1

            Repeater {
                model: root.toplevels

                delegate: Rectangle {
                    id: previewCard
                    required property var modelData
                    required property int index

                    Component.onDestruction: {
                        if (cardHoverHandler.hovered)
                            root.hoverLeave()
                        if (closeBtnHover.containsMouse)
                            root.hoverLeave()
                    }

                    readonly property string address: root._fmtAddr(modelData?.address)
                    readonly property bool isActive:
                        Hyprland.activeToplevel?.address === modelData.address
                    readonly property bool isSelected:
                        root.currentIndex === index
                    readonly property bool isMinimized:
                        modelData.workspace?.name === "special:minimized"
                    readonly property string workspaceName:
                        modelData.workspace?.name ?? ""
                    readonly property var waylandHandle: modelData?.wayland ?? null

                    width: SettingsManager.dockPreviewCardWidth
                    height: SettingsManager.dockPreviewCardHeight
                    radius: 16

                    HoverHandler {
                        id: cardHoverHandler
                        onHoveredChanged: {
                            if (hovered) {
                                root.hoverEnter()
                                root.currentIndex = previewCard.index
                                root.requestPeek(previewCard.address)
                            } else {
                                root.hoverLeave()
                            }
                        }
                    }

                    readonly property bool highlighted: cardHoverHandler.hovered || previewCard.isSelected

                    color: previewCard.highlighted
                        ? Qt.alpha(Theme.m3_secondaryContainer, 0.6)
                        : (isActive ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
                                    : Qt.alpha(Theme.m3_surfaceContainerLowest, 0.9))

                    border.color: isActive
                        ? Theme.m3_primary
                        : (previewCard.highlighted ? Theme.m3_outline : "transparent")
                    border.width: isActive ? 2 : (previewCard.highlighted ? 1 : 0)

                    Behavior on color        { ColorAnimation { duration: 200; easing.type: Easing.OutQuad } }
                    Behavior on border.color { ColorAnimation { duration: 200 } }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 250
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.5
                        }
                    }
                    scale: previewCard.highlighted ? 1.05 : 1.0
                    z: previewCard.highlighted ? 10 : 1

                    ColumnLayout {
                        id: _cardContent
                        z: 1
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6

                        Rectangle {
                            id: _thumbBox
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 12
                            color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.8)
                            clip: true
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: 1

                            ScreencopyView {
                                id: _screencopy
                                anchors.fill: parent
                                live: SettingsManager.dockPreviewLiveThumbnail && root.isOpen && previewCard.waylandHandle !== null
                                captureSource: previewCard.waylandHandle
                                constraintSize.width: parent.width
                                constraintSize.height: parent.height

                                Behavior on opacity { NumberAnimation { duration: 200 } }
                                opacity: hasContent ? 1.0 : 0.0
                            }

                            Image {
                                anchors.centerIn: parent
                                width: 48; height: 48
                                visible: SettingsManager.dockPreviewShowAppIcon && _screencopy.hasContent !== true
                                source: root.appIcon !== "" ? ("image://icon/" + root.appIcon) : ""
                                mipmap: true
                                asynchronous: true
                                opacity: 0.7
                            }

                            // شارة التصغير أو رقم مساحة العمل
                            Rectangle {
                                visible: previewCard.isMinimized || (previewCard.workspaceName !== "" && !previewCard.workspaceName.startsWith("special:"))
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.margins: 6
                                height: 22
                                width: Math.max(22, _wsBadgeText.implicitWidth + 10)
                                radius: 11
                                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
                                border.width: 1
                                z: 3
                                Text {
                                    id: _wsBadgeText
                                    anchors.centerIn: parent
                                    text: previewCard.isMinimized ? "󰖰" : previewCard.workspaceName
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                }
                            }

                            Rectangle {
                                id: _closeBtn
                                visible: SettingsManager.dockPreviewCloseButton && previewCard.highlighted
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 6
                                width: 26; height: 26; radius: 13
                                z: 5

                                color: closeBtnHover.containsMouse
                                    ? "#E53935"
                                    : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)

                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰅖"
                                    font.pixelSize: 14
                                    color: closeBtnHover.containsMouse
                                        ? "#FFFFFF"
                                        : Theme.m3_onSurface
                                }

                                MouseArea {
                                    id: closeBtnHover
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    propagateComposedEvents: false
                                    onClicked: (mouse) => {
                                        mouse.accepted = true
                                        root.closeRequested(previewCard.modelData)
                                    }
                                    onEntered: root.hoverEnter()
                                    onExited:  root.hoverLeave()
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: SettingsManager.dockPreviewShowTitle
                            text: previewCard.modelData.title ?? root.appName
                            font.pixelSize: 12
                            font.weight: previewCard.isActive ? Font.Bold : Font.Medium
                            color: previewCard.isActive ? Theme.m3_primary : Theme.m3_onSurface
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    MouseArea {
                        id: cardClickArea
                        anchors.fill: parent
                        z: 0
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                        onWheel: (wheel) => {
                            if (wheel.angleDelta.y > 0 || wheel.angleDelta.x > 0) {
                                root.moveSelection(-1)
                            } else {
                                root.moveSelection(1)
                            }
                            wheel.accepted = true
                        }

                        onClicked: (mouse) => {
                            if (mouse.button === Qt.MiddleButton) {
                                root.closeRequested(previewCard.modelData)
                            } else {
                                root.currentIndex = previewCard.index
                                root.selectCurrent()
                            }
                        }
                    }
                }
            }
        }
    }
}