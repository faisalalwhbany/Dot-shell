// PowerMenuWindow.qml
// قائمة طاقة نظيفة (Clean Design) بأسلوب Material 3 Expressive + معالج زر الطاقة الفيزيائي + مبدّل GRUB
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.lockscreen
import qs.themes
import qs.modules
import qs.services

PanelWindow {
    id: powerWindow

    visible: PowerMenuController.visible
    color: "transparent"

    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.keyboardFocus: powerWindow.visible ? WlrLayershell.Exclusive : WlrLayershell.None
    WlrLayershell.exclusiveZone: 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // ── خصائص الحالة ومعلومات النظام ──
    property string uptimeText: "..."
    property string userHostText: ""
    property int    batteryPercent: -1
    property bool   batteryCharging: false
    property string currentProfile: "balanced" // power-saver | balanced | performance

    // قائمة أنظمة الإقلاع المستخرجة من GRUB
    property var    grubEntries: []
    property string pendingBootTarget: ""

    // مجدول الطاقة الذكي
    property int    scheduledSeconds: 0
    property string scheduledAction: "shutdown" // shutdown | suspend | hibernate

    property int selectedIndex: 0
    readonly property var currentActionObj: powerActions[selectedIndex] || powerActions[0]

    readonly property var powerActions: [
        {
            icon: "power_settings_new", label: "إيقاف التشغيل", shortcut: "S", action: "shutdown",
            desc: "إغلاق جميع التطبيقات وإيقاف تشغيل الجهاز بالكامل",
            color: Theme.m3_error, container: Theme.m3_errorContainer, onContainer: Theme.m3_onErrorContainer
        },
        {
            icon: "restart_alt", label: "إعادة تشغيل", shortcut: "R", action: "reboot",
            desc: "إعادة إقلاع النظام من جديد وتحديث الجلسة",
            color: Theme.m3_primary, container: Theme.m3_primaryContainer, onContainer: Theme.m3_onPrimaryContainer
        },
        {
            icon: "bedtime", label: "سكون", shortcut: "U", action: "suspend",
            desc: "وضع الجهاز في حالة توفير طاقة فورية مع إبقاء الجلسة بالذاكرة",
            color: Theme.m3_secondary, container: Theme.m3_secondaryContainer, onContainer: Theme.m3_onSecondaryContainer
        },
        {
            icon: "ac_unit", label: "إسبات", shortcut: "H", action: "hibernate",
            desc: "حفظ الجلسة الحالية على القرص وإيقاف الطاقة تماماً",
            color: Theme.m3_tertiary, container: Theme.m3_tertiaryContainer, onContainer: Theme.m3_onTertiaryContainer
        },
        {
            icon: "lock", label: "قفل الشاشة", shortcut: "L", action: "lock",
            desc: "قفل الجلسة الحالية فوراً وحماية سطح المكتب",
            color: Theme.m3_primary, container: Theme.m3_surfaceContainerHighest, onContainer: Theme.m3_primary
        },
        {
            icon: "logout", label: "تسجيل خروج", shortcut: "E", action: "logout",
            desc: "إنهاء جلسة Hyprland والعودة إلى شاشة الدخول",
            color: Theme.m3_error, container: Theme.m3_surfaceContainerHighest, onContainer: Theme.m3_error
        }
    ]

    onVisibleChanged: {
        if (visible) {
            selectedIndex = 0
            pendingBootTarget = ""
            sysInfoProc.running = false
            sysInfoProc.running = true
            profileReadProc.running = false
            profileReadProc.running = true
            grubEntriesProc.running = false
            grubEntriesProc.running = true
            keyHandler.forceActiveFocus()
        }
    }

    // ── الأوامر والعمليات (Processes) ──
    Process { id: shutdownCmd;   command: ["systemctl", "poweroff"]; running: false }
    Process { id: rebootCmd;     command: ["systemctl", "reboot"]; running: false }
    Process { id: softRebootCmd; command: ["systemctl", "soft-reboot"]; running: false }
    Process { id: biosCmd;       command: ["systemctl", "reboot", "--firmware-setup"]; running: false }
    Process { id: suspendCmd;    command: ["systemctl", "suspend"]; running: false }
    Process { id: hibernateCmd;  command: ["systemctl", "hibernate"]; running: false }
    Process { id: logoutCmd;     command: ["hyprctl", "dispatch", "hl.dsp.exit()"]; running: false }
    Process { id: profileSetCmd; running: false }
    Process { id: grubBootCmd;   running: false }

    // جلب معلومات النظام (Uptime + User@Host + Battery)
    Process {
        id: sysInfoProc
        command: [
            "bash", "-c",
            "UP=$(uptime -p 2>/dev/null | sed 's/^up //'); " +
            "UH=\"$USER@$(hostname)\"; " +
            "BC=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); " +
            "BS=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1); " +
            "printf '%s\\n%s\\n%s\\n%s\\n' \"$UP\" \"$UH\" \"$BC\" \"$BS\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").split("\n")
                if (lines.length >= 2) {
                    powerWindow.uptimeText = (lines[0] || "...").trim()
                    powerWindow.userHostText = (lines[1] || "").trim()
                }
                const cap = parseInt((lines[2] || "").trim())
                powerWindow.batteryPercent = isNaN(cap) ? -1 : cap
                const st = (lines[3] || "").trim()
                powerWindow.batteryCharging = (st === "Charging" || st === "Full")
            }
        }
    }

    // قراءة وضع الطاقة الحالي (powerprofilesctl)
    Process {
        id: profileReadProc
        command: ["sh", "-c", "command -v powerprofilesctl >/dev/null && powerprofilesctl get || echo balanced"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = String(text || "").trim()
                if (p === "power-saver" || p === "balanced" || p === "performance")
                    powerWindow.currentProfile = p
            }
        }
    }

    // استخراج جميع أنظمة التشغيل المثبتة من /boot/grub/grub.cfg
    Process {
        id: grubEntriesProc
        command: [
            "awk",
            "-F", "['\"]",
            "/^[ \t]*submenu[ \t]+['\"]/ { grp=$2; next } " +
            "/^}/ { grp=\"\"; next } " +
            "/^[ \t]*menuentry[ \t]+['\"]/ { " +
            "  t=$2; " +
            "  low=tolower(t); " +
            "  if (low ~ /recovery|fallback|uefi|firmware|memtest|single-user|usb|dvd|cdrom|network|non-nx|^grub/) next; " +
            "  target = (grp != \"\" ? grp \">\" t : t); " +
            "  print t \"\\t\" target " +
            "}",
            "/boot/grub/grub.cfg"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").split("\n").map(s => s.trim()).filter(s => s.length > 0)
                const parsed = []
                const seen = {}
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].split("\t")
                    const title = parts[0] || ""
                    const target = parts[1] || title
                    const low = title.toLowerCase()

                    let shortName = title.split("(")[0].trim()
                    let icon = "󰌽"
                    if (low.indexOf("arch") !== -1) {
                        shortName = "Arch Linux"
                        icon = "󰣇"
                    } else if (low.indexOf("fedora") !== -1) {
                        shortName = "Fedora 44"
                        icon = "󰣛"
                    } else if (low.indexOf("ubuntu") !== -1) {
                        shortName = "Ubuntu"
                        icon = "󰕈"
                    } else if (low.indexOf("opensuse") !== -1) {
                        shortName = "openSUSE"
                        icon = "󱄚"
                    } else if (low.indexOf("windows") !== -1) {
                        shortName = "Windows"
                        icon = "󰍲"
                    } else if (shortName.length > 20) {
                        shortName = shortName.slice(0, 20) + "…"
                    }

                    if (!seen[shortName]) {
                        seen[shortName] = true
                        parsed.push({ raw: target, label: shortName, icon: icon })
                    }
                }
                powerWindow.grubEntries = parsed
            }
        }
    }

    function _escapeSh(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function rebootIntoOs(rawEntry) {
        const cmd = "sudo -n grub-reboot " + _escapeSh(rawEntry) + " && systemctl reboot"
        PowerMenuController.close()
        Quickshell.execDetached(["sh", "-c", cmd])
    }

    function setPowerProfile(prof) {
        currentProfile = prof
        profileSetCmd.running = false
        profileSetCmd.command = ["powerprofilesctl", "set", prof]
        profileSetCmd.running = true
    }

    function executeAction(actionName) {
        PowerMenuController.close()
        switch (actionName) {
            case "shutdown":  shutdownCmd.running = true; break
            case "reboot":    rebootCmd.running = true; break
            case "suspend":
                Quickshell.execDetached(["qs", "ipc", "call", "lockscreen", "lock"])
                suspendCmd.running = true
                break
            case "hibernate":
                Quickshell.execDetached(["qs", "ipc", "call", "lockscreen", "lock"])
                hibernateCmd.running = true
                break
            case "logout":    logoutCmd.running = true; break
            case "lock":
                Quickshell.execDetached(["qs", "ipc", "call", "lockscreen", "lock"])
                break
        }
    }

    // ── مؤقت الإيقاف/السكون المجدول ──
    Timer {
        id: autoShutdownTimer
        interval: 1000
        repeat: true
        running: powerWindow.scheduledSeconds > 0
        onTriggered: {
            if (powerWindow.scheduledSeconds > 0) {
                powerWindow.scheduledSeconds--
                if (powerWindow.scheduledSeconds === 0) {
                    powerWindow.executeAction(powerWindow.scheduledAction)
                }
            }
        }
    }

    function formatTimer(secs) {
        const h = Math.floor(secs / 3600)
        const m = Math.floor((secs % 3600) / 60)
        const s = secs % 60
        const pad = n => (n < 10 ? "0" + n : "" + n)
        return h > 0 ? (pad(h) + ":" + pad(m) + ":" + pad(s)) : (pad(m) + ":" + pad(s))
    }

    function scheduledActionLabel() {
        if (scheduledAction === "suspend") return "سكون"
        if (scheduledAction === "hibernate") return "إسبات"
        return "إيقاف"
    }

    // ═════════════════════════════════════════════════════════════════════════
    // زر الطاقة الفيزيائي (Hardware Power Key Inhibitor)
    // ═════════════════════════════════════════════════════════════════════════
    Process {
        id: powerKeyInhibitor
        running: true
        command: ["systemd-inhibit",
                  "--what=handle-power-key",
                  "--who=Quickshell",
                  "--why=Power button is handled by the shell",
                  "--mode=block",
                  "sleep", "infinity"]
    }

    function showMenu() {
        PowerMenuController.toggle()
    }

    function handlePowerButton() {
        switch (SettingsManager.powerBtnAction) {
            case "shutdown": shutdownCmd.running = true; break
            case "suspend":  suspendCmd.running = true;  break
            case "menu":     powerWindow.showMenu();     break
            default: break
        }
    }

    IpcHandler {
        target: "powerbutton"
        function press(): void { powerWindow.handlePowerButton() }
    }

    // ── خلفية التعتيم النظيفة ──
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.m3_scrim, 0.86)
        opacity: powerWindow.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: PowerMenuController.close()
        }
    }

    // ── معالج لوحة المفاتيح للتنقل السريع ──
    Item {
        id: keyHandler
        anchors.fill: parent
        focus: powerWindow.visible

        Keys.onEscapePressed: PowerMenuController.close()
        Keys.onLeftPressed:   powerWindow.selectedIndex = (powerWindow.selectedIndex - 1 + 6) % 6
        Keys.onRightPressed:  powerWindow.selectedIndex = (powerWindow.selectedIndex + 1) % 6
        Keys.onTabPressed:    powerWindow.selectedIndex = (powerWindow.selectedIndex + 1) % 6
        Keys.onReturnPressed: powerWindow.executeAction(powerWindow.currentActionObj.action)
        Keys.onSpacePressed:  powerWindow.executeAction(powerWindow.currentActionObj.action)

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_S)      powerWindow.executeAction("shutdown")
            else if (event.key === Qt.Key_R) powerWindow.executeAction("reboot")
            else if (event.key === Qt.Key_U) powerWindow.executeAction("suspend")
            else if (event.key === Qt.Key_H) powerWindow.executeAction("hibernate")
            else if (event.key === Qt.Key_L) powerWindow.executeAction("lock")
            else if (event.key === Qt.Key_E) powerWindow.executeAction("logout")
            else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
                powerWindow.selectedIndex = event.key - Qt.Key_1
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // الحاوية الرئيسية النظيفة (Clean Expressive Floating Layout)
    // ═════════════════════════════════════════════════════════════════════════
    ColumnLayout {
        id: contentCol
        anchors.centerIn: parent
        spacing: 28

        scale: powerWindow.visible ? 1.0 : 0.90
        opacity: powerWindow.visible ? 1.0 : 0.0

        Behavior on scale {
            SpringAnimation { spring: 3.8; damping: 0.38; mass: 0.75 }
        }
        Behavior on opacity {
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }

        // ─────────────────────────────────────────────────────────────────────
        // 1) شريط الحالة العلوي النظيف (Session & Battery Status Pills)
        // ─────────────────────────────────────────────────────────────────────
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            // كبسولة الجلسة ووقت التشغيل
            Rectangle {
                implicitWidth: sessionRow.implicitWidth + 28
                implicitHeight: 38
                radius: 19
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.34)

                RowLayout {
                    id: sessionRow
                    anchors.centerIn: parent
                    spacing: 10

                    MaterialSymbol {
                        icon: "terminal"
                        size: 16
                        filled: true
                        color: Theme.m3_primary
                    }
                    Text {
                        text: powerWindow.userHostText
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    Rectangle {
                        width: 4; height: 4; radius: 2
                        color: Qt.alpha(Theme.m3_outline, 0.7)
                    }
                    MaterialSymbol {
                        icon: "schedule"
                        size: 15
                        color: Theme.m3_onSurfaceVariant
                    }
                    Text {
                        text: powerWindow.uptimeText
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.m3_onSurfaceVariant
                    }
                }
            }

            // كبسولة البطارية
            Rectangle {
                visible: powerWindow.batteryPercent >= 0
                implicitWidth: batRow.implicitWidth + 24
                implicitHeight: 38
                radius: 19
                color: powerWindow.batteryCharging
                       ? Theme.m3_primaryContainer
                       : (powerWindow.batteryPercent <= 20 ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88))
                border.width: 1
                border.color: powerWindow.batteryCharging
                              ? Qt.alpha(Theme.m3_primary, 0.4)
                              : (powerWindow.batteryPercent <= 20 ? Qt.alpha(Theme.m3_error, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.34))

                RowLayout {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialSymbol {
                        icon: powerWindow.batteryCharging ? "battery_charging_full" : (powerWindow.batteryPercent <= 20 ? "battery_alert" : "battery_full")
                        size: 16
                        filled: true
                        color: powerWindow.batteryCharging
                               ? Theme.m3_onPrimaryContainer
                               : (powerWindow.batteryPercent <= 20 ? Theme.m3_onErrorContainer : Theme.m3_primary)
                    }
                    Text {
                        text: powerWindow.batteryPercent + "%"
                        font.pixelSize: 12
                        font.weight: Font.Black
                        color: powerWindow.batteryCharging
                               ? Theme.m3_onPrimaryContainer
                               : (powerWindow.batteryPercent <= 20 ? Theme.m3_onErrorContainer : Theme.m3_onSurface)
                    }
                }
            }

            // زر إغلاق سريع نظيف
            Rectangle {
                width: 38; height: 38
                radius: closePillM.pressed ? 11 : 19
                scale: closePillM.pressed ? 0.90 : 1.0
                color: closePillM.containsMouse ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: closePillM.containsMouse ? Qt.alpha(Theme.m3_error, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.34)

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "close"
                    size: 17
                    color: closePillM.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: closePillM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PowerMenuController.close()
                }
            }
        }

        // ─────────────────────────────────────────────────────────────────────
        // 2) العنوان الرئيسي النظيف + الوصف التفاعلي للإجراء المحدد
        // ─────────────────────────────────────────────────────────────────────
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "إدارة الطاقة والنظام"
                font.pixelSize: 32
                font.weight: Font.Black
                color: Theme.m3_onSurface
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8

                Text {
                    text: powerWindow.currentActionObj.desc
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }

                Rectangle {
                    height: 20
                    implicitWidth: holdHintTxt.implicitWidth + 12
                    radius: 10
                    color: Qt.alpha(Theme.m3_primary, 0.14)
                    Text {
                        id: holdHintTxt
                        anchors.centerIn: parent
                        text: "اضغط مطوّلاً للتنفيذ"
                        font.pixelSize: 10
                        font.weight: Font.Black
                        color: Theme.m3_primary
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────────────
        // 3) شبكة أزرار الطاقة الأساسية (6 أزرار نظيفة بتحول هندسي Squircle→Circle)
        // ─────────────────────────────────────────────────────────────────────
        RowLayout {
            id: buttonsRow
            spacing: 22
            Layout.alignment: Qt.AlignHCenter

            Repeater {
                id: powerButtonsRepeater
                model: powerWindow.powerActions

                delegate: ColumnLayout {
                    id: powerBtnItem
                    required property var modelData
                    required property int index

                    readonly property bool isFocused: powerWindow.selectedIndex === index
                    readonly property bool isActive: btnCircleMouse.containsMouse || isFocused
                    readonly property int holdTime: 850

                    spacing: 12

                   Rectangle {
                        id: btnCircle
                        Layout.alignment: Qt.AlignHCenter
                        width: 108
                        height: 108
                        radius: 54

                        color: btnCircleMouse.pressed
                               ? Qt.darker(powerBtnItem.modelData.container, 1.18)
                               : (powerBtnItem.isActive
                                  ? powerBtnItem.modelData.container
                                  : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.92))
                        Behavior on color { ColorAnimation { duration: 200 } }

                        border.color: powerBtnItem.isActive
                                      ? powerBtnItem.modelData.color
                                      : Qt.alpha(Theme.m3_outlineVariant, 0.34)
                        border.width: powerBtnItem.isActive ? 2 : 1
                        Behavior on border.width { NumberAnimation { duration: 150 } }
                        Behavior on border.color { ColorAnimation  { duration: 180 } }

                        scale: btnCircleMouse.pressed ? 0.93 : (powerBtnItem.isActive ? 1.06 : 1.0)
                        Behavior on scale {
                            SpringAnimation { spring: 4.5; damping: 0.42 }
                        }

                        // لمعة زجاجية داخلية رفيعة (Glass Rim Highlight)
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: 53
                            color: "transparent"
                            border.color: Qt.alpha(Theme.m3_onSurface, powerBtnItem.isActive ? 0.10 : 0.05)
                            border.width: 1
                        }

                        // حلقة التقدم الدائرية عند الضغط المطول
                        Canvas {
                            id: progressCanvas
                            anchors.fill: parent
                            anchors.margins: -7
                            antialiasing: true
                            property real progress: 0.0

                            Behavior on progress {
                                enabled: !btnCircleMouse.pressed
                                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                            }

                            onProgressChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                if (progress > 0.005) {
                                    var cx = width / 2
                                    var cy = height / 2
                                    var r  = (width / 2) - 4

                                    ctx.beginPath()
                                    ctx.arc(cx, cy, r, 0, Math.PI * 2)
                                    ctx.strokeStyle = Qt.alpha(powerBtnItem.modelData.color, 0.22)
                                    ctx.lineWidth = 4.5
                                    ctx.stroke()

                                    ctx.beginPath()
                                    ctx.arc(cx, cy, r,
                                            -Math.PI / 2,
                                            (-Math.PI / 2) + (Math.PI * 2 * progress))
                                    ctx.strokeStyle = powerBtnItem.modelData.color
                                    ctx.lineWidth = 4.5
                                    ctx.lineCap = "round"
                                    ctx.stroke()
                                }
                            }
                        }

                        // نبضة الأيقونة عند الاكتمال
                        SequentialAnimation {
                            id: pulseAnim
                            loops: Animation.Infinite
                            running: progressCanvas.progress > 0.45 && btnCircleMouse.pressed
                            onRunningChanged: if (!running) iconSymbol.scale = 1.0

                            NumberAnimation { target: iconSymbol; property: "scale"; to: 1.20; duration: 130; easing.type: Easing.OutQuad }
                            NumberAnimation { target: iconSymbol; property: "scale"; to: 1.0;  duration: 130; easing.type: Easing.InQuad }
                        }

                        // الأيقونة المركزية النظيفة
                        MaterialSymbol {
                            id: iconSymbol
                            anchors.centerIn: parent
                            icon: powerBtnItem.modelData.icon
                            size: 38
                            filled: powerBtnItem.isActive
                            iconWeight: powerBtnItem.isActive ? 600 : 400
                            color: powerBtnItem.isActive
                                   ? powerBtnItem.modelData.onContainer
                                   : Theme.m3_onSurface
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }

                        // شارة اختصار لوحة المفاتيح
                        Rectangle {
                            visible: powerBtnItem.modelData.shortcut !== ""
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 8
                            width: 22; height: 22; radius: 11
                            color: powerBtnItem.isActive
                                   ? Qt.alpha(powerBtnItem.modelData.onContainer, 0.16)
                                   : Qt.alpha(Theme.m3_onSurface, 0.08)

                            Text {
                                anchors.centerIn: parent
                                text: powerBtnItem.modelData.shortcut
                                font.pixelSize: 10
                                font.family: "monospace"
                                font.weight: Font.Black
                                color: powerBtnItem.isActive
                                       ? powerBtnItem.modelData.onContainer
                                       : Theme.m3_onSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: btnCircleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onEntered: powerWindow.selectedIndex = powerBtnItem.index
                            onPressed: holdTimer.start()
                            onReleased: {
                                holdTimer.stop()
                                holdTimer.elapsed = 0
                                progressCanvas.progress = 0
                            }
                            onExited: {
                                holdTimer.stop()
                                holdTimer.elapsed = 0
                                progressCanvas.progress = 0
                            }
                        }

                        Timer {
                            id: holdTimer
                            interval: 16
                            repeat: true
                            property real elapsed: 0

                            onTriggered: {
                                elapsed += interval
                                progressCanvas.progress = Math.min(elapsed / powerBtnItem.holdTime, 1.0)

                                if (elapsed >= powerBtnItem.holdTime) {
                                    holdTimer.stop()
                                    elapsed = 0
                                    progressCanvas.progress = 0
                                    powerWindow.executeAction(powerBtnItem.modelData.action)
                                }
                            }
                        }
                    }

                    // تسمية الزر
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: powerBtnItem.modelData.label
                        font.pixelSize: 14
                        font.weight: powerBtnItem.isActive ? Font.Black : Font.DemiBold
                        color: powerBtnItem.isActive ? powerBtnItem.modelData.color : Theme.m3_onSurface
                        opacity: powerBtnItem.isActive ? 1.0 : 0.82
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────────────
        // 4) شريط اختيار نظام الإقلاع التالي (GRUB Next-Boot Selector)
        // ─────────────────────────────────────────────────────────────────────
        Rectangle {
            visible: powerWindow.grubEntries.length > 0
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: grubRow.implicitWidth + 24
            implicitHeight: 44
            radius: 22
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.34)

            RowLayout {
                id: grubRow
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    icon: "dns"
                    size: 17
                    color: Theme.m3_primary
                }

                Text {
                    text: "الإقلاع إلى:"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.m3_onSurfaceVariant
                }

                Repeater {
                    model: powerWindow.grubEntries
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isConfirming: powerWindow.pendingBootTarget === modelData.raw

                        implicitWidth: osChipRow.implicitWidth + 20
                        implicitHeight: 32
                        radius: osMouse.pressed ? 10 : 16
                        color: isConfirming
                               ? Theme.m3_primary
                               : (osMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_onSurface, 0.07))
                        border.color: isConfirming ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                        border.width: 1
                        scale: osMouse.pressed ? 0.94 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 160 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: osChipRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: isConfirming ? "󰑓" : modelData.icon
                                font.pixelSize: 14
                                color: isConfirming
                                       ? Theme.m3_onPrimary
                                       : (osMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_primary)
                            }
                            Text {
                                text: isConfirming ? ("تأكيد " + modelData.label + "؟") : modelData.label
                                font.pixelSize: 12
                                font.weight: Font.Black
                                color: isConfirming
                                       ? Theme.m3_onPrimary
                                       : (osMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface)
                            }
                        }

                        MouseArea {
                            id: osMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (isConfirming) {
                                    powerWindow.rebootIntoOs(modelData.raw)
                                } else {
                                    powerWindow.pendingBootTarget = modelData.raw
                                    confirmResetTimer.restart()
                                }
                            }
                        }
                    }
                }
            }
        }

        Timer {
            id: confirmResetTimer
            interval: 4000
            onTriggered: powerWindow.pendingBootTarget = ""
        }

        // ─────────────────────────────────────────────────────────────────────
        // 5) شريط أوضاع الطاقة والإجراءات السريعة (Clean Controls Row)
        // ─────────────────────────────────────────────────────────────────────
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            // كبسولة أوضاع الطاقة (Power Profiles)
            Rectangle {
                implicitWidth: profileRow.implicitWidth + 12
                implicitHeight: 44
                radius: 22
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.34)

                RowLayout {
                    id: profileRow
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: [
                            { id: "power-saver", icon: "eco",       label: "توفير"  },
                            { id: "balanced",    icon: "balance",   label: "متوازن" },
                            { id: "performance", icon: "bolt",      label: "أداء"   }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: powerWindow.currentProfile === modelData.id

                            implicitWidth: pChipRow.implicitWidth + 18
                            implicitHeight: 34
                            radius: pMouse.pressed ? 11 : 17
                            color: active
                                   ? Theme.m3_primaryContainer
                                   : (pMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
                            border.color: active ? Qt.alpha(Theme.m3_primary, 0.4) : "transparent"
                            border.width: active ? 1 : 0

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: pChipRow
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 16
                                    filled: active
                                    color: active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }
                                Text {
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.weight: active ? Font.Black : Font.DemiBold
                                    color: active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                                }
                            }
                            MouseArea {
                                id: pMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: powerWindow.setPowerProfile(modelData.id)
                            }
                        }
                    }
                }
            }

            // زر BIOS / UEFI
            Rectangle {
                implicitWidth: biosRow.implicitWidth + 24
                implicitHeight: 44
                radius: biosMouse.pressed ? 13 : 22
                color: biosMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: biosMouse.containsMouse ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.34)
                scale: biosMouse.pressed ? 0.95 : 1.0

                Behavior on color  { ColorAnimation  { duration: 160 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: biosRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        icon: "developer_board"
                        size: 17
                        color: biosMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_secondary
                    }
                    Text {
                        text: "BIOS"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: biosMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                    }
                }

                MouseArea {
                    id: biosMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        PowerMenuController.close()
                        biosCmd.running = true
                    }
                }
            }

            // زر Soft Reboot
            Rectangle {
                implicitWidth: softRow.implicitWidth + 24
                implicitHeight: 44
                radius: softMouse.pressed ? 13 : 22
                color: softMouse.containsMouse ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: softMouse.containsMouse ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.34)
                scale: softMouse.pressed ? 0.95 : 1.0

                Behavior on color  { ColorAnimation  { duration: 160 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: softRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        icon: "autorenew"
                        size: 17
                        color: softMouse.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_tertiary
                    }
                    Text {
                        text: "Soft Reboot"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: softMouse.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                    }
                }

                MouseArea {
                    id: softMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        PowerMenuController.close()
                        softRebootCmd.running = true
                    }
                }
            }

            // زر إطفاء الشاشة (DPMS Off)
            Rectangle {
                implicitWidth: dpmsRow.implicitWidth + 24
                implicitHeight: 44
                radius: dpmsMouse.pressed ? 13 : 22
                color: dpmsMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: dpmsMouse.containsMouse ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.34)
                scale: dpmsMouse.pressed ? 0.95 : 1.0

                Behavior on color  { ColorAnimation  { duration: 160 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: dpmsRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        icon: "monitor"
                        size: 17
                        color: dpmsMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                    }
                    Text {
                        text: "إطفاء الشاشة"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: dpmsMouse.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                    }
                }

                MouseArea {
                    id: dpmsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        PowerMenuController.close()
                        Quickshell.execDetached([
                            "bash", "-c",
                            "sleep 0.8 && hyprctl dispatch 'hl.dsp.dpms(\"off\")'"
                        ])
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────────────
        // 6) كبسولة جدولة الطاقة التلقائية (Clean Auto-Power Scheduler)
        // ─────────────────────────────────────────────────────────────────────
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: timerRow.implicitWidth + 24
            implicitHeight: 44
            radius: 22
            color: powerWindow.scheduledSeconds > 0
                   ? Theme.m3_tertiaryContainer
                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
            border.width: 1
            border.color: powerWindow.scheduledSeconds > 0
                          ? Theme.m3_tertiary
                          : Qt.alpha(Theme.m3_outlineVariant, 0.34)

            Behavior on color { ColorAnimation { duration: 220 } }

            RowLayout {
                id: timerRow
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    icon: powerWindow.scheduledSeconds > 0 ? "timer" : "schedule_send"
                    size: 17
                    filled: powerWindow.scheduledSeconds > 0
                    color: powerWindow.scheduledSeconds > 0 ? Theme.m3_onTertiaryContainer : Theme.m3_tertiary
                }

                Rectangle {
                    visible: powerWindow.scheduledSeconds === 0
                    implicitWidth: actBtnRow.implicitWidth + 16
                    implicitHeight: 30
                    radius: 15
                    color: actMouse.containsMouse ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_onSurface, 0.07)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                    border.width: 1

                    RowLayout {
                        id: actBtnRow
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            text: "جدولة " + powerWindow.scheduledActionLabel()
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: actMouse.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                        }
                        MaterialSymbol {
                            icon: "expand_more"
                            size: 15
                            color: actMouse.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                        }
                    }

                    MouseArea {
                        id: actMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (powerWindow.scheduledAction === "shutdown") powerWindow.scheduledAction = "suspend"
                            else if (powerWindow.scheduledAction === "suspend") powerWindow.scheduledAction = "hibernate"
                            else powerWindow.scheduledAction = "shutdown"
                        }
                    }
                }

                Text {
                    visible: powerWindow.scheduledSeconds > 0
                    text: powerWindow.scheduledActionLabel() + " خلال " + powerWindow.formatTimer(powerWindow.scheduledSeconds)
                    font.pixelSize: 12
                    font.weight: Font.Black
                    color: Theme.m3_onTertiaryContainer
                }

                Repeater {
                    model: powerWindow.scheduledSeconds > 0 ? [0] : [15, 30, 60, 120]
                    delegate: Rectangle {
                        required property int modelData
                        implicitWidth: chipText.implicitWidth + 18
                        implicitHeight: 30
                        radius: chipMouse.pressed ? 10 : 15
                        color: chipMouse.containsMouse
                               ? (modelData === 0 ? Theme.m3_error : Theme.m3_tertiary)
                               : (modelData === 0 ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_onSurface, 0.07))
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: modelData === 0 ? "إلغاء" : (modelData >= 60 ? (modelData / 60) + "س" : modelData + "د")
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: chipMouse.containsMouse
                                   ? (modelData === 0 ? Theme.m3_onError : Theme.m3_onTertiary)
                                   : (modelData === 0 ? Theme.m3_onErrorContainer : Theme.m3_onSurface)
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: powerWindow.scheduledSeconds = modelData * 60
                        }
                    }
                }
            }
        }
    }
}