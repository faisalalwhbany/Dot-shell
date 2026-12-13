// VirtualKeyboard.qml — لوحة مفاتيح كمبيوتر كاملة (Full PC) بتصميم Gboard (Material 3 Expressive)
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

PanelWindow {
    id: kbWindow

    // ───────── الحالة والتحكم العام ─────────
    property bool open: false
    property bool dockedBottom: false
    property bool showFunctionRow: true
    property bool compactKeys: false

    property string lang: "ar"           // "ar" | "en"
    property string viewMode: "alpha"    // "alpha" | "emoji" | "numpad" | "clipboard"
    property int    emojiCategory: 0

    property bool shiftActive: false
    property bool capsLock: false
    property bool ctrlActive: false
    property bool altActive: false
    property bool superActive: false

    // الحافظة السريعة وسجل cliphist
    property string clipboardSnippet: ""
    property var    clipboardHistory: []

    // قائمة الأحرف البديلة عند الضغط المطول
    property var  altPopupChars: []
    property real altPopupX: 0
    property real altPopupY: 0
    property bool altPopupOpen: false

    // إحداثيات الوضع العائم
    property real floatX: (width - card.width) / 2
    property real floatY: height - card.height - 20

    readonly property int keyHeight: compactKeys ? 42 : 50

    visible: open || card.opacity > 0.01
    color: "transparent"
    screen: ScreenService.primaryMonitorInfo

    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.exclusiveZone: dockedBottom && open ? (card.height + 12) : 0
    WlrLayershell.keyboardFocus: WlrLayershell.None
    WlrLayershell.namespace: "quickshell:virtualKeyboard"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    mask: Region {
        item: hitMask
    }

    Item {
        id: hitMask
        x: card.x - 18
        y: card.y - 78
        width: card.width + 36
        height: card.height + 92
    }

    onOpenChanged: {
        if (open) {
            refreshClipboardSnippet()
            refreshClipboardHistory()
        } else {
            altPopupOpen = false
            if (viewMode === "clipboard") viewMode = "alpha"
        }
    }

    // ───────── قراءة الحافظة وسجل cliphist وحقن المفاتيح في Wayland ─────────
    Process { id: keyProc }

    Process {
        id: clipReadProc
        command: ["wl-paste", "-n"]
        stdout: StdioCollector {
            onStreamFinished: {
                const txt = String(text || "").replace(/\s+/g, " ").trim()
                kbWindow.clipboardSnippet = txt.length > 34 ? (txt.slice(0, 34) + "…") : txt
            }
        }
    }

    Process {
        id: clipHistProc
        command: ["sh", "-c", "command -v cliphist >/dev/null && cliphist list | head -n 12 || wl-paste -n"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").split("\n").filter(l => l.trim().length > 0)
                kbWindow.clipboardHistory = lines.map(line => {
                    const tabIdx = line.indexOf("\t")
                    if (tabIdx > 0 && /^\d+$/.test(line.slice(0, tabIdx))) {
                        return { id: line.slice(0, tabIdx), text: line.slice(tabIdx + 1) }
                    }
                    return { id: "", text: line }
                })
            }
        }
    }

    function refreshClipboardSnippet() {
        clipReadProc.running = false
        clipReadProc.running = true
    }

    function refreshClipboardHistory() {
        clipHistProc.running = false
        clipHistProc.running = true
    }

    function pasteHistoryItem(item) {
        if (item.id !== "") {
            _runShell("cliphist decode " + _escapeSh(item.id) + " | wl-copy && wtype -M ctrl -k v")
        } else {
            _runShell("printf '%s' " + _escapeSh(item.text) + " | wl-copy && wtype -M ctrl -k v")
        }
        viewMode = "alpha"
    }

    function _runShell(cmd) {
        keyProc.running = false
        keyProc.command = ["sh", "-c", cmd]
        keyProc.running = true
    }

    function _escapeSh(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function _resetOneShotModifiers() {
        if (shiftActive && !capsLock) shiftActive = false
        ctrlActive = false
        altActive = false
        superActive = false
    }

    // لصق نص Unicode/عربي مع الحفاظ على محتوى الحافظة الأصلي
    function _injectUnicode(str) {
        const esc = _escapeSh(str)
        _runShell(
            "OLD=$(wl-paste -n 2>/dev/null || true); " +
            "printf '%s' " + esc + " | wl-copy && " +
            "wtype -M ctrl -k v && " +
            "sleep 0.06 && " +
            "printf '%s' \"$OLD\" | wl-copy"
        )
    }

    function sendKeyObj(k) {
        altPopupOpen = false
        const shifted = shiftActive || capsLock
        const out = (shifted && k.s !== undefined)
                    ? k.s
                    : ((lang === "en" && shiftActive && !capsLock) ? k.n.toUpperCase() : k.n)

        if (ctrlActive || altActive || superActive) {
            let mods = ""
            if (ctrlActive)  mods += " -M ctrl"
            if (altActive)   mods += " -M alt"
            if (superActive) mods += " -M logo"
            if (shiftActive) mods += " -M shift"
            const baseKey = (k.code || k.n).toLowerCase()
            _runShell("wtype" + mods + " -k " + _escapeSh(baseKey))
            _resetOneShotModifiers()
            return
        }

        if (/[^\x20-\x7E]/.test(out)) {
            _injectUnicode(out)
        } else {
            _runShell("wtype " + _escapeSh(out))
        }

        if (shiftActive && !capsLock) shiftActive = false
    }

    function sendChar(ch) {
        altPopupOpen = false
        if (/[^\x20-\x7E]/.test(ch)) {
            _injectUnicode(ch)
        } else {
            _runShell("wtype " + _escapeSh(ch))
        }
        if (shiftActive && !capsLock) shiftActive = false
    }

    function sendSpecial(wtypeKey) {
        altPopupOpen = false
        let mods = ""
        if (ctrlActive)  mods += " -M ctrl"
        if (altActive)   mods += " -M alt"
        if (superActive) mods += " -M logo"
        if (shiftActive) mods += " -M shift"

        _runShell("wtype" + mods + " -k " + wtypeKey)
        _resetOneShotModifiers()
    }

    function sendShortcut(mod, key, withShift) {
        altPopupOpen = false
        const sh = withShift ? " -M shift" : ""
        _runShell("wtype -M " + mod + sh + " -k " + key)
        if (key === "c" || key === "x") {
            clipDelayRefresh.restart()
        }
    }

    Timer {
        id: clipDelayRefresh
        interval: 90
        onTriggered: {
            kbWindow.refreshClipboardSnippet()
            kbWindow.refreshClipboardHistory()
        }
    }

    // ───────── تخطيط لوحة مفاتيح الكمبيوتر الكاملة (104-Key PC Layout) ─────────
    readonly property var fnRowKeys: [
        { label: "Esc",   key: "Escape", isEsc: true },
        { label: "F1",    key: "F1" },
        { label: "F2",    key: "F2" },
        { label: "F3",    key: "F3" },
        { label: "F4",    key: "F4" },
        { label: "F5",    key: "F5" },
        { label: "F6",    key: "F6" },
        { label: "F7",    key: "F7" },
        { label: "F8",    key: "F8" },
        { label: "F9",    key: "F9" },
        { label: "F10",   key: "F10" },
        { label: "F11",   key: "F11" },
        { label: "F12",   key: "F12" },
        { label: "PrtSc", key: "Print" },
        { label: "Del",   key: "Delete", isDanger: true }
    ]

    readonly property var numRowKeys: [
        { n: "`", s: "~", code: "grave" },
        { n: "1", s: "!" },
        { n: "2", s: "@" },
        { n: "3", s: "#" },
        { n: "4", s: "$" },
        { n: "5", s: "%" },
        { n: "6", s: "^" },
        { n: "7", s: "&" },
        { n: "8", s: "*" },
        { n: "9", s: "(" },
        { n: "0", s: ")" },
        { n: "-", s: "_", code: "minus" },
        { n: "=", s: "+", code: "equal" }
    ]

    readonly property var enRow1: [
        { n: "q", s: "Q" }, { n: "w", s: "W" }, { n: "e", s: "E" }, { n: "r", s: "R" },
        { n: "t", s: "T" }, { n: "y", s: "Y" }, { n: "u", s: "U" }, { n: "i", s: "I" },
        { n: "o", s: "O" }, { n: "p", s: "P" },
        { n: "[", s: "{", code: "bracketleft" },
        { n: "]", s: "}", code: "bracketright" },
        { n: "\\", s: "|", code: "backslash" }
    ]
    readonly property var enRow2: [
        { n: "a", s: "A" }, { n: "s", s: "S" }, { n: "d", s: "D" }, { n: "f", s: "F" },
        { n: "g", s: "G" }, { n: "h", s: "H" }, { n: "j", s: "J" }, { n: "k", s: "K" },
        { n: "l", s: "L" },
        { n: ";", s: ":", code: "semicolon" },
        { n: "'", s: "\"", code: "apostrophe" }
    ]
    readonly property var enRow3: [
        { n: "z", s: "Z" }, { n: "x", s: "X" }, { n: "c", s: "C" }, { n: "v", s: "V" },
        { n: "b", s: "B" }, { n: "n", s: "N" }, { n: "m", s: "M" },
        { n: ",", s: "<", code: "comma" },
        { n: ".", s: ">", code: "period" },
        { n: "/", s: "?", code: "slash" }
    ]

    readonly property var arRow1: [
        { n: "ض", s: "َ", code: "q" }, { n: "ص", s: "ً", code: "w" }, { n: "ث", s: "ُ", code: "e" },
        { n: "ق", s: "ٌ", code: "r" }, { n: "ف", s: "لإ", code: "t" }, { n: "غ", s: "إ", code: "y" },
        { n: "ع", s: "‘", code: "u" }, { n: "ه", s: "÷", code: "i" }, { n: "خ", s: "×", code: "o" },
        { n: "ح", s: "؛", code: "p" }, { n: "ج", s: "<", code: "bracketleft" }, { n: "د", s: ">", code: "bracketright" },
        { n: "\\", s: "|", code: "backslash" }
    ]
    readonly property var arRow2: [
        { n: "ش", s: "ِ", code: "a" }, { n: "س", s: "ٍ", code: "s" }, { n: "ي", s: "]", code: "d" },
        { n: "ب", s: "[", code: "f" }, { n: "ل", s: "لأ", code: "g" }, { n: "ا", s: "أ", code: "h" },
        { n: "ت", s: "ـ", code: "j" }, { n: "ن", s: "،", code: "k" }, { n: "م", s: "/", code: "l" },
        { n: "ك", s: ":", code: "semicolon" }, { n: "ط", s: "\"", code: "apostrophe" }
    ]
    readonly property var arRow3: [
        { n: "ئ", s: "~", code: "z" }, { n: "ء", s: "ْ", code: "x" }, { n: "ؤ", s: "}", code: "c" },
        { n: "ر", s: "{", code: "v" }, { n: "لا", s: "لآ", code: "b" }, { n: "ى", s: "آ", code: "n" },
        { n: "ة", s: "’", code: "m" }, { n: "و", s: ",", code: "comma" }, { n: "ز", s: ".", code: "period" },
        { n: "ظ", s: "؟", code: "slash" }
    ]

    readonly property var row1Keys: lang === "ar" ? arRow1 : enRow1
    readonly property var row2Keys: lang === "ar" ? arRow2 : enRow2
    readonly property var row3Keys: lang === "ar" ? arRow3 : enRow3

    readonly property var altMap: ({
        "ا": ["أ", "إ", "آ", "ى", "ٱ"],
        "ه": ["ة"],
        "ي": ["ئ", "ى"],
        "و": ["ؤ"],
        "ل": ["لا", "لأ", "لإ", "لآ"],
        "ت": ["ة"],
        "د": ["ذ"],
        "ط": ["ظ"],
        "ع": ["غ"],
        "ح": ["خ", "ج"],
        "س": ["ش"],
        "ص": ["ض"],
        "ر": ["ز"],
        ".": ["،", "؟", "!", ":", ";", "…"],
        ",": ["،", "؛", "?"],
        "a": ["á", "à", "â", "ä", "@"],
        "e": ["é", "è", "ê", "ë"],
        "i": ["í", "ì", "î", "ï"],
        "o": ["ó", "ò", "ô", "ö"],
        "u": ["ú", "ù", "û", "ü"]
    })

    readonly property var emojiCategories: [
        { icon: "mood",       items: ["😀","😂","🤣","😊","😍","🥰","😎","🤔","😅","😭","😡","🤯","🥳","😴","🤝","🙏","👍","👎","👏","🔥","✨","💯","❤️","💔","🎉","🎊","⭐","✅","❌","⚠️"] },
        { icon: "laptop_mac", items: ["💻","🖥️","⌨️","🖱️","📱","🐧","⚙️","🔧","🛠️","🚀","⚡","🔋","🔌","📡","🔒","🔑","📁","📝","📌","📎","🌐","📊","📈","💡","🔔","🔍","🗑️","📋","✂️","ℹ️"] },
        { icon: "calculate",  items: ["±","×","÷","≈","≠","≤","≥","∞","√","∑","π","°","%","‰","€","£","¥","﷼","©","®","™","§","¶","•","→","←","↑","↓","↔","✓"] }
    ]

    function openAltPopup(ch, item) {
        const alts = altMap[ch]
        if (!alts || alts.length === 0) return
        const p = item.mapToItem(card, item.width / 2, 0)
        const popupW = alts.length * 48 + 18
        altPopupChars = alts
        altPopupX = Math.max(14, Math.min(card.width - popupW - 14, p.x - popupW / 2))
        altPopupY = p.y - 60
        altPopupOpen = true
    }

    // ───────── بطاقة لوحة المفاتيح الكاملة (Gboard M3 Expressive) ─────────
    Rectangle {
        id: card

        width: Math.min(kbWindow.width - 24, 1240)
        height: mainCol.implicitHeight + 22

        x: kbWindow.dockedBottom
           ? (kbWindow.width - width) / 2
           : Math.max(12, Math.min(kbWindow.width - width - 12, kbWindow.floatX))
        y: kbWindow.dockedBottom
           ? (kbWindow.open ? kbWindow.height - height - 10 : kbWindow.height + 28)
           : (kbWindow.open ? Math.max(64, Math.min(kbWindow.height - height - 12, kbWindow.floatY)) : kbWindow.height + 28)

        opacity: kbWindow.open ? 1.0 : 0.0
        scale: kbWindow.open ? 1.0 : 0.94

        radius: kbWindow.dockedBottom ? 26 : 30
        color: Qt.alpha(Theme.m3_surfaceContainerLow || Theme.m3_surfaceContainerLowest, 0.97)
        border.width: 1.5
        border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.30)

        Behavior on y       { enabled: !dragHandler.active; NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        Behavior on x       { enabled: !dragHandler.active; NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.85 } }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.95
            shadowVerticalOffset: 10
            shadowColor: Qt.rgba(0, 0, 0, 0.36)
        }

        ColumnLayout {
            id: mainCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 11
            }
            spacing: 7

            // ══════ 1. شريط أدوات Gboard العلوي ══════
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 38

                DragHandler {
                    id: dragHandler
                    target: null
                    enabled: !kbWindow.dockedBottom
                    property real startX: 0
                    property real startY: 0
                    onActiveChanged: {
                        if (active) { startX = kbWindow.floatX; startY = kbWindow.floatY }
                    }
                    onTranslationChanged: {
                        if (active) {
                            kbWindow.floatX = startX + translation.x
                            kbWindow.floatY = startY + translation.y
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    spacing: 6

                    // أزرار أوضاع Gboard والأدوات
                    Repeater {
                        model: [
                            { icon: kbWindow.viewMode === "emoji" ? "keyboard" : "mood", active: kbWindow.viewMode === "emoji", action: () => kbWindow.viewMode = (kbWindow.viewMode === "emoji" ? "alpha" : "emoji") },
                            { icon: "dialpad",       active: kbWindow.viewMode === "numpad", action: () => kbWindow.viewMode = (kbWindow.viewMode === "numpad" ? "alpha" : "numpad") },
                            { icon: "assignment",    active: kbWindow.viewMode === "clipboard", action: () => {
                                if (kbWindow.viewMode === "clipboard") kbWindow.viewMode = "alpha"
                                else { kbWindow.refreshClipboardHistory(); kbWindow.viewMode = "clipboard" }
                            }},
                            { icon: "content_paste", active: false, action: () => kbWindow.sendShortcut("ctrl", "v", false) },
                            { icon: "terminal",      active: false, action: () => kbWindow.sendShortcut("ctrl", "v", true) },
                            { icon: "content_copy",  active: false, action: () => kbWindow.sendShortcut("ctrl", "c", false) },
                            { icon: "select_all",    active: false, action: () => kbWindow.sendShortcut("ctrl", "a", false) },
                            { icon: "undo",          active: false, action: () => kbWindow.sendShortcut("ctrl", "z", false) },
                            { icon: "function",      active: kbWindow.showFunctionRow, action: () => kbWindow.showFunctionRow = !kbWindow.showFunctionRow }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 34
                            radius: 17
                            color: modelData.active
                                   ? Theme.m3_secondaryContainer
                                   : (leftToolTap.pressed ? Theme.m3_surfaceContainerHighest : Qt.alpha(Theme.m3_onSurface, 0.05))
                            Behavior on color { ColorAnimation { duration: 120 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                size: 19
                                filled: modelData.active
                                color: modelData.active
                                       ? Theme.m3_onSecondaryContainer
                                       : Qt.alpha(Theme.m3_onSurface, 0.85)
                            }
                            TapHandler {
                                id: leftToolTap
                                onTapped: modelData.action()
                            }
                        }
                    }

                    // كبسولة اقتراح الحافظة الفوري
                    Rectangle {
                        visible: kbWindow.clipboardSnippet !== "" && !dragHandler.active && kbWindow.viewMode !== "clipboard"
                        Layout.maximumWidth: 230
                        Layout.preferredWidth: clipRow.implicitWidth + 20
                        Layout.preferredHeight: 32
                        radius: 16
                        color: clipTap.pressed ? Theme.m3_primaryContainer : Theme.m3_surfaceContainerHigh
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_primary, 0.25)

                        RowLayout {
                            id: clipRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol { icon: "assignment_turned_in"; size: 15; color: Theme.m3_primary }
                            Text {
                                Layout.maximumWidth: 175
                                text: kbWindow.clipboardSnippet
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                            }
                        }
                        TapHandler {
                            id: clipTap
                            onTapped: kbWindow.sendShortcut("ctrl", "v", false)
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // مقبض السحب الأوسط
                    Rectangle {
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 6
                        radius: 3
                        visible: !kbWindow.dockedBottom
                        color: dragHandler.active ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.26)
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }

                    Item { Layout.fillWidth: true }

                    // اختصارات Hyprland / Terminal السريعة
                    Repeater {
                        model: [
                            { label: "Ctrl+C", action: () => kbWindow.sendShortcut("ctrl", "c", false) },
                            { label: "Ctrl+L", action: () => kbWindow.sendShortcut("ctrl", "l", false) }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.preferredHeight: 28
                            Layout.preferredWidth: chipTxt.implicitWidth + 16
                            radius: 14
                            color: chipTap.pressed ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_onSurface, 0.06)
                            Text {
                                id: chipTxt
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: Qt.alpha(Theme.m3_onSurface, 0.8)
                            }
                            TapHandler { id: chipTap; onTapped: modelData.action() }
                        }
                    }

                    // شارة اللغة الحالية
                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 44
                        radius: 15
                        color: Theme.m3_primaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: kbWindow.lang === "ar" ? "ع" : "EN"
                            font.pixelSize: 12
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onPrimaryContainer
                        }
                        TapHandler {
                            onTapped: {
                                kbWindow.viewMode = "alpha"
                                kbWindow.lang = (kbWindow.lang === "ar" ? "en" : "ar")
                            }
                        }
                    }

                    Repeater {
                        model: [
                            { icon: kbWindow.compactKeys ? "unfold_more" : "unfold_less", active: kbWindow.compactKeys, danger: false, action: () => kbWindow.compactKeys = !kbWindow.compactKeys },
                            { icon: kbWindow.dockedBottom ? "picture_in_picture_alt" : "dock_to_bottom", active: kbWindow.dockedBottom, danger: false, action: () => kbWindow.dockedBottom = !kbWindow.dockedBottom },
                            { icon: "keyboard_hide", active: false, danger: true, action: () => kbWindow.open = false }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 34
                            radius: 17
                            color: modelData.danger
                                   ? Qt.alpha(Theme.m3_error, rightToolTap.pressed ? 0.28 : 0.14)
                                   : modelData.active
                                     ? Theme.m3_secondaryContainer
                                     : (rightToolTap.pressed ? Theme.m3_surfaceContainerHighest : Qt.alpha(Theme.m3_onSurface, 0.05))
                            Behavior on color { ColorAnimation { duration: 120 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                size: 19
                                filled: modelData.active
                                color: modelData.danger
                                       ? Theme.m3_error
                                       : modelData.active
                                         ? Theme.m3_onSecondaryContainer
                                         : Qt.alpha(Theme.m3_onSurface, 0.85)
                            }
                            TapHandler {
                                id: rightToolTap
                                onTapped: modelData.action()
                            }
                        }
                    }
                }
            }

            // ══════ 2. درج الحافظة المدمج (Gboard Clipboard Manager) ══════
            ColumnLayout {
                visible: kbWindow.viewMode === "clipboard"
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "سجل الحافظة السريع (انقر للصق الفوري)"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 96
                        radius: 15
                        color: Qt.alpha(Theme.m3_error, 0.14)
                        Text {
                            anchors.centerIn: parent
                            text: "مسح السجل"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_error
                        }
                        TapHandler {
                            onTapped: {
                                kbWindow._runShell("command -v cliphist >/dev/null && cliphist wipe; wl-copy -c")
                                kbWindow.clipboardHistory = []
                                kbWindow.clipboardSnippet = ""
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: kbWindow.clipboardHistory
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            radius: 14
                            color: histTap.pressed ? Theme.m3_primaryContainer : Theme.m3_surfaceContainerHigh
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.18)

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8
                                MaterialSymbol { icon: "content_paste"; size: 17; color: Theme.m3_primary }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.text.replace(/\s+/g, " ")
                                    font.pixelSize: 13
                                    color: Theme.m3_onSurface
                                    maximumLineCount: 2
                                    wrapMode: Text.WrapAnywhere
                                    elide: Text.ElideRight
                                }
                            }
                            TapHandler {
                                id: histTap
                                onTapped: kbWindow.pasteHistoryItem(modelData)
                            }
                        }
                    }
                }

                Text {
                    visible: kbWindow.clipboardHistory.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 24
                    Layout.bottomMargin: 24
                    text: "الحافظة فارغة حالياً"
                    font.pixelSize: 14
                    color: Qt.alpha(Theme.m3_onSurface, 0.55)
                }
            }
            // ══════ 3. لوحة الأرقام الكبيرة (Numpad & Calculator Mode — Gboard M3 Expressive) ══════
            RowLayout {
                visible: kbWindow.viewMode === "numpad"
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 10

                // ── عمود الرموز الرياضية السريعة على اليسار ──
                ColumnLayout {
                    Layout.preferredWidth: 110
                    Layout.fillWidth: false
                    spacing: 8

                    Repeater {
                        model: [
                            { t: "(", c: "(" },
                            { t: ")", c: ")" },
                            { t: "%", c: "%" },
                            { t: ",", c: "," }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 64
                            radius: symTap.pressed ? 20 : 15
                            scale: symTap.pressed ? 0.95 : 1.0
                            color: symTap.pressed ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6; damping: 0.45 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.t
                                font.pixelSize: 21
                                font.weight: Font.Bold
                                color: Theme.m3_onSecondaryContainer
                            }
                            TapHandler {
                                id: symTap
                                onTapped: kbWindow.sendChar(modelData.c)
                            }
                        }
                    }
                }

                // ── شبكة الأرقام والعمليات الحسابية الرئيسية (عريضة ومريحة للمس) ──
                GridLayout {
                    Layout.fillWidth: true
                    columns: 4
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: [
                            { t: "7", c: "7" }, { t: "8", c: "8" }, { t: "9", c: "9" }, { t: "÷", c: "/" },
                            { t: "4", c: "4" }, { t: "5", c: "5" }, { t: "6", c: "6" }, { t: "×", c: "*" },
                            { t: "1", c: "1" }, { t: "2", c: "2" }, { t: "3", c: "3" }, { t: "-", c: "-" },
                            { t: ".", c: "." }, { t: "0", c: "0" }, { t: "=", c: "=" }, { t: "+", c: "+" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isOp: "/ * - + =".indexOf(modelData.c) !== -1

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: 64
                            radius: npTap.pressed ? 22 : 16
                            scale: npTap.pressed ? 0.95 : 1.0
                            color: modelData.c === "="
                                   ? Theme.m3_tertiaryContainer
                                   : isOp
                                     ? Theme.m3_secondaryContainer
                                     : (npTap.pressed ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)
                            border.width: isOp ? 0 : 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.16)

                            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6; damping: 0.45 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.t
                                font.pixelSize: 25
                                font.weight: isOp ? Font.Bold : Font.DemiBold
                                color: modelData.c === "="
                                       ? Theme.m3_onTertiaryContainer
                                       : isOp
                                         ? Theme.m3_onSecondaryContainer
                                         : Theme.m3_onSurface
                            }

                            TapHandler {
                                id: npTap
                                onTapped: kbWindow.sendChar(modelData.c)
                            }
                        }
                    }
                }

                // ── عمود التحكم الجانبي المتوازن (Backspace / Space / ABC / Enter) ──
                ColumnLayout {
                    Layout.preferredWidth: 190
                    Layout.fillWidth: false
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        radius: npBsTap.pressed ? 20 : 16
                        scale: npBsTap.pressed ? 0.95 : 1.0
                        color: npBsTap.pressed ? Theme.m3_errorContainer : Theme.m3_secondaryContainer
                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.45 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "backspace"
                                size: 22
                                color: npBsTap.pressed ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "مسح"
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: npBsTap.pressed ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                            }
                        }

                        Timer { interval: 400; running: npBsTap.pressed; onTriggered: npBsRep.start() }
                        Timer {
                            id: npBsRep
                            interval: 50
                            repeat: true
                            onTriggered: { if (npBsTap.pressed) kbWindow.sendSpecial("BackSpace"); else stop() }
                        }
                        TapHandler { id: npBsTap; onTapped: kbWindow.sendSpecial("BackSpace") }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        radius: npSpTap.pressed ? 20 : 16
                        scale: npSpTap.pressed ? 0.95 : 1.0
                        color: npSpTap.pressed ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.45 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "space_bar"
                                size: 22
                                color: Theme.m3_onSecondaryContainer
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "مسافة"
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.m3_onSecondaryContainer
                            }
                        }
                        TapHandler { id: npSpTap; onTapped: kbWindow.sendChar(" ") }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        radius: npAbcTap.pressed ? 20 : 16
                        scale: npAbcTap.pressed ? 0.95 : 1.0
                        color: npAbcTap.pressed ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.45 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "keyboard"
                                size: 21
                                color: Theme.m3_onSecondaryContainer
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: kbWindow.lang === "ar" ? "أ ب ج" : "ABC"
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.m3_onSecondaryContainer
                            }
                        }
                        TapHandler { id: npAbcTap; onTapped: kbWindow.viewMode = "alpha" }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        radius: height / 2
                        scale: npEntTap.pressed ? 0.95 : 1.0
                        color: Theme.m3_primary
                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.45 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "إدخال"
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.m3_onPrimary
                            }
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "keyboard_return"
                                size: 22
                                filled: true
                                color: Theme.m3_onPrimary
                            }
                        }
                        TapHandler { id: npEntTap; onTapped: kbWindow.sendSpecial("Return") }
                    }
                }
            }

            // ══════ 4. لوحة الإيموجي والرموز المدمجة ══════
            ColumnLayout {
                visible: kbWindow.viewMode === "emoji"
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: kbWindow.emojiCategories
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: 18
                            color: kbWindow.emojiCategory === index ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.04)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                size: 21
                                filled: kbWindow.emojiCategory === index
                                color: kbWindow.emojiCategory === index ? Theme.m3_onSecondaryContainer : Qt.alpha(Theme.m3_onSurface, 0.75)
                            }
                            TapHandler { onTapped: kbWindow.emojiCategory = index }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 10
                    columnSpacing: 6
                    rowSpacing: 6
                    Repeater {
                        model: kbWindow.emojiCategories[kbWindow.emojiCategory].items
                        delegate: Rectangle {
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 46
                            radius: 14
                            color: emTap.pressed ? Theme.m3_surfaceContainerHighest : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: 24
                            }
                            TapHandler {
                                id: emTap
                                onTapped: kbWindow.sendChar(modelData)
                            }
                        }
                    }
                }
            }

            // ══════ 5. جسم لوحة مفاتيح الكمبيوتر الكاملة ══════
            ColumnLayout {
                visible: kbWindow.viewMode === "alpha"
                Layout.fillWidth: true
                spacing: 6

                // ── صف مفاتيح الوظائف العلوي ──
                RowLayout {
                    visible: kbWindow.showFunctionRow
                    Layout.fillWidth: true
                    spacing: 5

                    Repeater {
                        model: kbWindow.fnRowKeys
                        delegate: Rectangle {
                            id: fnKey
                            required property var modelData
                            readonly property bool down: fnTap.pressed

                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            radius: down ? 12 : 9
                            scale: down ? 0.94 : 1.0
                            color: modelData.isEsc
                                   ? Theme.m3_tertiaryContainer
                                   : modelData.isDanger
                                     ? Qt.alpha(Theme.m3_error, down ? 0.25 : 0.12)
                                     : (down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer)

                            Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6.0; damping: 0.45 } }

                            Text {
                                anchors.centerIn: parent
                                text: fnKey.modelData.label
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: fnKey.modelData.isEsc
                                       ? Theme.m3_onTertiaryContainer
                                       : fnKey.modelData.isDanger
                                         ? Theme.m3_error
                                         : Theme.m3_onSecondaryContainer
                            }
                            TapHandler {
                                id: fnTap
                                onTapped: kbWindow.sendSpecial(fnKey.modelData.key)
                            }
                        }
                    }
                }

                // ── الصف الأول: `~ | 1..0 | -_ | =+ | Backspace (مع سحب الحذف) | Home ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Repeater {
                        model: kbWindow.numRowKeys
                        delegate: Rectangle {
                            id: numKey
                            required property var modelData
                            readonly property bool down: numTap.pressed
                            readonly property bool shifted: kbWindow.shiftActive || kbWindow.capsLock
                            readonly property string mainChar: shifted ? modelData.s : modelData.n
                            readonly property string subChar:  shifted ? modelData.n : modelData.s

                            Layout.fillWidth: true
                            Layout.preferredHeight: kbWindow.keyHeight - 2
                            radius: down ? 14 : 11
                            scale: down ? 0.94 : 1.0
                            color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.14)

                            Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6.0; damping: 0.45 } }

                            Text {
                                text: numKey.subChar
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.topMargin: 3
                                anchors.leftMargin: 6
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Qt.alpha(Theme.m3_onSurface, 0.48)
                            }

                            Text {
                                text: numKey.mainChar
                                anchors.bottom: parent.bottom
                                anchors.right: parent.right
                                anchors.bottomMargin: 4
                                anchors.rightMargin: 8
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                                color: Theme.m3_onSurface
                            }

                            Rectangle {
                                visible: numKey.down
                                z: 40
                                width: Math.max(50, numKey.width + 10)
                                height: 56
                                radius: 15
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.top
                                anchors.bottomMargin: 6
                                color: Theme.m3_surfaceContainerHighest
                                border.width: 1.2
                                border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                Text {
                                    anchors.centerIn: parent
                                    text: numKey.mainChar
                                    font.pixelSize: 24
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }
                            }

                            TapHandler {
                                id: numTap
                                onTapped: kbWindow.sendKeyObj(numKey.modelData)
                            }
                        }
                    }

                    // زر Backspace مع ميزة Gboard Swipe-to-Delete (السحب لليسار يحذف كلمات)
                    Rectangle {
                        id: bsKey
                        readonly property bool down: bsTap.pressed || bsSwipe.active

                        Layout.preferredWidth: 96
                        Layout.preferredHeight: kbWindow.keyHeight - 2
                        radius: down ? 15 : 12
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_errorContainer : Theme.m3_secondaryContainer

                        Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.45 } }
                        Behavior on scale  { SpringAnimation { spring: 6.0; damping: 0.45 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: bsSwipe.active ? "delete_sweep" : "backspace"
                            size: 20
                            filled: bsKey.down
                            color: bsKey.down ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                        }

                        Timer { interval: 400; running: bsTap.pressed && !bsSwipe.active; onTriggered: bsRepeat.start() }
                        Timer {
                            id: bsRepeat
                            interval: 50
                            repeat: true
                            onTriggered: {
                                if (bsTap.pressed && !bsSwipe.active) kbWindow.sendSpecial("BackSpace")
                                else stop()
                            }
                        }

                        DragHandler {
                            id: bsSwipe
                            target: null
                            yAxis.enabled: false
                            property real lastStepX: 0
                            onActiveChanged: if (active) lastStepX = 0
                            onTranslationChanged: {
                                if (!active) return
                                if (translation.x - lastStepX <= -28) {
                                    kbWindow._runShell("wtype -M ctrl -k BackSpace")
                                    lastStepX = translation.x
                                }
                            }
                        }

                        TapHandler {
                            id: bsTap
                            onTapped: kbWindow.sendSpecial("BackSpace")
                        }
                    }

                    Rectangle {
                        id: homeKey
                        readonly property bool down: homeTap.pressed
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: kbWindow.keyHeight - 2
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "Home"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.m3_onSecondaryContainer
                        }
                        TapHandler { id: homeTap; onTapped: kbWindow.sendSpecial("Home") }
                    }
                }

                // ── الصف الثاني: Tab | Q..P [ ] \ | End ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Rectangle {
                        id: tabKey
                        readonly property bool down: tabTap.pressed
                        Layout.preferredWidth: 76
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 15 : 12
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: "Tab"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSecondaryContainer
                            }
                            MaterialSymbol {
                                icon: "keyboard_tab"
                                size: 17
                                color: Theme.m3_onSecondaryContainer
                            }
                        }
                        TapHandler { id: tabTap; onTapped: kbWindow.sendSpecial("Tab") }
                    }

                    Repeater {
                        model: kbWindow.row1Keys
                        delegate: Rectangle {
                            id: r1Key
                            required property var modelData
                            readonly property bool down: r1Tap.pressed
                            readonly property bool shifted: kbWindow.shiftActive || kbWindow.capsLock
                            readonly property string mainChar: shifted ? modelData.s : modelData.n
                            readonly property string subChar:  shifted ? modelData.n : modelData.s
                            readonly property var alts: kbWindow.altMap[modelData.n]
                            readonly property bool hasAlt: !!alts && alts.length > 0

                            Layout.fillWidth: true
                            Layout.preferredHeight: kbWindow.keyHeight
                            radius: down ? 15 : 11
                            scale: down ? 0.94 : 1.0
                            color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.14)

                            Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6.0; damping: 0.45 } }

                            Text {
                                visible: r1Key.subChar !== r1Key.mainChar.toLowerCase()
                                text: r1Key.subChar
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.topMargin: 3
                                anchors.leftMargin: 5
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            }

                            Text {
                                anchors.centerIn: parent
                                text: r1Key.mainChar
                                font.pixelSize: 19
                                font.weight: Font.Medium
                                color: Theme.m3_onSurface
                            }

                            Rectangle {
                                visible: r1Key.down && !kbWindow.altPopupOpen
                                z: 40
                                width: Math.max(52, r1Key.width + 10)
                                height: 58
                                radius: 15
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.top
                                anchors.bottomMargin: 6
                                color: Theme.m3_surfaceContainerHighest
                                border.width: 1.2
                                border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                Text {
                                    anchors.centerIn: parent
                                    text: r1Key.mainChar
                                    font.pixelSize: 26
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }
                            }

                            Timer {
                                interval: 360
                                running: r1Key.hasAlt && r1Key.down
                                onTriggered: kbWindow.openAltPopup(r1Key.modelData.n, r1Key)
                            }

                            TapHandler {
                                id: r1Tap
                                onTapped: { if (!kbWindow.altPopupOpen) kbWindow.sendKeyObj(r1Key.modelData) }
                            }
                        }
                    }

                    Rectangle {
                        id: endKey
                        readonly property bool down: endTap.pressed
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "End"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.m3_onSecondaryContainer
                        }
                        TapHandler { id: endTap; onTapped: kbWindow.sendSpecial("End") }
                    }
                }

                // ── الصف الثالث: CapsLock | A..L ; ' | Enter | PgUp ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Rectangle {
                        id: capsKey
                        readonly property bool down: capsTap.pressed
                        Layout.preferredWidth: 92
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 15 : 12
                        scale: down ? 0.94 : 1.0
                        color: kbWindow.capsLock
                               ? Theme.m3_primaryContainer
                               : (down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer)

                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            Rectangle {
                                width: 6; height: 6; radius: 3
                                anchors.verticalCenter: parent.verticalCenter
                                color: kbWindow.capsLock ? Theme.m3_primary : Qt.alpha(Theme.m3_onSecondaryContainer, 0.3)
                            }
                            Text {
                                text: "Caps"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: kbWindow.capsLock ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer
                            }
                        }
                        TapHandler {
                            id: capsTap
                            onTapped: {
                                kbWindow.capsLock = !kbWindow.capsLock
                                kbWindow.shiftActive = kbWindow.capsLock
                            }
                        }
                    }

                    Repeater {
                        model: kbWindow.row2Keys
                        delegate: Rectangle {
                            id: r2Key
                            required property var modelData
                            readonly property bool down: r2Tap.pressed
                            readonly property bool shifted: kbWindow.shiftActive || kbWindow.capsLock
                            readonly property string mainChar: shifted ? modelData.s : modelData.n
                            readonly property string subChar:  shifted ? modelData.n : modelData.s
                            readonly property var alts: kbWindow.altMap[modelData.n]
                            readonly property bool hasAlt: !!alts && alts.length > 0

                            Layout.fillWidth: true
                            Layout.preferredHeight: kbWindow.keyHeight
                            radius: down ? 15 : 11
                            scale: down ? 0.94 : 1.0
                            color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.14)

                            Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6.0; damping: 0.45 } }

                            Text {
                                visible: r2Key.subChar !== r2Key.mainChar.toLowerCase()
                                text: r2Key.subChar
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.topMargin: 3
                                anchors.leftMargin: 5
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            }

                            Text {
                                anchors.centerIn: parent
                                text: r2Key.mainChar
                                font.pixelSize: 19
                                font.weight: Font.Medium
                                color: Theme.m3_onSurface
                            }

                            Rectangle {
                                visible: r2Key.down && !kbWindow.altPopupOpen
                                z: 40
                                width: Math.max(52, r2Key.width + 10)
                                height: 58
                                radius: 15
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.top
                                anchors.bottomMargin: 6
                                color: Theme.m3_surfaceContainerHighest
                                border.width: 1.2
                                border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                Text {
                                    anchors.centerIn: parent
                                    text: r2Key.mainChar
                                    font.pixelSize: 26
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }
                            }

                            Timer {
                                interval: 360
                                running: r2Key.hasAlt && r2Key.down
                                onTriggered: kbWindow.openAltPopup(r2Key.modelData.n, r2Key)
                            }

                            TapHandler {
                                id: r2Tap
                                onTapped: { if (!kbWindow.altPopupOpen) kbWindow.sendKeyObj(r2Key.modelData) }
                            }
                        }
                    }

                    Rectangle {
                        id: enterKey
                        readonly property bool down: enterTap.pressed
                        Layout.preferredWidth: 112
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: height / 2
                        scale: down ? 0.94 : 1.0
                        color: Theme.m3_primary
                        Behavior on scale { SpringAnimation { spring: 6.0; damping: 0.45 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: "Enter"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onPrimary
                            }
                            MaterialSymbol {
                                icon: "keyboard_return"
                                size: 20
                                filled: true
                                color: Theme.m3_onPrimary
                            }
                        }
                        TapHandler { id: enterTap; onTapped: kbWindow.sendSpecial("Return") }
                    }

                    Rectangle {
                        id: pgUpKey
                        readonly property bool down: pgUpTap.pressed
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "PgUp"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.m3_onSecondaryContainer
                        }
                        TapHandler { id: pgUpTap; onTapped: kbWindow.sendSpecial("Prior") }
                    }
                }

                // ── الصف الرابع: L-Shift | Z..M , . / | R-Shift | ↑ | PgDn ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Rectangle {
                        id: lShiftKey
                        readonly property bool down: lShiftTap.pressed
                        Layout.preferredWidth: 110
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 15 : 12
                        scale: down ? 0.94 : 1.0
                        color: kbWindow.shiftActive
                               ? Theme.m3_primaryContainer
                               : (down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer)

                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            MaterialSymbol {
                                icon: "shift"
                                size: 20
                                filled: kbWindow.shiftActive
                                color: kbWindow.shiftActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer
                            }
                            Text {
                                text: "Shift"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: kbWindow.shiftActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer
                            }
                        }
                        TapHandler {
                            id: lShiftTap
                            onTapped: {
                                if (kbWindow.capsLock) kbWindow.capsLock = false
                                kbWindow.shiftActive = !kbWindow.shiftActive
                            }
                        }
                    }

                    Repeater {
                        model: kbWindow.row3Keys
                        delegate: Rectangle {
                            id: r3Key
                            required property var modelData
                            readonly property bool down: r3Tap.pressed
                            readonly property bool shifted: kbWindow.shiftActive || kbWindow.capsLock
                            readonly property string mainChar: shifted ? modelData.s : modelData.n
                            readonly property string subChar:  shifted ? modelData.n : modelData.s
                            readonly property var alts: kbWindow.altMap[modelData.n]
                            readonly property bool hasAlt: !!alts && alts.length > 0

                            Layout.fillWidth: true
                            Layout.preferredHeight: kbWindow.keyHeight
                            radius: down ? 15 : 11
                            scale: down ? 0.94 : 1.0
                            color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.14)

                            Behavior on radius { SpringAnimation { spring: 6.0; damping: 0.45 } }
                            Behavior on scale  { SpringAnimation { spring: 6.0; damping: 0.45 } }

                            Text {
                                visible: r3Key.subChar !== r3Key.mainChar.toLowerCase()
                                text: r3Key.subChar
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.topMargin: 3
                                anchors.leftMargin: 5
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            }

                            Text {
                                anchors.centerIn: parent
                                text: r3Key.mainChar
                                font.pixelSize: 19
                                font.weight: Font.Medium
                                color: Theme.m3_onSurface
                            }

                            Rectangle {
                                visible: r3Key.down && !kbWindow.altPopupOpen
                                z: 40
                                width: Math.max(52, r3Key.width + 10)
                                height: 58
                                radius: 15
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.top
                                anchors.bottomMargin: 6
                                color: Theme.m3_surfaceContainerHighest
                                border.width: 1.2
                                border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                Text {
                                    anchors.centerIn: parent
                                    text: r3Key.mainChar
                                    font.pixelSize: 26
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }
                            }

                            Timer {
                                interval: 360
                                running: r3Key.hasAlt && r3Key.down
                                onTriggered: kbWindow.openAltPopup(r3Key.modelData.n, r3Key)
                            }

                            TapHandler {
                                id: r3Tap
                                onTapped: { if (!kbWindow.altPopupOpen) kbWindow.sendKeyObj(r3Key.modelData) }
                            }
                        }
                    }

                    Rectangle {
                        id: rShiftKey
                        readonly property bool down: rShiftTap.pressed
                        Layout.preferredWidth: 86
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 15 : 12
                        scale: down ? 0.94 : 1.0
                        color: kbWindow.shiftActive
                               ? Theme.m3_primaryContainer
                               : (down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "shift"
                            size: 20
                            filled: kbWindow.shiftActive
                            color: kbWindow.shiftActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer
                        }
                        TapHandler {
                            id: rShiftTap
                            onTapped: {
                                if (kbWindow.capsLock) kbWindow.capsLock = false
                                kbWindow.shiftActive = !kbWindow.shiftActive
                            }
                        }
                    }

                    Rectangle {
                        id: upKey
                        readonly property bool down: upTap.pressed
                        Layout.preferredWidth: 50
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "keyboard_arrow_up"
                            size: 22
                            color: Theme.m3_onSecondaryContainer
                        }
                        Timer { interval: 400; running: upKey.down; onTriggered: upRep.start() }
                        Timer { id: upRep; interval: 55; repeat: true; onTriggered: { if (upKey.down) kbWindow.sendSpecial("Up"); else stop() } }
                        TapHandler { id: upTap; onTapped: kbWindow.sendSpecial("Up") }
                    }

                    Rectangle {
                        id: pgDnKey
                        readonly property bool down: pgDnTap.pressed
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "PgDn"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.m3_onSecondaryContainer
                        }
                        TapHandler { id: pgDnTap; onTapped: kbWindow.sendSpecial("Next") }
                    }
                }

                // ── الصف الخامس السفلي: Ctrl | Super | Alt | اللغة | Spacebar | Alt | Ctrl | ← ↓ → ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Rectangle {
                        Layout.preferredWidth: 66
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: 13
                        color: kbWindow.ctrlActive ? Theme.m3_primary : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "Ctrl"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: kbWindow.ctrlActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                        }
                        TapHandler { onTapped: kbWindow.ctrlActive = !kbWindow.ctrlActive }
                    }

                    Rectangle {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: 13
                        color: kbWindow.superActive ? Theme.m3_primary : Theme.m3_secondaryContainer
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "grid_view"
                            size: 19
                            filled: kbWindow.superActive
                            color: kbWindow.superActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                        }
                        TapHandler { onTapped: kbWindow.superActive = !kbWindow.superActive }
                    }

                    Rectangle {
                        Layout.preferredWidth: 58
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: 13
                        color: kbWindow.altActive ? Theme.m3_primary : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "Alt"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: kbWindow.altActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                        }
                        TapHandler { onTapped: kbWindow.altActive = !kbWindow.altActive }
                    }

                    Rectangle {
                        Layout.preferredWidth: 50
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: height / 2
                        color: Theme.m3_secondaryContainer
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "language"
                            size: 21
                            color: Theme.m3_onSecondaryContainer
                        }
                        TapHandler {
                            onTapped: kbWindow.lang = (kbWindow.lang === "ar" ? "en" : "ar")
                        }
                    }

                    // مسطرة المسافة العريضة
                    Rectangle {
                        id: spaceBar
                        Layout.fillWidth: true
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: spaceTap.pressed ? 16 : 25
                        color: spaceTap.pressed ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.22)
                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                        Behavior on color  { ColorAnimation  { duration: 90 } }

                        Text {
                            anchors.centerIn: parent
                            text: spaceDrag.active
                                  ? "◀   تحريك المؤشر   ▶"
                                  : (kbWindow.lang === "ar" ? "العربية" : "English")
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: spaceDrag.active ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.65)
                        }

                        Timer {
                            interval: 420
                            running: spaceTap.pressed && !spaceDrag.active
                            onTriggered: spaceRepeat.start()
                        }
                        Timer {
                            id: spaceRepeat
                            interval: 55
                            repeat: true
                            onTriggered: {
                                if (spaceTap.pressed && !spaceDrag.active) kbWindow.sendChar(" ")
                                else stop()
                            }
                        }

                        TapHandler {
                            id: spaceTap
                            onTapped: kbWindow.sendChar(" ")
                        }

                        DragHandler {
                            id: spaceDrag
                            target: null
                            yAxis.enabled: false
                            property real lastStepX: 0
                            onActiveChanged: if (active) lastStepX = 0
                            onTranslationChanged: {
                                if (!active) return
                                const dx = translation.x - lastStepX
                                if (dx >= 24) {
                                    kbWindow.sendSpecial("Right")
                                    lastStepX = translation.x
                                } else if (dx <= -24) {
                                    kbWindow.sendSpecial("Left")
                                    lastStepX = translation.x
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: 13
                        color: kbWindow.altActive ? Theme.m3_primary : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "Alt"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: kbWindow.altActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                        }
                        TapHandler { onTapped: kbWindow.altActive = !kbWindow.altActive }
                    }

                    Rectangle {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: 13
                        color: kbWindow.ctrlActive ? Theme.m3_primary : Theme.m3_secondaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "Ctrl"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: kbWindow.ctrlActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                        }
                        TapHandler { onTapped: kbWindow.ctrlActive = !kbWindow.ctrlActive }
                    }

                    Rectangle {
                        id: leftArrowKey
                        readonly property bool down: leftArrowTap.pressed
                        Layout.preferredWidth: 50
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        MaterialSymbol { anchors.centerIn: parent; icon: "keyboard_arrow_left"; size: 22; color: Theme.m3_onSecondaryContainer }
                        Timer { interval: 400; running: leftArrowKey.down; onTriggered: leftRep.start() }
                        Timer { id: leftRep; interval: 55; repeat: true; onTriggered: { if (leftArrowKey.down) kbWindow.sendSpecial("Left"); else stop() } }
                        TapHandler { id: leftArrowTap; onTapped: kbWindow.sendSpecial("Left") }
                    }

                    Rectangle {
                        id: downArrowKey
                        readonly property bool down: downArrowTap.pressed
                        Layout.preferredWidth: 50
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        MaterialSymbol { anchors.centerIn: parent; icon: "keyboard_arrow_down"; size: 22; color: Theme.m3_onSecondaryContainer }
                        Timer { interval: 400; running: downArrowKey.down; onTriggered: downRep.start() }
                        Timer { id: downRep; interval: 55; repeat: true; onTriggered: { if (downArrowKey.down) kbWindow.sendSpecial("Down"); else stop() } }
                        TapHandler { id: downArrowTap; onTapped: kbWindow.sendSpecial("Down") }
                    }

                    Rectangle {
                        id: rightArrowKey
                        readonly property bool down: rightArrowTap.pressed
                        Layout.preferredWidth: 54
                        Layout.preferredHeight: kbWindow.keyHeight
                        radius: down ? 14 : 11
                        scale: down ? 0.94 : 1.0
                        color: down ? Theme.m3_surfaceContainerHighest : Theme.m3_secondaryContainer
                        MaterialSymbol { anchors.centerIn: parent; icon: "keyboard_arrow_right"; size: 22; color: Theme.m3_onSecondaryContainer }
                        Timer { interval: 400; running: rightArrowKey.down; onTriggered: rightRep.start() }
                        Timer { id: rightRep; interval: 55; repeat: true; onTriggered: { if (rightArrowKey.down) kbWindow.sendSpecial("Right"); else stop() } }
                        TapHandler { id: rightArrowTap; onTapped: kbWindow.sendSpecial("Right") }
                    }
                }
            }
        }

        // ══════ طبقة حماية لمنع وصول اللمس للمفاتيح الخلفية أثناء فتح البدائل ══════
        MouseArea {
            anchors.fill: parent
            z: 45
            visible: kbWindow.altPopupOpen
            preventStealing: true
            onClicked: kbWindow.altPopupOpen = false
        }

        // ══════ فقاعة الأحرف البديلة (Long-Press Popup) ══════
        Rectangle {
            id: altPopup
            visible: kbWindow.altPopupOpen
            z: 50
            x: kbWindow.altPopupX
            y: kbWindow.altPopupY
            height: 54
            width: altRow.implicitWidth + 18
            radius: 27
            color: Theme.m3_surfaceContainerHighest
            border.width: 1.2
            border.color: Qt.alpha(Theme.m3_primary, 0.45)

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.8
                shadowVerticalOffset: 5
                shadowColor: Qt.rgba(0, 0, 0, 0.36)
            }

            Row {
                id: altRow
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    model: kbWindow.altPopupChars
                    delegate: Rectangle {
                        required property string modelData
                        width: 44; height: 44; radius: 22
                        color: altMouse.pressed ? Theme.m3_primary : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 20
                            font.weight: Font.Bold
                            color: altMouse.pressed ? Theme.m3_onPrimary : Theme.m3_onSurface
                        }
                        MouseArea {
                            id: altMouse
                            anchors.fill: parent
                            preventStealing: true
                            onClicked: kbWindow.sendChar(modelData)
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "virtualKeyboard"
        function toggle(): void     { kbWindow.open = !kbWindow.open }
        function show(): void       { kbWindow.open = true }
        function hide(): void       { kbWindow.open = false }
        function toggleLang(): void { kbWindow.lang = (kbWindow.lang === "ar" ? "en" : "ar") }
        function toggleDock(): void { kbWindow.dockedBottom = !kbWindow.dockedBottom }
        function setMode(m: string): void {
            if (m === "alpha" || m === "emoji" || m === "numpad" || m === "clipboard")
                kbWindow.viewMode = m
        }
    }
}