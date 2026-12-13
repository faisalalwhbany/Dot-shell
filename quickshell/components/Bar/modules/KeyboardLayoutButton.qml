// components/Bar/KeyboardLayoutButton.qml
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.themes 1.0
import qs.services

BarPill {
    id: root

    property var layoutLabels: ({
        "us":  "EN",  "ara": "ع",  "ar":  "ع",
        "fr":  "FR",  "de":  "DE", "es":  "ES",
        "ru":  "RU",  "ir":  "ف",  "tr":  "TR"
    })

    property string currentLang:      "EN"
    property string hyprlandKeyboard: ""  // ← اسم لوحة Hyprland الدقيق

    isActive:      false
    implicitWidth: langText.implicitWidth + 32
    pillHeight:    28

    // ── قراءة لوحة Hyprland + التخطيط ─────────────────────
    Process {
        id: getLayoutProc
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    const kb   = data.keyboards.find(k => k.main === true)
                    if (!kb) return
                    
                    root.hyprlandKeyboard = kb.name           // ← حفظ اسم اللوحة
                    const layout = kb.active_keymap ?? ""
                    root.currentLang = root.layoutLabels[layout]
                                       ?? layout.substring(0, 2).toUpperCase()
                } catch (e) { console.warn("KeyboardLayoutButton:", e) }
            }
        }
        Component.onCompleted: running = true
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return
            getLayoutProc.running = false
            getLayoutProc.running = true
        }
    }

    // ── تبديل باستخدام اسم اللوحة الدقيق (مثل الأصلي) ─────
    onClicked: (mouse) => {
        if (!root.hyprlandKeyboard) return  // تأمين
        
        Quickshell.execDetached([
            "hyprctl", "switchxkblayout", 
            root.hyprlandKeyboard, "next"     // ← نفس الأصلي بالضبط
        ])
    }

    // ── نقطة اللون حسب التخطيطَين المحفوظَين ───────────────
    Rectangle {
        width:  6; height: 6; radius: 3
        anchors.left:           parent.left
        anchors.leftMargin:     10
        anchors.verticalCenter: parent.verticalCenter
        
        color: KeyboardService.currentLayout === SettingsManager.kbLayout1
            ? Qt.alpha(Theme.m3_primary, 0.9)      // أساسي
            : Qt.alpha(Theme.m3_primary, 0.6)      // ثانوي
        
        Behavior on color { ColorAnimation { duration: 200 } }
        
        SequentialAnimation on opacity {
            loops: Animation.Infinite
            NumberAnimation { to: 0.4; duration: 900; easing.type: Easing.OutSine }
            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InSine }
        }
    }

    // ── النص ───────────────────────────────────────────────
    Text {
        id: langText
        anchors.centerIn:               parent
        anchors.horizontalCenterOffset: 5
        
        text:               root.currentLang
        font.pixelSize:     11
        font.weight:        Font.Bold
        font.letterSpacing: 0.8
        color:              root.derivedFg
        
        Behavior on color { ColorAnimation { duration: 150 } }

        onTextChanged: switchAnim.restart()
        SequentialAnimation {
            id: switchAnim
            NumberAnimation { target: langText; property: "scale"; to: 0.6; duration: 80; easing.type: Easing.InCubic }
            NumberAnimation { target: langText; property: "scale"; to: 1.0; duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
        }
    }
}
