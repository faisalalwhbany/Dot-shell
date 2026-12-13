// MusicEqualizer.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.modules
import qs.services

Item {
    id: root

    // =========================
    // State
    // =========================
    property var eqData: ({
        "b1":0,"b2":0,"b3":0,"b4":0,"b5":0,
        "b6":0,"b7":0,"b8":0,"b9":0,"b10":0,
        "preset":"Flat"
    })

    property bool   isEqEnabled:       true
    property var    localOutputPresets: []
    property string _presetsBase:       ""
    property string activeOutputPreset: ""
    property string _pendingLoadPreset: ""

    readonly property int eqLockDuration: 3000
    property real         lastEqUpdate:   0

    // ── اسم البريسيت النشط الموحّد ──
    readonly property string activePresetLabel: {
        if (!root.isEqEnabled)              return "معطّل"
        if (root.activeOutputPreset !== "") return root.activeOutputPreset
        return root.eqData.preset || "Flat"
    }

    // =========================
    // Helpers
    // =========================
    function execCmd(cmdStr) {
        var safe = JSON.stringify(cmdStr)
        Qt.createQmlObject(
            'import Quickshell.Io; Process {' +
            'running: true;' +
            'command: ["bash", "-c", ' + safe + '];' +
            'onExited: (code) => { destroy() }' +
            '}', root)
    }

    // ══════════════════════════════════════════════════
    // ── EasyEffects & Data Logic
    // ══════════════════════════════════════════════════

    Process {
        id: _checkRunning
        command: ["pgrep", "-x", "easyeffects"]
        running: false
        onExited: code => {
            if (code === 0) {
                root.isEqEnabled = true
                _readActivePresets.running = true
                _readBypassState.running   = true
            } else {
                root.isEqEnabled = false
            }
        }
    }

    Process {
        id: _startEasyEffects
        command: ["easyeffects", "--gapplication-service"]
        running: false
        onExited: { _serviceReadyTimer.restart() }
    }

    Timer {
        id: _serviceReadyTimer
        interval: 1200; repeat: false
        onTriggered: {
            if (!root.isEqEnabled) return
            _readActivePresets.running = true
            _readBypassState.running   = true
            if (root._pendingLoadPreset !== "") {
                execCmd("easyeffects -l \"" + root._pendingLoadPreset + "\"")
                root.activeOutputPreset = root._pendingLoadPreset
                root._pendingLoadPreset = ""
            }
        }
    }

    Process {
        id: _stopEasyEffects
        command: ["pkill", "-x", "easyeffects"]
        running: false
        onExited: {
            root.isEqEnabled        = false
            root.activeOutputPreset = ""
            root._pendingLoadPreset = ""
        }
    }

    function loadPreset(name) {
        if (name === "") return
        if (!root.isEqEnabled) {
            root._pendingLoadPreset = name
            root.isEqEnabled = true
            _startEasyEffects.running = true
            return
        }
        execCmd("easyeffects -l \"" + name + "\"")
        root.activeOutputPreset = name
    }

    Process {
        id: _readActivePresets
        command: ["bash", "-c",
            "gsettings get com.github.wwmm.easyeffects last-used-output-preset 2>/dev/null | tr -d \"'\""
        ]
        running: false
        property string _buf: ""
        stdout: SplitParser {
            onRead: data => { _readActivePresets._buf += data + "\n" }
        }
        onExited: {
            const line = _readActivePresets._buf.trim()
            _readActivePresets._buf = ""
            if (line !== "") root.activeOutputPreset = line
        }
    }

    Process {
        id: _readBypassState
        command: ["easyeffects", "-b", "3"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                if (!root.isEqEnabled) return
                const t = data.trim().toLowerCase()
                if (t.includes("true"))  root.isEqEnabled = false
                if (t.includes("false")) root.isEqEnabled = true
            }
        }
    }

    Timer {
        id: _watchdog
        interval: 3000; repeat: true
        running: root.isEqEnabled
        onTriggered: { if (!_checkWatchdog.running) _checkWatchdog.running = true }
    }

    Process {
        id: _checkWatchdog
        command: ["pgrep", "-x", "easyeffects"]
        running: false
        onExited: code => {
            if (code !== 0 && root.isEqEnabled) {
                root.isEqEnabled        = false
                root.activeOutputPreset = ""
                root._pendingLoadPreset = ""
            }
        }
    }

    Process {
        id: _readAllPresets
        command: [
            "bash", "-c",
            "for BASE in \"$HOME/.local/share/easyeffects\" \"$HOME/.var/app/com.github.wwmm.easyeffects/config/easyeffects\" \"$HOME/.config/easyeffects\"; do" +
            "  if [ -d \"$BASE/output\" ]; then" +
            "    for f in \"$BASE/output/\"*.json; do" +
            "      [ -f \"$f\" ] && basename \"$f\" .json;" +
            "    done;" +
            "    break;" +
            "  fi;" +
            "done"
        ]
        running: false
        property string _buf: ""
        stdout: SplitParser {
            onRead: data => { _readAllPresets._buf += data + "\n" }
        }
        onExited: {
            const txt = _readAllPresets._buf
            _readAllPresets._buf = ""
            let outList = []
            for (const line of txt.split("\n")) {
                const t = line.trim()
                if (t !== "" && !t.endsWith("*.json")) outList.push(t)
            }
            root.localOutputPresets = outList
        }
    }

    function reloadPresets() { _readAllPresets.running = true }

    function applyPresetOptimistically(presetName) {
        if (!root.isEqEnabled) return
        var presets = {
            "Flat":    [0,0,0,0,0,0,0,0,0,0],
            "Bass":    [5,7,5,2,1,0,0,0,1,2],
            "Treble":  [-2,-1,0,1,2,3,4,5,6,6],
            "Vocal":   [-2,-1,1,3,5,5,4,2,1,0],
            "Pop":     [2,4,2,0,1,2,4,2,1,2],
            "Rock":    [5,4,2,-1,-2,-1,2,4,5,6],
            "Jazz":    [3,3,1,1,1,1,2,1,2,3],
            "Classic": [0,1,2,2,2,2,1,2,3,4]
        }
        if (!presets[presetName]) return
        var temp = Object.assign({}, root.eqData)
        for (var i = 0; i < 10; i++) temp["b" + (i+1)] = presets[presetName][i]
        temp.preset = presetName
        root.eqData = temp
        root.lastEqUpdate = Date.now()
        root.activeOutputPreset = ""
        execCmd("$HOME/.config/quickshell/components/Dashboard/MusicTab/equalizer.sh preset " + presetName)
    }

    // =========================
    // Polling
    // =========================
    Timer {
        id: pollingTimer
        interval: 500
        running: root.visible && root.isEqEnabled
        repeat: true; triggeredOnStart: true
        onTriggered: { if (!eqProc.running) eqProc.running = true }
    }

    Process {
        id: eqProc
        command: ["bash", "-c",
            "$HOME/.config/quickshell/components/Dashboard/MusicTab/equalizer.sh get"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!this.text) return
                if (Date.now() - root.lastEqUpdate < root.eqLockDuration) return
                var out = this.text.trim()
                if (!out.length) return
                try {
                    var p = JSON.parse(out)
                    root.eqData = p
                    if (p.enabled !== undefined) root.isEqEnabled = p.enabled
                } catch(e) {}
            }
        }
    }

    // =========================
    // Initialization
    // =========================
    Component.onCompleted: {
        _readAllPresets.running = true
        _checkRunning.running   = true
    }

    // =========================
    // UI Layout
    // =========================
    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        // ══════════════════════════════════════════════════
        // ── Header: SwitchOption بدلاً من المفتاح الداخلي ──
        // ══════════════════════════════════════════════════
        SwitchOption {
            id: eqSwitch
            Layout.fillWidth: true

            title:       "المعادل الصوتي"
            description: root.activePresetLabel
            icon:        "󱎔"
            checked:     root.isEqEnabled
            enabled:     true

            onToggled: (value) => {
                if (value) {
                    root.isEqEnabled = true
                    _startEasyEffects.running = true
                } else {
                    _stopEasyEffects.running = true
                }
            }
        }

        // ── Sliders Area ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 28
            color: Theme.m3_surfaceContainerLow
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3); border.width: 1
            opacity: root.isEqEnabled ? 1.0 : 0.5
            enabled: root.isEqEnabled
            Behavior on opacity { NumberAnimation { duration: 350; easing.type: Easing.InOutCubic } }

            RowLayout {
                anchors.fill: parent; anchors.margins: 20; spacing: 10
                Repeater {
                    model: [
                        {key:"b1", label:"31"},  {key:"b2", label:"63"},
                        {key:"b3", label:"125"}, {key:"b4", label:"250"},
                        {key:"b5", label:"500"}, {key:"b6", label:"1K"},
                        {key:"b7", label:"2K"},  {key:"b8", label:"4K"},
                        {key:"b9", label:"8K"},  {key:"b10",label:"16K"}
                    ]
                    delegate: ColumnLayout {
                        Layout.fillWidth: true; spacing: 14

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: (root.eqData[modelData.key] > 0 ? "+" : "") + root.eqData[modelData.key]
                            color: root.eqData[modelData.key] === 0 ? Theme.m3_onSurfaceVariant
                                 : root.eqData[modelData.key] > 0   ? Theme.m3_primary
                                 :                                     Theme.m3_tertiary
                            font.pixelSize: 13; font.weight: Font.ExtraBold
                            font.family: "JetBrains Mono"
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }

                        CenteredSlider {
                            size: "xs"
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillHeight: true
                            value: {
                                if (!pressed) {
                                    var v = Number(root.eqData[modelData.key])
                                    return isNaN(v) ? 0 : v
                                }
                                return value
                            }
                            onMoved: {
                                var temp = Object.assign({}, root.eqData)
                                temp[modelData.key] = Math.round(value)
                                temp.preset = "Custom"
                                root.eqData = temp
                                root.lastEqUpdate = Date.now()
                            }
                            onUserReleased: (finalValue) => {
                                root.lastEqUpdate = Date.now()
                                root.activeOutputPreset = ""
                                var bandNum = modelData.key.replace("b", "")
                                root.execCmd(
                                    "$HOME/.config/quickshell/components/Dashboard/MusicTab/equalizer.sh set_band "
                                    + bandNum + " " + finalValue
                                    + " && sleep 0.05"
                                    + " && $HOME/.config/quickshell/components/Dashboard/MusicTab/equalizer.sh apply"
                                )
                                var temp = Object.assign({}, root.eqData)
                                temp[modelData.key] = finalValue
                                temp.preset = "Custom"
                                root.eqData = temp
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.label
                            color: Theme.m3_onSurfaceVariant || "white"
                            opacity: 0.8
                            font.pixelSize: 12; font.weight: Font.DemiBold
                            font.family: "JetBrains Mono"
                        }
                    }
                }
            }
        }

        // ── Quick Presets Grid ──
        GridLayout {
            Layout.fillWidth: true
            columns: 4; columnSpacing: 10; rowSpacing: 10
            opacity: root.isEqEnabled ? 1.0 : 0.5
            enabled: root.isEqEnabled
            Behavior on opacity { NumberAnimation { duration: 350 } }

            Repeater {
                model: ["Flat","Bass","Treble","Vocal","Pop","Rock","Jazz","Classic"]
                delegate: Rectangle {
                    required property string modelData
                    Layout.fillWidth: true; Layout.preferredHeight: 48; radius: 24

                    readonly property bool active: root.eqData.preset === modelData
                        && root.activeOutputPreset === ""

                    color: active
                        ? Theme.m3_primaryContainer
                        : (pMouse.containsMouse
                            ? Theme.m3_surfaceContainerHighest
                            : Theme.m3_surfaceContainerLow)
                    border.color: active ? Theme.m3_primary : "transparent"
                    border.width: active ? 2 : 0

                    scale: pMouse.pressed ? 0.94 : (pMouse.containsMouse ? 1.02 : 1.0)
                    Behavior on scale { SpringAnimation { spring: 3; damping: 0.2; mass: 1.0 } }
                    Behavior on color { ColorAnimation { duration: 200 } }

                    Text {
                        anchors.centerIn: parent; text: parent.modelData
                        color: parent.active ? Theme.m3_onPrimaryContainer : (Theme.m3_onSurfaceVariant || "white")
                        font.pixelSize: 13; font.family: "JetBrains Mono"
                        font.weight: parent.active ? Font.ExtraBold : Font.DemiBold
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }

                    MouseArea {
                        id: pMouse; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.applyPresetOptimistically(parent.modelData)
                    }
                }
            }
        }

        // ── EasyEffects Presets Button ──
        Rectangle {
            Layout.fillWidth: true
            height: 60; radius: 24
            color: presetsOverlay.visible ? Theme.m3_primaryContainer : Theme.m3_surfaceContainer
            border.color: presetsOverlay.visible ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
            border.width: 1
            Behavior on color { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                spacing: 14

                Rectangle {
                    width: 36; height: 36; radius: 18
                    color: presetsOverlay.visible ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                    Behavior on color { ColorAnimation { duration: 250 } }
                    Text {
                        anchors.centerIn: parent
                        text: "󰕾"; font.pixelSize: 18
                        color: presetsOverlay.visible ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    Text {
                        text: "ملفات ضبط EasyEffects"
                        font.pixelSize: 14; font.weight: Font.ExtraBold
                        color: presetsOverlay.visible ? Theme.m3_onPrimaryContainer : (Theme.m3_onSurface || "white")
                    }
                    Text {
                        text: {
                            var count  = root.localOutputPresets.length
                            var active = root.activeOutputPreset
                            var str    = count > 0 ? count + " بريسيت متاح" : "لا توجد ملفات"
                            return str + (active !== "" && root.isEqEnabled ? " • المفعّل: " + active : "")
                        }
                        font.pixelSize: 12; color: Theme.m3_onSurfaceVariant || "gray"
                        elide: Text.ElideRight
                    }
                }

                Text {
                    text: "󰅀"; font.pixelSize: 20
                    color: presetsOverlay.visible ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                    rotation: presetsOverlay.visible ? 180 : 0
                    Behavior on rotation {
                        NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                    }
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: presetsOverlay.visible = !presetsOverlay.visible
            }
        }

    } // end main ColumnLayout

    // ══════════════════════════════════════════════════
    // ── Floating Presets Overlay
    // ══════════════════════════════════════════════════
    Item {
        id: presetsOverlay
        visible: false
        anchors.fill: parent
        z: 999

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha("#000000", 0.5)
            opacity: presetsOverlay.visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: presetsOverlay.visible = false }
        }

        Rectangle {
            id: presetsCard
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Math.min(parent.height * 0.75, 480)
            radius: 32
            color: Theme.m3_surfaceContainer
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4); border.width: 1

            // إلغاء الانحناء من الأسفل
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 32; color: parent.color
            }

            transform: Translate { id: _slideT; y: presetsCard.height }
            states: State {
                name: "open"; when: presetsOverlay.visible
                PropertyChanges { target: _slideT; y: 0 }
            }
            transitions: Transition {
                NumberAnimation {
                    target: _slideT; property: "y"
                    duration: 400; easing.type: Easing.OutExpo
                }
            }

            // Drag Handle
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top; anchors.topMargin: 12
                width: 48; height: 6; radius: 3
                color: Theme.m3_onSurfaceVariant; opacity: 0.4
            }

            RowLayout {
                id: _cardHeader
                anchors {
                    top: parent.top; topMargin: 30
                    left: parent.left; leftMargin: 24
                    right: parent.right; rightMargin: 20
                }
                spacing: 12
                Text { text: "󰕾"; font.pixelSize: 24; color: Theme.m3_primary }
                Text {
                    Layout.fillWidth: true
                    text: "EasyEffects Presets"
                    font.pixelSize: 18; font.weight: Font.ExtraBold
                    color: Theme.m3_onSurface || "white"
                }
                Rectangle {
                    width: 36; height: 36; radius: 18
                    color: closeM.containsMouse ? Theme.m3_surfaceContainerHighest : "transparent"
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Text {
                        anchors.centerIn: parent; text: "󰅖"
                        font.pixelSize: 20; color: Theme.m3_onSurfaceVariant
                    }
                    MouseArea {
                        id: closeM; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: presetsOverlay.visible = false
                    }
                }
            }

            ScrollView {
                id: _presetsScroll
                anchors {
                    top: _cardHeader.bottom; topMargin: 16
                    left: parent.left; leftMargin: 16
                    right: parent.right; rightMargin: 16
                    bottom: parent.bottom; bottomMargin: 16
                }
                clip: true
                contentWidth: availableWidth
                ScrollBar.vertical.policy: ScrollBar.AsNeeded
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                ColumnLayout {
                    width: _presetsScroll.availableWidth
                    spacing: 8

                    // ── Empty State ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 32; Layout.bottomMargin: 32
                        spacing: 12
                        visible: root.localOutputPresets.length === 0

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 64; height: 64; radius: 32
                            color: Theme.m3_surfaceContainerHighest
                            Text {
                                anchors.centerIn: parent; text: "󰗹"
                                font.pixelSize: 30; color: Theme.m3_onSurfaceVariant
                            }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "لا توجد ملفات ضبط"
                            font.pixelSize: 16; font.weight: Font.ExtraBold
                            color: Theme.m3_onSurface || "white"
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "تأكد من إضافتها داخل تطبيق EasyEffects"
                            font.pixelSize: 13; color: Theme.m3_onSurfaceVariant
                        }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 8
                            height: 36; radius: 18
                            implicitWidth: rLbl.implicitWidth + 32
                            color: Theme.m3_primaryContainer
                            Text {
                                id: rLbl; anchors.centerIn: parent
                                text: "تحديث"; font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onPrimaryContainer
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: root.reloadPresets()
                            }
                        }
                    }

                    // ── Preset Items ──
                    Repeater {
                        model: root.localOutputPresets
                        delegate: Rectangle {
                            required property string modelData
                            Layout.fillWidth: true
                            height: 60; radius: 20

                            readonly property bool isActive: root.isEqEnabled
                                && modelData === root.activeOutputPreset

                            color: isActive
                                ? Theme.m3_primaryContainer
                                : (iM.containsMouse
                                    ? Theme.m3_surfaceContainerHigh
                                    : Theme.m3_surfaceContainerLow)
                            border.color: isActive ? Theme.m3_primary : "transparent"
                            border.width: isActive ? 1.5 : 0

                            scale: iM.pressed ? 0.96 : 1.0
                            Behavior on scale { SpringAnimation { spring: 4; damping: 0.2; mass: 1.0 } }
                            Behavior on color { ColorAnimation { duration: 200 } }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                                spacing: 14

                                Text {
                                    text: isActive ? "󰄵" : "󰄴"; font.pixelSize: 22
                                    color: isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                    Behavior on color { ColorAnimation { duration: 200 } }
                                }

                                Text {
                                    Layout.fillWidth: true; text: modelData
                                    font.pixelSize: 15; font.family: "JetBrains Mono"
                                    font.weight: isActive ? Font.ExtraBold : Font.DemiBold
                                    color: isActive
                                        ? Theme.m3_onPrimaryContainer
                                        : (Theme.m3_onSurface || "white")
                                    elide: Text.ElideRight
                                    Behavior on color { ColorAnimation { duration: 200 } }
                                }

                                Rectangle {
                                    visible: isActive
                                    height: 26; radius: 13
                                    implicitWidth: aBadge.implicitWidth + 20
                                    color: Theme.m3_primary
                                    Text {
                                        id: aBadge; anchors.centerIn: parent
                                        text: "مفعّل"
                                        font.pixelSize: 12; font.weight: Font.ExtraBold
                                        color: Theme.m3_onPrimary
                                    }
                                }

                                Rectangle {
                                    visible: !isActive && iM.containsMouse
                                    width: 32; height: 32; radius: 16
                                    color: Theme.m3_surfaceContainerHighest
                                    Text {
                                        anchors.centerIn: parent; text: "󰐊"
                                        font.pixelSize: 14; color: Theme.m3_onSurfaceVariant
                                    }
                                }
                            }

                            MouseArea {
                                id: iM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.loadPreset(parent.modelData)
                                    presetsOverlay.visible = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}