// AppPermissionsSheet.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0


Item {
    id: permsSheet

    property string appName:    ""
    property string appId:      ""
    property string execString: ""
    property bool   isOpen:     false

    signal closed()

    anchors.fill: parent
    z: 200
    visible: isOpen

    property var  permsModel: []
    property bool isLoading:  false

    readonly property bool isFlatpak:
        execString.includes("flatpak run") || execString.startsWith("flatpak ")

    // ── فتح الشيت ─────────────────────────────────────
    function open() {
        isOpen    = true
        isLoading = true
        permsModel = []

        if (isFlatpak) {
            flatpakMetaProc._streamDone = false
            flatpakMetaProc.flatId  = appId.replace(".desktop", "")
            flatpakMetaProc.running = false
            loadTimer.start()
        } else {
            polkitProc._streamDone = false
            polkitProc.pkgId   = appId.replace(".desktop", "")
            polkitProc.running = false
            polkitTimer.start()
        }
    }

    function close() {
        isOpen = false
        closed()
    }

    Timer { id: loadTimer;   interval: 50; repeat: false; onTriggered: flatpakMetaProc.running = true }
    Timer { id: polkitTimer; interval: 50; repeat: false; onTriggered: polkitProc.running = true }
    Timer { id: reloadTimer; interval: 80; repeat: false
        onTriggered: {
            flatpakMetaProc._streamDone = false
            flatpakMetaProc.flatId  = appId.replace(".desktop", "")
            flatpakMetaProc.running = false
            flatpakMetaProc.running = true
        }
    }

    // ── Flatpak: BASE metadata + user overrides ────────
    Process {
        id: flatpakMetaProc
        property string flatId: ""
        property bool _streamDone: false

        command: ["/bin/sh", "-c",
            "echo '=== BASE ==='; " +
            "flatpak info --show-metadata '" + flatId + "' 2>/dev/null; " +
            "echo '=== OVERRIDES ==='; " +
            "flatpak override --user --show '" + flatId + "' 2>/dev/null"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                flatpakMetaProc._streamDone = true
                var result = permsSheet._parseFlatpakCombined(this.text)
                permsSheet.permsModel = []
                permsSheet.permsModel = result
                permsSheet.isLoading  = false
            }
        }

        onExited: function(exitCode) {
            if (flatpakMetaProc._streamDone) return
            permsSheet.permsModel = [{
                label: "التطبيق غير مثبت كـ Flatpak أو تعذّر جلب بياناته",
                icon: "󰅗", key: "", section: "", granted: false, toggleable: false
            }]
            permsSheet.isLoading = false
        }
    }

    // ── Pacman: polkit / D-Bus / SUID / capabilities ───
    Process {
        id: polkitProc
        property string pkgId: ""
        property bool _streamDone: false

        command: ["/bin/sh", "-c",
            // محاولة 1: الاسم المباشر
            "PKG=$(pacman -Qo '/usr/share/applications/" + pkgId + ".desktop' 2>/dev/null | awk '{print $(NF-1)}');" +
            // محاولة 2: glob — ملف يبدأ بـ pkgId
            "if [ -z \"$PKG\" ]; then " +
            "  DESK=$(ls /usr/share/applications/" + pkgId + "*.desktop 2>/dev/null | head -1);" +
            "  [ -n \"$DESK\" ] && PKG=$(pacman -Qo \"$DESK\" 2>/dev/null | awk '{print $(NF-1)}');" +
            "fi;" +
            // محاولة 3: find — ملف يحتوي pkgId في اسمه
            "if [ -z \"$PKG\" ]; then " +
            "  DESK=$(find /usr/share/applications/ -name '*" + pkgId + "*.desktop' 2>/dev/null | head -1);" +
            "  [ -n \"$DESK\" ] && PKG=$(pacman -Qo \"$DESK\" 2>/dev/null | awk '{print $(NF-1)}');" +
            "fi;" +
            // محاولة 4: binary في PATH
            "if [ -z \"$PKG\" ]; then " +
            "  BIN=$(which '" + pkgId + "' 2>/dev/null);" +
            "  [ -n \"$BIN\" ] && PKG=$(pacman -Qo \"$BIN\" 2>/dev/null | awk '{print $(NF-1)}');" +
            "fi;" +
            // محاولة 5: اسم الحزمة مباشرة
            "[ -z \"$PKG\" ] && pacman -Qi '" + pkgId + "' &>/dev/null && PKG='" + pkgId + "';" +
            "[ -z \"$PKG\" ] && echo 'PKG_NOT_FOUND' && exit 0;" +
            "echo \"PKG_NAME:$PKG\";" +
            // polkit actions
            "for f in $(pacman -Ql \"$PKG\" 2>/dev/null | awk '{print $2}' | grep '\\.policy$'); do " +
            "  grep -o 'id=\"[^\"]*\"' \"$f\" 2>/dev/null | sed 's/id=\"//;s/\"//'; " +
            "done | sed 's/^/POLKIT:/'; " +
            // D-Bus services
            "pacman -Ql \"$PKG\" 2>/dev/null | awk '{print $2}' | grep -E '\\.(service|conf)$' | grep -i dbus | while read f; do echo \"DBUS:$f\"; done;" +
            // SUID binaries
            "pacman -Ql \"$PKG\" 2>/dev/null | awk '{print $2}' | while read f; do " +
            "  [ -f \"$f\" ] && perm=$(stat -c '%a' \"$f\" 2>/dev/null); " +
            "  case \"$perm\" in 4[0-7][0-7][0-7]|2[0-7][0-7][0-7]) echo \"SUID:$f\" ;; esac; " +
            "done;" +
            // Linux capabilities
            "pacman -Ql \"$PKG\" 2>/dev/null | awk '{print $2}' | while read f; do " +
            "  [ -f \"$f\" ] && cap=$(getcap \"$f\" 2>/dev/null); " +
            "  [ -n \"$cap\" ] && echo \"CAPS:$cap\"; " +
            "done"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                polkitProc._streamDone = true
                var result = permsSheet._parsePacmanPerms(this.text)
                permsSheet.permsModel = result.length > 0 ? result : [{
                    label: "لا توجد صلاحيات خاصة مكتشفة (حزمة عادية)",
                    icon: "󰄨", key: "", section: "", granted: true, toggleable: false
                }]
                permsSheet.isLoading = false
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() !== "")
                    console.warn("polkitProc stderr:", this.text)
            }
        }

        onExited: function(exitCode) {
            if (polkitProc._streamDone) return
            permsSheet.permsModel = [{
                label: "لا توجد صلاحيات خاصة مكتشفة لهذه الحزمة",
                icon: "󰄨", key: "", section: "", granted: true, toggleable: false
            }]
            permsSheet.isLoading = false
        }
    }

    // ── flatpak override (منح / سحب) ──────────────────
    Process {
        id: overrideProc
        property string cmd: ""
        command: ["/bin/sh", "-c", cmd]

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() !== "")
                    console.warn("overrideProc ERROR:", this.text)
            }
        }

        onExited: function(exitCode) {
            permsSheet.isLoading  = true
            permsSheet.permsModel = []
            reloadTimer.start()
        }
    }

    // ════════════════════════════════════════════════════
    // دوال التحليل
    // ════════════════════════════════════════════════════

    function _parseFlatpakCombined(raw) {
        var baseRaw     = ""
        var overrideRaw = ""
        var inOverride  = false

        raw.split("\n").forEach(function(line) {
            if (line.trim() === "=== BASE ===")      { inOverride = false; return }
            if (line.trim() === "=== OVERRIDES ===") { inOverride = true;  return }
            if (inOverride) overrideRaw += line + "\n"
            else            baseRaw     += line + "\n"
        })

        var basePerms = permsSheet._parseContextBlock(baseRaw)
        var overrides = permsSheet._parseContextBlock(overrideRaw)

        var overrideMap = {}
        overrides.forEach(function(o) { overrideMap[o.key] = o.granted })

        var result = basePerms.map(function(p) {
            if (overrideMap.hasOwnProperty(p.key))
                return Object.assign({}, p, { granted: overrideMap[p.key] })
            return p
        })

        overrides.forEach(function(o) {
            if (o.granted && !basePerms.find(function(p) { return p.key === o.key }))
                result.push(o)
        })

        if (result.length === 0)
            result.push({
                label: "لا توجد صلاحيات خاصة — يعمل في صندوق رمل محكم",
                icon: "󰄨", key: "", section: "", granted: true, toggleable: false
            })

        return result
    }

    function _parseContextBlock(raw) {
        var result  = []
        var lines   = raw.split("\n")
        var section = ""

        var contextLabels = {
            "network":                { icon: "󰖩", label: "الوصول للشبكة"                },
            "ipc":                    { icon: "󰛡", label: "مشاركة IPC مع المضيف"         },
            "pulseaudio":             { icon: "󰕾", label: "الصوت (PulseAudio)"           },
            "wayland":                { icon: "󰆧", label: "الشاشة (Wayland)"             },
            "x11":                    { icon: "󰆧", label: "الشاشة (X11)"                 },
            "fallback-x11":           { icon: "󰆧", label: "الشاشة (X11 fallback)"        },
            "dri":                    { icon: "󰢮", label: "تسريع الرسوميات (DRI)"        },
            "glx":                    { icon: "󰢮", label: "OpenGL (GLX)"                 },
            "vulkan":                 { icon: "󰢮", label: "Vulkan GPU"                    },
            "bluetooth":              { icon: "󰂯", label: "Bluetooth"                   },
            "cups":                   { icon: "󰐪", label: "الطباعة (CUPS)"              },
            "camera":                 { icon: "󰄀", label: "الكاميرا (Pipewire)"          },
            "microphone":             { icon: "󰍬", label: "الميكروفون (Pipewire)"        },
            "gpg-keys":               { icon: "󰌆", label: "مفاتيح GPG"                   },
            "ssh-auth":               { icon: "󰌆", label: "SSH Authentication"           },
            "pcsc":                   { icon: "󰒅", label: "قارئ البطاقات الذكية"         },
            "usb":                    { icon: "󰙵", label: "USB"                          },
            "kvm":                    { icon: "󰋊", label: "KVM (افتراضية)"              },
            "inherit-wayland-socket": { icon: "󰆧", label: "Wayland Socket (موروث)"      },
        }

        var fsLabels = {
            "home":           { icon: "󰋞", label: "المجلد الرئيسي (~)"             },
            "host":           { icon: "󰋊", label: "نظام الملفات بالكامل (/)"       },
            "host-os":        { icon: "󰋊", label: "نظام ملفات OS (/usr, /lib...)"  },
            "host-etc":       { icon: "󰒓", label: "ملفات الإعداد (/etc)"           },
            "xdg-config":     { icon: "󰒓", label: "مجلد الإعدادات (~/.config)"     },
            "xdg-data":       { icon: "󰉋", label: "مجلد البيانات (~/.local/share)" },
            "xdg-cache":      { icon: "󰋚", label: "مجلد الكاش (~/.cache)"          },
            "xdg-desktop":    { icon: "󰇄", label: "سطح المكتب"                    },
            "xdg-documents":  { icon: "󰈙", label: "المستندات"                     },
            "xdg-download":   { icon: "󰇚", label: "التنزيلات"                     },
            "xdg-music":      { icon: "󰝚", label: "الموسيقى"                      },
            "xdg-pictures":   { icon: "󰋩", label: "الصور"                         },
            "xdg-videos":     { icon: "󰿎", label: "الفيديو"                       },
            "xdg-run":        { icon: "󰜎", label: "مجلد Runtime"                  },
            "xdg-templates":  { icon: "󰈚", label: "القوالب"                       },
            "xdg-publicshare":{ icon: "󰉦", label: "المشاركة العامة"               },
            "/tmp":           { icon: "󰝒", label: "المجلد المؤقت (/tmp)"          },
        }

        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line === "") continue

            if (line.startsWith("[") && line.endsWith("]")) {
                section = line.slice(1, -1)
                continue
            }

            if (section === "Context") {
                var eqIdx = line.indexOf("=")
                if (eqIdx === -1) continue
                var key = line.slice(0, eqIdx).trim()
                var val = line.slice(eqIdx + 1).trim()

                if (!["shared","sockets","devices","filesystems","features"].includes(key)) continue

                val.split(";").forEach(function(item) {
                    item = item.trim()
                    if (item === "") return
                    var denied = item.startsWith("!")
                    var clean  = item.replace("!", "").split(":")[0]
                    var mode   = item.includes(":ro") ? " (قراءة فقط)" : item.includes(":create") ? " (إنشاء)" : ""

                    var info
                    if (key === "filesystems")
                        info = fsLabels[clean] || { icon: "󰉋", label: "مسار: " + clean }
                    else
                        info = contextLabels[clean] || { icon: "󰒃", label: key + ": " + clean }

                    result.push({
                        label:      info.label + mode,
                        icon:       info.icon,
                        key:        key + "=" + clean,
                        section:    "Context",
                        granted:    !denied,
                        toggleable: true
                    })
                })
            }

            else if (section === "Session Bus Policy") {
                var eq2 = line.indexOf("=")
                if (eq2 === -1) continue
                var busName = line.slice(0, eq2).trim()
                var policy  = line.slice(eq2 + 1).trim()
                if (policy === "none") continue
                result.push({
                    label: "D-Bus جلسة: " + busName + " (" + policy + ")",
                    icon: "󰘐", key: "session-bus=" + busName,
                    section: "Session Bus Policy",
                    granted: true, toggleable: false
                })
            }

            else if (section === "System Bus Policy") {
                var eq3 = line.indexOf("=")
                if (eq3 === -1) continue
                var sysName = line.slice(0, eq3).trim()
                var sysPol  = line.slice(eq3 + 1).trim()
                if (sysPol === "none") continue
                result.push({
                    label: "D-Bus نظام: " + sysName + " (" + sysPol + ")",
                    icon: "󰘐", key: "system-bus=" + sysName,
                    section: "System Bus Policy",
                    granted: true, toggleable: false
                })
            }

            else if (section === "Environment") {
                var eq4 = line.indexOf("=")
                if (eq4 === -1) continue
                var envKey = line.slice(0, eq4).trim()
                var envVal = line.slice(eq4 + 1).trim()
                var importantEnv = ["GTK_USE_PORTAL","ELECTRON_OZONE_PLATFORM_HINT","WAYLAND_DISPLAY","DISPLAY"]
                if (importantEnv.includes(envKey)) {
                    result.push({
                        label: "متغير بيئة: " + envKey + "=" + envVal,
                        icon: "󰙵", key: "", section: "Environment",
                        granted: true, toggleable: false
                    })
                }
            }
        }

        return result
    }

    function _parsePacmanPerms(raw) {
        if (raw.includes("PKG_NOT_FOUND")) {
            return [{
                label: "تعذّر تحديد اسم الحزمة لهذا التطبيق",
                icon: "󰅗", key: "", section: "", granted: false, toggleable: false
            }]
        }

        var result = []
        var polkit = ""
        var dbus   = ""
        var suid   = ""
        var caps   = ""

        raw.split("\n").forEach(function(line) {
            if (line.startsWith("POLKIT:")) polkit += line.slice(7) + "\n"
            else if (line.startsWith("DBUS:")) dbus  += line.slice(5) + "\n"
            else if (line.startsWith("SUID:")) suid  += line.slice(5) + "\n"
            else if (line.startsWith("CAPS:")) caps  += line.slice(5) + "\n"
        })

        polkit.trim().split("\n").forEach(function(action) {
            action = action.trim()
            if (action === "") return
            result.push({
                label: "Polkit: " + action,
                icon: "󰌆", key: "", section: "polkit",
                granted: true, toggleable: false
            })
        })

        dbus.trim().split("\n").forEach(function(f) {
            f = f.trim()
            if (f === "") return
            result.push({
                label: "D-Bus service: " + f.split("/").pop(),
                icon: "󰘐", key: "", section: "dbus",
                granted: true, toggleable: false
            })
        })

        suid.trim().split("\n").forEach(function(line) {
            line = line.trim()
            if (line === "") return
            result.push({
                label: "SUID/SGID binary: " + line.split("/").pop(),
                icon: "󰒃", key: "", section: "suid",
                granted: true, toggleable: false
            })
        })

        caps.trim().split("\n").forEach(function(line) {
            line = line.trim()
            if (line === "") return
            result.push({
                label: "Linux Capability: " + line,
                icon: "󰢮", key: "", section: "caps",
                granted: true, toggleable: false
            })
        })

        if (result.length === 0)
            result.push({
                label: "لا توجد صلاحيات خاصة مكتشفة (حزمة عادية)",
                icon: "󰄨", key: "", section: "", granted: true, toggleable: false
            })

        return result
    }

    function togglePerm(perm) {
        if (!perm.toggleable || perm.key === "") return

        var id       = appId.replace(".desktop", "")
        var parts    = perm.key.split("=")
        var permType = parts[0]
        var permVal  = parts[1]

        var cmd
        if (perm.granted) {
            var noMap = {
                "filesystems": "nofilesystem",
                "shared":      "unshare",
                "sockets":     "nosocket",
                "devices":     "nodevice",
                "features":    "disallow"
            }
            cmd = "flatpak override --user --" + (noMap[permType] || "no" + permType) + "=" + permVal + " " + id
        } else {
            var yesMap = {
                "filesystems": "filesystem",
                "shared":      "share",
                "sockets":     "socket",
                "devices":     "device",
                "features":    "allow"
            }
            cmd = "flatpak override --user --" + (yesMap[permType] || permType.replace(/s$/, "")) + "=" + permVal + " " + id
        }

        overrideProc.cmd     = cmd
        overrideProc.running = false
        overrideProc.running = true
    }

    // ════════════════════════════════════════════════
    // Scrim
    // ════════════════════════════════════════════════
    Rectangle {
        anchors.fill: parent
        color: "#52000000"
        opacity: permsSheet.isOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutSine } }
        MouseArea {
            anchors.fill: parent
            onClicked: permsSheet.close()
        }
    }

    // ════════════════════════════════════════════════
    // Sheet Card
    // ════════════════════════════════════════════════
    Rectangle {
        id: card

        readonly property int contentH: innerCol.implicitHeight + 380
        readonly property int maxH:     Math.min(permsSheet.height * 0.85, contentH)

        anchors.bottom: parent.bottom
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.leftMargin:  permsSheet.width > 640 ? (permsSheet.width - 600) / 3.0 : 0
        anchors.rightMargin: anchors.leftMargin

        height: permsSheet.isOpen ? maxH : 0
        Behavior on height {
            NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2,0.0,0.0,1.0] }
        }

        topLeftRadius:  28
        topRightRadius: 28
        color: Theme.m3_surfaceContainerLow
        clip: true

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0,0,0,0.3)
            shadowBlur: 1.0
            shadowVerticalOffset: -4
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── Drag Handle ───────────────────────────
            Item {
                Layout.fillWidth: true; height: 36
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top; anchors.topMargin: 12
                    width: 32; height: 4; radius: 2
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.4)
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.SizeVerCursor
                    onClicked: permsSheet.close()
                }
            }

            // ── Header ────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 22; Layout.rightMargin: 16
                Layout.bottomMargin: 4
                spacing: 10

                Text { text: "󰒃"; font.pixelSize: 20; color: Theme.m3_tertiary }

                Text {
                    text: "صلاحيات " + permsSheet.appName
                    font.pixelSize: 18; font.weight: Font.ExtraBold
                    color: Theme.m3_onSurface
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Rectangle {
                    width: 34; height: 34; radius: 17
                    color: closeM2.containsMouse
                        ? Qt.alpha(Theme.m3_onSurface, 0.1)
                        : Qt.alpha(Theme.m3_onSurface, 0.05)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    scale: closeM2.pressed ? 0.88 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 16; color: Theme.m3_onSurface }
                    MouseArea {
                        id: closeM2; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: permsSheet.close()
                    }
                }
            }

            // ── بانر نوع التطبيق ──────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 22; Layout.rightMargin: 22
                Layout.bottomMargin: 10
                height: bannerRow.implicitHeight + 16
                radius: 12
                color: permsSheet.isFlatpak
                    ? Qt.alpha(Theme.m3_primaryContainer, 0.5)
                    : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5)

                RowLayout {
                    id: bannerRow
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    anchors.margins: 12; spacing: 8
                    Text {
                        text: permsSheet.isFlatpak ? "󰏖" : "󰮢"; font.pixelSize: 14
                        color: permsSheet.isFlatpak ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                    }
                    Text {
                        text: permsSheet.isFlatpak
                            ? "Flatpak — يعمل داخل صندوق رمل، يمكن تعطيل الصلاحيات بالضغط على المفتاح"
                            : "حزمة Pacman — لا صندوق رمل، الأذونات المعروضة من polkit/D-Bus/capabilities"
                        font.pixelSize: 12
                        color: permsSheet.isFlatpak ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                        wrapMode: Text.WordWrap; Layout.fillWidth: true
                    }
                }
            }

            // ── قائمة الصلاحيات ───────────────────────
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: innerCol.implicitHeight + 24
                clip: true; boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded; width: 4
                    contentItem: Rectangle { radius: 2; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.22) }
                }

                ColumnLayout {
                    id: innerCol
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                    spacing: 6

                    // Loading indicator
                    Item {
                        Layout.fillWidth: true; height: 60
                        visible: permsSheet.isLoading
                        RowLayout {
                            anchors.centerIn: parent; spacing: 12
                            Text {
                                text: "󱥸"; font.pixelSize: 20; color: Theme.m3_primary
                                RotationAnimator on rotation {
                                    from: 0; to: 360; duration: 1200
                                    loops: Animation.Infinite
                                    running: permsSheet.isLoading
                                }
                            }
                            Text { text: "جارٍ تحليل الصلاحيات..."; font.pixelSize: 13; color: Theme.m3_onSurfaceVariant }
                        }
                    }

                    // صفوف الصلاحيات
                    Repeater {
                        id: permsRepeater
                        model: permsSheet.permsModel

                        delegate: Rectangle {
                            required property var modelData
                            required property int index

                            readonly property var _perm: modelData

                            Layout.fillWidth: true
                            height: permsSheet.isLoading ? 0 : 62
                            opacity: permsSheet.isLoading ? 0 : 1
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            radius: 16
                            color: rowHover.containsMouse
                                ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5)
                            Behavior on color { ColorAnimation { duration: 130 } }

                            RowLayout {
                                anchors {
                                    left: parent.left; right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: 14; rightMargin: 12
                                }
                                spacing: 12

                                // أيقونة
                                Rectangle {
                                    width: 36; height: 36; radius: 18
                                    color: _perm.granted
                                        ? Qt.alpha(Theme.m3_primaryContainer, 0.7)
                                        : Qt.alpha(Theme.m3_errorContainer, 0.5)
                                    Behavior on color { ColorAnimation { duration: 200 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: _perm.icon; font.pixelSize: 17
                                        color: _perm.granted
                                            ? Theme.m3_onPrimaryContainer
                                            : Theme.m3_onErrorContainer
                                        Behavior on color { ColorAnimation { duration: 200 } }
                                    }
                                }

                                // النص
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text {
                                        text: _perm.label
                                        font.pixelSize: 13; font.weight: Font.Medium
                                        color: Theme.m3_onSurface
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        visible: _perm.section !== "" && _perm.section !== "Context"
                                        text: _perm.section
                                        font.pixelSize: 10
                                        color: Theme.m3_onSurfaceVariant
                                    }
                                }

                                // Badge — للصلاحيات غير القابلة للتبديل
                                Rectangle {
                                    visible: !_perm.toggleable
                                    height: 22; radius: 11
                                    width: statusTxt.implicitWidth + 16
                                    color: _perm.granted
                                        ? Qt.alpha(Theme.m3_primaryContainer, 0.5)
                                        : Qt.alpha(Theme.m3_errorContainer, 0.5)
                                    Text {
                                        id: statusTxt
                                        anchors.centerIn: parent
                                        text: _perm.granted ? "نشط" : "غير نشط"
                                        font.pixelSize: 10; font.weight: Font.Medium
                                        color: _perm.granted
                                            ? Theme.m3_onPrimaryContainer
                                            : Theme.m3_onErrorContainer
                                    }
                                }

                                // Switch — Flatpak فقط
                                Rectangle {
                                    visible: _perm.toggleable && _perm.key !== ""
                                    width: 48; height: 28; radius: 14
                                    color: _perm.granted
                                        ? Theme.m3_primary
                                        : Qt.alpha(Theme.m3_outline, 0.3)
                                    Behavior on color { ColorAnimation { duration: 200 } }

                                    Rectangle {
                                        width: 22; height: 22; radius: 11
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: _perm.granted ? parent.width - width - 3 : 3
                                        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        color: _perm.granted ? Theme.m3_onPrimary : Theme.m3_outline
                                        Behavior on color { ColorAnimation { duration: 200 } }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: permsSheet.togglePerm(_perm)
                                    }
                                }
                            }

                            // ✅ يمرّر النقرات للعناصر الداخلية
                            MouseArea {
                                id: rowHover
                                anchors.fill: parent
                                hoverEnabled: true
                                propagateComposedEvents: true
                                onClicked:  mouse => mouse.accepted = false
                                onPressed:  mouse => mouse.accepted = false
                                onReleased: mouse => mouse.accepted = false
                            }
                        }
                    }

                    Item { Layout.preferredHeight: 8 }
                }
            }
        }
    }
}
