// DockLauncherBtn.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Bar.modules
import qs.components.AppsLauncher.AppsLauncherV2

Item {
    id: btnRoot

    property bool isVertical: false
    property real iconSz:     48
    property real dockMouseX: -1
    property real dockMouseY: -1
    property bool magnify:    true
    property real magnifyScl: 1.5
    property int  magnifySpd: 3
    property bool bounce:     true
    property bool showLabel:  false
    property string labelText: "التطبيقات"

    property real _bounceY: 0
    property bool _isOpen:  false

    readonly property real _sz:     iconSz > 4 ? iconSz : 48
    readonly property real _iconSz: _sz * 0.82

    readonly property real _labelHeight: 20
    property real _labelProgress: showLabel ? 1 : 0
    Behavior on _labelProgress {
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }

    implicitWidth:  _sz * 1.2
    implicitHeight: _sz + 14 + _labelHeight * _labelProgress
    z: _ma.containsMouse ? 10 : 1

    readonly property real _factor: {
        if (!btnRoot.magnify) return 1.0
        const ref = btnRoot.isVertical ? btnRoot.dockMouseY : btnRoot.dockMouseX
        if (ref < 0) return 1.0
        const self  = btnRoot.isVertical
                      ? btnRoot.y + btnRoot.height / 2
                      : btnRoot.x + btnRoot.width / 2
        const limit = btnRoot._sz * Math.max(1, btnRoot.magnifySpd)
        const dist  = Math.abs(ref - self)
        if (dist >= limit) return 1.0
        const t = 1.0 - (dist / limit)
        return 1.0 + (Math.max(1, btnRoot.magnifyScl) - 1.0) * t * t * (3.0 - 2.0 * t)
    }

    readonly property real _liftY: !btnRoot.magnify ? 0 : -(btnRoot._factor - 1) * btnRoot._iconSz * 0.5

    function _syncOpenState() {
        const it = launcherLoader.item
        if (!it) {
            btnRoot._isOpen = false
            return
        }
        btnRoot._isOpen = (it.isOpen !== undefined) ? Boolean(it.isOpen) : Boolean(it.visible)
    }

    Connections {
        target: launcherLoader
        function onItemChanged() { btnRoot._syncOpenState() }
    }

    Connections {
        target: launcherLoader.item
        ignoreUnknownSignals: true
        function onVisibleChanged() { btnRoot._syncOpenState() }
        function onIsOpenChanged()  { btnRoot._syncOpenState() }
    }

    SequentialAnimation on _bounceY {
        id: bounceAnimation
        running: false
        NumberAnimation { to: -10; duration: 110; easing.type: Easing.OutCubic }
        NumberAnimation { to: 2;   duration: 90;  easing.type: Easing.InOutQuad }
        NumberAnimation { to: 0;   duration: 80;  easing.type: Easing.OutBack; easing.overshoot: 1.4 }
    }

    BarTooltip {
        id: _tooltip
        callerItem:            btnRoot
        text:                  btnRoot.labelText
        anchor.edges:          Edges.Top
        anchor.gravity:        Edges.Top
        anchor.margins.bottom: 5
    }

    Item {
        id: visual
        anchors.fill: parent

        // طبقة التحويم (M3 State Layer)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10 + btnRoot._liftY + btnRoot._bounceY - (height - btnRoot._iconSz) / 2
            width:   btnRoot._iconSz * 1.15
            height:  btnRoot._iconSz * 1.15
            radius:  btnRoot._iconSz * 0.26
            opacity: _ma.containsMouse ? 1 : 0
            color:   Qt.alpha(Theme.m3_onSurface, 0.08)

            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on y       { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        // زر اللانشر بنفس أبعاد وارتكاز AdaptiveIcon في DockItem
        Rectangle {
            id: _btn
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10 + btnRoot._liftY + btnRoot._bounceY
            width:  btnRoot._iconSz
            height: btnRoot._iconSz
            radius: btnRoot._iconSz * 0.22

            color: btnRoot._isOpen
                   ? Qt.alpha(Theme.m3_primaryContainer, 0.95)
                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
            border.color: btnRoot._isOpen
                          ? Qt.alpha(Theme.m3_primary, 0.45)
                          : Qt.alpha(Theme.m3_outlineVariant, 0.25)
            border.width: 1

            transformOrigin: Item.Bottom
            scale: _ma.containsPress ? btnRoot._factor * 0.88 : btnRoot._factor

            Behavior on scale {
                NumberAnimation { duration: 120; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
            }
            Behavior on y {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
            Behavior on color        { ColorAnimation { duration: 180 } }
            Behavior on border.color { ColorAnimation { duration: 180 } }

            MaterialSymbol {
                anchors.centerIn: parent
                icon:          "apps"
                size:          btnRoot._iconSz * 0.56
                filled:        btnRoot._isOpen
                iconWeight:    btnRoot._isOpen ? 500 : 400
                variant:       "Rounded"
                animateChange: true
                color:         btnRoot._isOpen
                               ? Theme.m3_onPrimaryContainer
                               : Theme.m3_onSurface
            }
        }

        // مؤشر حالة اللانشر السفلي
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom:           parent.bottom
            anchors.bottomMargin:     2 + btnRoot._labelHeight * btnRoot._labelProgress
            width:   btnRoot._isOpen
                     ? (_ma.containsMouse ? 20 : 16)
                     : (_ma.containsMouse ? 6 : 0)
            height:  3
            radius:  2
            opacity: (btnRoot._isOpen || _ma.containsMouse) ? 1 : 0
            color:   btnRoot._isOpen
                     ? Theme.m3_primary
                     : Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)

            Behavior on width   { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Behavior on color   { ColorAnimation  { duration: 180 } }
        }

        // التسمية السفلية عند تفعيل dockShowLabels
        Text {
            visible: btnRoot._labelProgress > 0.01
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom:           parent.bottom
            anchors.bottomMargin:     3
            width: btnRoot.implicitWidth - 4
            text:  btnRoot.labelText
            font.pixelSize: 10
            font.weight:    Font.Medium
            color:          Theme.m3_onSurfaceVariant
            elide:          Text.ElideRight
            maximumLineCount: 1
            horizontalAlignment: Text.AlignHCenter

            opacity: Math.max(0, (btnRoot._labelProgress - 0.35) / 0.65)
            transform: Translate { y: (1 - btnRoot._labelProgress) * 6 }
        }
    }

    MouseArea {
        id: _ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor

        onEntered: {
            if (btnRoot._labelProgress < 0.5)
                _tooltip.show()
        }
        onExited: _tooltip.hide()

        onClicked: {
            _tooltip.hide()
            if (btnRoot.bounce)
                bounceAnimation.restart()
            if (!launcherLoader.item)
                launcherLoader.loading = true
            if (launcherLoader.item) {
                launcherLoader.item.visible = !launcherLoader.item.visible
                btnRoot._syncOpenState()
            }
        }
    }

    LazyLoader {
        id: launcherLoader
        loading: false

        LauncherWindowV2 {}
    }
}