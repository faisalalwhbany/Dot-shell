// DockTrashBtn.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Bar.modules

Item {
    id: trashRoot

    property bool   isVertical: false
    property real   iconSz:     48
    property real   dockMouseX: -1
    property real   dockMouseY: -1
    property bool   magnify:    true
    property real   magnifyScl: 1.5
    property int    magnifySpd: 3
    property bool   bounce:     true
    property bool   showLabel:  false
    property string labelText:  "سلة المهملات"

    property real _bounceY:     0
    property real _shakeAngle:  0
    property int  _trashCount:  0
    property bool _popupActive: false

    signal popupStateChanged(bool isOpen)

    readonly property bool _isEmpty:   _trashCount <= 0
    readonly property int  _fillLevel: _trashCount <= 0 ? 0 : (_trashCount < 15 ? 1 : 2)
    readonly property real _sz:        iconSz > 4 ? iconSz : 48
    readonly property real _iconSz:    _sz * 0.82

    readonly property string _dynamicIcon: {
        switch (_fillLevel) {
            case 0:  return "delete"
            case 1:  return "delete_sweep"
            default: return "delete_forever"
        }
    }

    readonly property color _bgTone: {
        switch (_fillLevel) {
            case 0:  return Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
            case 1:  return Qt.alpha(Theme.m3_secondaryContainer, 0.90)
            default: return Qt.alpha(Theme.m3_errorContainer, 0.90)
        }
    }

    readonly property color _borderTone: {
        switch (_fillLevel) {
            case 0:  return Qt.alpha(Theme.m3_outlineVariant, 0.25)
            case 1:  return Qt.alpha(Theme.m3_secondary, 0.35)
            default: return Qt.alpha(Theme.m3_error, 0.45)
        }
    }

    readonly property color _fgTone: {
        switch (_fillLevel) {
            case 0:  return Theme.m3_onSurface
            case 1:  return Theme.m3_onSecondaryContainer
            default: return Theme.m3_onErrorContainer
        }
    }

    readonly property real _labelHeight: 20
    property real _labelProgress: showLabel ? 1 : 0
    Behavior on _labelProgress {
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }

    implicitWidth:  _sz * 1.2
    implicitHeight: _sz + 14 + _labelHeight * _labelProgress
    z: _ma.containsMouse ? 10 : 1

    readonly property real _factor: {
        if (!trashRoot.magnify) return 1.0
        const ref = trashRoot.isVertical ? trashRoot.dockMouseY : trashRoot.dockMouseX
        if (ref < 0) return 1.0
        const self  = trashRoot.isVertical
                      ? trashRoot.y + trashRoot.height / 2
                      : trashRoot.x + trashRoot.width / 2
        const limit = trashRoot._sz * Math.max(1, trashRoot.magnifySpd)
        const dist  = Math.abs(ref - self)
        if (dist >= limit) return 1.0
        const t = 1.0 - (dist / limit)
        return 1.0 + (Math.max(1, trashRoot.magnifyScl) - 1.0) * t * t * (3.0 - 2.0 * t)
    }

    readonly property real _liftY: !trashRoot.magnify ? 0 : -(trashRoot._factor - 1) * trashRoot._iconSz * 0.5

    function openTrash() {
        if (trashRoot.bounce)
            bounceAnimation.restart()

        Quickshell.execDetached([
            "bash", "-lc",
            "if command -v dolphin >/dev/null 2>&1; then dolphin trash:/; "
            + "elif command -v nautilus >/dev/null 2>&1; then nautilus trash:///; "
            + "elif command -v thunar >/dev/null 2>&1; then thunar trash:///; "
            + "elif command -v nemo >/dev/null 2>&1; then nemo trash:///; "
            + "elif command -v pcmanfm >/dev/null 2>&1; then pcmanfm trash:///; "
            + "else xdg-open trash:/// || xdg-open \"$HOME/.local/share/Trash/files\"; fi"
        ])
    }

    function emptyTrash() {
        if (trashRoot._isEmpty) return
        const deletedCount = trashRoot._trashCount
        if (trashRoot.bounce)
            bounceAnimation.restart()
        emptyEffectAnim.restart()

        Quickshell.execDetached([
            "bash", "-lc",
            "if command -v gio >/dev/null 2>&1; then gio trash --empty; "
            + "else rm -rf \"$HOME/.local/share/Trash/files\"/* \"$HOME/.local/share/Trash/info\"/* 2>/dev/null; fi && "
            + "if command -v notify-send >/dev/null 2>&1; then "
            + "notify-send -a 'سلة المهملات' -i user-trash 'تم إفراغ سلة المهملات' \"تم حذف " + deletedCount + " عنصر بنجاح\"; fi"
        ])
    }

    function showContextMenu() {
        menuLoader.active = true
        menuLoader.openAfterLoad = true
        if (menuLoader.status === Loader.Ready && menuLoader.item) {
            menuLoader.openAfterLoad = false
            menuLoader.item.toggle()
        }
    }

    function _setPopupActive(active) {
        if (trashRoot._popupActive === active) return
        trashRoot._popupActive = active
        trashRoot.popupStateChanged(active)
    }

    Component.onDestruction: trashRoot._setPopupActive(false)

    // مراقب لحظي لعدّاد سلة المهملات
    Process {
        id: trashWatcher
        running: true
        command: [
            "bash", "-lc",
            "dir=\"$HOME/.local/share/Trash/files\"; "
            + "mkdir -p \"$dir\"; "
            + "ls -A \"$dir\" 2>/dev/null | wc -l; "
            + "if command -v inotifywait >/dev/null 2>&1; then "
            + "  inotifywait -m -q -e create,delete,moved_to,moved_from \"$dir\" | while read -r _; do "
            + "    ls -A \"$dir\" 2>/dev/null | wc -l; "
            + "  done; "
            + "else "
            + "  while sleep 2; do ls -A \"$dir\" 2>/dev/null | wc -l; done; "
            + "fi"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const n = parseInt(line.trim(), 10)
                if (!isNaN(n))
                    trashRoot._trashCount = n
            }
        }
    }

    SequentialAnimation on _bounceY {
        id: bounceAnimation
        running: false
        NumberAnimation { to: -10; duration: 110; easing.type: Easing.OutCubic }
        NumberAnimation { to: 2;   duration: 90;  easing.type: Easing.InOutQuad }
        NumberAnimation { to: 0;   duration: 80;  easing.type: Easing.OutBack; easing.overshoot: 1.4 }
    }

    ParallelAnimation {
        id: emptyEffectAnim

        SequentialAnimation {
            NumberAnimation { target: trashRoot; property: "_shakeAngle"; to: -12; duration: 60; easing.type: Easing.OutQuad }
            NumberAnimation { target: trashRoot; property: "_shakeAngle"; to:  12; duration: 75; easing.type: Easing.InOutQuad }
            NumberAnimation { target: trashRoot; property: "_shakeAngle"; to:  -7; duration: 70; easing.type: Easing.InOutQuad }
            NumberAnimation { target: trashRoot; property: "_shakeAngle"; to:   4; duration: 60; easing.type: Easing.InOutQuad }
            NumberAnimation { target: trashRoot; property: "_shakeAngle"; to:   0; duration: 65; easing.type: Easing.OutBack }
        }

        SequentialAnimation {
            PropertyAction  { target: _pulseRing; property: "visible"; value: true }
            PropertyAction  { target: _pulseRing; property: "scale";   value: 0.9 }
            PropertyAction  { target: _pulseRing; property: "opacity"; value: 0.85 }
            ParallelAnimation {
                NumberAnimation { target: _pulseRing; property: "scale";   to: 1.55; duration: 360; easing.type: Easing.OutCubic }
                NumberAnimation { target: _pulseRing; property: "opacity"; to: 0.0;  duration: 360; easing.type: Easing.OutQuad }
            }
            PropertyAction  { target: _pulseRing; property: "visible"; value: false }
        }
    }

    BarTooltip {
        id: _tooltip
        callerItem:            trashRoot
        text:                  trashRoot._isEmpty
                               ? trashRoot.labelText + " (فارغة)"
                               : trashRoot.labelText + " (" + trashRoot._trashCount + ")"
        anchor.edges:          Edges.Top
        anchor.gravity:        Edges.Top
        anchor.margins.bottom: 5
    }

    // قائمة السياق بتحميل كسول مع تأكيد مدمج
    Component {
        id: trashMenuComponent
        BasePopup {
            id: trashMenu
            callerItem:     trashRoot
            popupWidth:     228
            popupHeight:    _trashMenuCol.implicitHeight + 16
            anchor.item:    trashRoot
            anchor.edges:   Edges.Top
            anchor.gravity: Edges.Top
            marginTop:      0

            property bool confirmingEmpty: false

            onIsOpenChanged: {
                if (!isOpen) confirmingEmpty = false
                trashRoot._setPopupActive(isOpen)
            }

            Item {
                anchors.fill: parent
                focus: trashMenu.isOpen
                Keys.onEscapePressed: trashMenu.isOpen = false
            }

            Column {
                id: _trashMenuCol
                anchors {
                    top:     parent.top
                    left:    parent.left
                    right:   parent.right
                    margins: 8
                }
                spacing: 2

                Item {
                    width:  parent.width
                    height: 44

                    RowLayout {
                        anchors {
                            fill:        parent
                            leftMargin:  10
                            rightMargin: 10
                        }
                        spacing: 10

                        MaterialSymbol {
                            icon:    trashRoot._dynamicIcon
                            size:    20
                            filled:  trashRoot._fillLevel > 0
                            variant: "Rounded"
                            color:   trashRoot._fillLevel === 2
                                     ? Theme.m3_error
                                     : (trashRoot._fillLevel === 1 ? Theme.m3_secondary : Theme.m3_onSurfaceVariant)
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                width:          parent.width
                                text:           trashRoot.labelText
                                font.pixelSize: 13
                                font.weight:    Font.Bold
                                color:          Theme.m3_onSurface
                                elide:          Text.ElideRight
                            }

                            Text {
                                width:          parent.width
                                text:           trashRoot._isEmpty
                                                ? "السلة فارغة"
                                                : trashRoot._trashCount + " عنصر في السلة"
                                font.pixelSize: 10
                                color:          !trashRoot._isEmpty
                                                ? Theme.m3_error
                                                : Qt.alpha(Theme.m3_onSurface, 0.45)
                                elide:          Text.ElideRight
                            }
                        }
                    }
                }

                Rectangle {
                    width:  parent.width
                    height: 1
                    color:  Qt.alpha(Theme.m3_outlineVariant, 0.35)
                }

                DockMenuItem {
                    icon:     "󰏌"
                    label:    "فتح سلة المهملات"
                    subLabel: "استعراض الملفات المحذوفة"
                    onAct: {
                        trashMenu.isOpen = false
                        trashRoot.openTrash()
                    }
                }

                Rectangle {
                    width:  parent.width
                    height: 1
                    color:  Qt.alpha(Theme.m3_outlineVariant, 0.35)
                }

                DockMenuItem {
                    visible:  !trashMenu.confirmingEmpty
                    icon:     "󰆴"
                    label:    "إفراغ السلة"
                    subLabel: trashRoot._isEmpty
                              ? "لا توجد عناصر للحذف"
                              : "حذف " + trashRoot._trashCount + " عنصر نهائياً"
                    isDanger: true
                    enabled:  !trashRoot._isEmpty
                    onAct:    trashMenu.confirmingEmpty = true
                }

                Rectangle {
                    visible:      trashMenu.confirmingEmpty
                    width:        parent.width
                    height:       _confirmCol.implicitHeight + 16
                    radius:       10
                    color:        Qt.alpha(Theme.m3_errorContainer, 0.45)
                    border.color: Qt.alpha(Theme.m3_error, 0.35)
                    border.width: 1

                    Column {
                        id: _confirmCol
                        anchors {
                            fill:    parent
                            margins: 8
                        }
                        spacing: 8

                        Text {
                            width:               parent.width
                            text:                "تأكيد حذف " + trashRoot._trashCount + " عنصر نهائياً؟"
                            font.pixelSize:      11
                            font.weight:         Font.Bold
                            color:               Theme.m3_onErrorContainer
                            wrapMode:            Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                        }

                        RowLayout {
                            width:   parent.width
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                height: 28
                                radius: 8
                                color:  _cancelMa.containsMouse
                                        ? Qt.alpha(Theme.m3_onSurface, 0.12)
                                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text:           "إلغاء"
                                    font.pixelSize: 11
                                    font.weight:    Font.Medium
                                    color:          Theme.m3_onSurface
                                }

                                MouseArea {
                                    id: _cancelMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape:  Qt.PointingHandCursor
                                    onClicked:    trashMenu.confirmingEmpty = false
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 28
                                radius: 8
                                color:  _confirmMa.containsMouse
                                        ? Qt.darker(Theme.m3_error, 1.1)
                                        : Theme.m3_error
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text:           "إفراغ الآن"
                                    font.pixelSize: 11
                                    font.weight:    Font.Bold
                                    color:          Theme.m3_onError
                                }

                                MouseArea {
                                    id: _confirmMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape:  Qt.PointingHandCursor
                                    onClicked: {
                                        trashMenu.confirmingEmpty = false
                                        trashMenu.isOpen = false
                                        trashRoot.emptyTrash()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: menuLoader
        active: false
        asynchronous: true
        sourceComponent: trashMenuComponent
        property bool openAfterLoad: false
        onLoaded: {
            if (item && openAfterLoad) {
                openAfterLoad = false
                item.toggle()
            }
        }
    }

    Item {
        id: visual
        anchors.fill: parent

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10 + trashRoot._liftY + trashRoot._bounceY - (height - trashRoot._iconSz) / 2
            width:   trashRoot._iconSz * 1.15
            height:  trashRoot._iconSz * 1.15
            radius:  trashRoot._iconSz * 0.26
            opacity: (_ma.containsMouse && !(menuLoader.item && menuLoader.item.isOpen)) ? 1 : 0
            color:   Qt.alpha(Theme.m3_onSurface, 0.08)

            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on y       { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        // حلقة النبض البصرية عند الإفراغ
        Rectangle {
            id: _pulseRing
            visible: false
            anchors.centerIn: _btn
            width:        _btn.width
            height:       _btn.height
            radius:       _btn.radius
            color:        "transparent"
            border.color: Theme.m3_error
            border.width: 2
        }

        Rectangle {
            id: _btn
            anchors.horizontalCenter: parent.horizontalCenter
            y:        10 + trashRoot._liftY + trashRoot._bounceY
            width:    trashRoot._iconSz
            height:   trashRoot._iconSz
            radius:   trashRoot._iconSz * 0.22
            rotation: trashRoot._shakeAngle

            color:        trashRoot._bgTone
            border.color: trashRoot._borderTone
            border.width: 1

            transformOrigin: Item.Bottom
            scale: _ma.containsPress ? trashRoot._factor * 0.88 : trashRoot._factor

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
                icon:          trashRoot._dynamicIcon
                size:          trashRoot._iconSz * 0.56
                filled:        trashRoot._fillLevel > 0
                iconWeight:    trashRoot._fillLevel === 2 ? 600 : (trashRoot._fillLevel === 1 ? 500 : 400)
                variant:       "Rounded"
                animateChange: true
                color:         trashRoot._fgTone
            }

            Rectangle {
                visible: !trashRoot._isEmpty
                anchors.top:         parent.top
                anchors.right:       parent.right
                anchors.topMargin:   -4
                anchors.rightMargin: -4
                height: 16
                width:  Math.max(16, _badgeText.implicitWidth + 8)
                radius: 8
                color:  trashRoot._fillLevel === 2 ? Theme.m3_error : Theme.m3_secondary

                Behavior on color { ColorAnimation { duration: 180 } }

                Text {
                    id: _badgeText
                    anchors.centerIn: parent
                    text:           trashRoot._trashCount > 99 ? "99+" : String(trashRoot._trashCount)
                    font.pixelSize: 9
                    font.weight:    Font.Bold
                    color:          trashRoot._fillLevel === 2 ? Theme.m3_onError : Theme.m3_onSecondary
                }
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom:           parent.bottom
            anchors.bottomMargin:     2 + trashRoot._labelHeight * trashRoot._labelProgress
            width:   !trashRoot._isEmpty
                     ? (_ma.containsMouse ? 16 : 12)
                     : (_ma.containsMouse ? 6 : 0)
            height:  3
            radius:  2
            opacity: (!trashRoot._isEmpty || _ma.containsMouse) ? 1 : 0
            color:   trashRoot._fillLevel === 2
                     ? Theme.m3_error
                     : (trashRoot._fillLevel === 1 ? Theme.m3_secondary : Qt.alpha(Theme.m3_onSurfaceVariant, 0.55))

            Behavior on width   { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Behavior on color   { ColorAnimation  { duration: 180 } }
        }

        Text {
            visible: trashRoot._labelProgress > 0.01
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom:           parent.bottom
            anchors.bottomMargin:     3
            width: trashRoot.implicitWidth - 4
            text:  trashRoot.labelText
            font.pixelSize: 10
            font.weight:    Font.Medium
            color:          Theme.m3_onSurfaceVariant
            elide:          Text.ElideRight
            maximumLineCount: 1
            horizontalAlignment: Text.AlignHCenter

            opacity: Math.max(0, (trashRoot._labelProgress - 0.35) / 0.65)
            transform: Translate { y: (1 - trashRoot._labelProgress) * 6 }
        }
    }

    MouseArea {
        id: _ma
        anchors.fill:    parent
        hoverEnabled:    true
        cursorShape:     Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onEntered: {
            if (trashRoot._labelProgress < 0.5)
                _tooltip.show()
        }
        onExited: _tooltip.hide()

        onClicked: function(mouse) {
            _tooltip.hide()
            if (mouse.button === Qt.RightButton) {
                trashRoot.showContextMenu()
            } else {
                trashRoot.openTrash()
            }
        }
    }
}