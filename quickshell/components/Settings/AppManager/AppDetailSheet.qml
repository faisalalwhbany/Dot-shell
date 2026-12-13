// AppDetailSheet.qml — M3 Expressive Modal Bottom Sheet — Enhanced
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0

Item {
    id: sheet

    property DesktopEntry app: null

    property bool   isForceOpen:   false
    property string cachedId:      ""
    property string cachedName:    ""
    property string cachedIcon:    ""
    property string cachedGeneric: ""
    property string cachedComment: ""
    property string cachedExec:    ""

    property string appSize:        "—"
    property string appVersion:     "—"
    property string pkgName:        ""
    property string appInstallDate: "—"
    property string appDeps:        "—"
    property string appFiles:       "—"
    property string appLicense:     "—"
    property bool   gnomeSoftwareAvailable: false
    property var    currentCommand: ["/bin/sh","-c","echo 'VER:—'"]

    property string uninstallState: "idle"
    property string uninstallLog:   ""
    property int    uninstallExit:  -1

    property bool   snackbarVisible: false
    property string snackbarText:    ""

    property bool   depsExpanded:   false
    property var    depsList:       []

    readonly property var systemPkgs: [
        "bash","sh","zsh","dash","base","base-devel",
        "systemd","pacman","glibc","linux","linux-firmware",
        "coreutils","util-linux","shadow","pam"
    ]

    signal close()

    anchors.fill: parent
    z: 99
    visible: (sheet.app !== null) || isForceOpen

    Component.onCompleted: checkGnomeSoftwareProc.running = true

    Process {
        id: checkGnomeSoftwareProc
        command: ["/bin/sh","-c","which gnome-software 2>/dev/null && echo FOUND || echo NOTFOUND"]
        stdout: StdioCollector {
            onStreamFinished: sheet.gnomeSoftwareAvailable = this.text.includes("FOUND")
        }
    }

    TextEdit { id: clipboardHelper; visible: false }

    function copyToClipboard(text) {
        clipboardHelper.text = text; clipboardHelper.selectAll(); clipboardHelper.copy()
        showSnack("تم النسخ: " + text)
    }

    function showSnack(msg) {
        sheet.snackbarText    = msg
        sheet.snackbarVisible = true
        snackbarTimer.restart()
    }

    function resolveExec(execStr) {
        const rawArgs = execStr.trim().split(/\s+/)
        const shells  = ["sh","bash","zsh","/bin/sh","/bin/bash"]
        let exec = rawArgs[0] || ""
        if (shells.includes(exec) && rawArgs.includes("-c") && rawArgs.length > 2)
            exec = rawArgs[rawArgs.indexOf("-c") + 1].replace(/['"]/g,"").split(/\s+/)[0]
        return exec.replace(/%[a-zA-Z]/g,"").trim()
    }

    onAppChanged: {
        if (app === null) return
        isForceOpen     = false
        cachedId        = app.id          || ""
        cachedName      = app.name        || ""
        cachedIcon      = app.icon        || ""
        cachedGeneric   = app.genericName || ""
        cachedComment   = app.comment     || ""
        cachedExec      = app.execString  || ""

        appSize         = "جارٍ التحميل..."
        appVersion      = "جارٍ التحميل..."
        appInstallDate  = "جارٍ التحميل..."
        appDeps         = "جارٍ التحميل..."
        appFiles        = "جارٍ التحميل..."
        appLicense      = "جارٍ التحميل..."
        pkgName         = ""
        depsExpanded    = false
        depsList        = []
        uninstallState  = "idle"
        uninstallLog    = ""
        uninstallExit   = -1

        const execStr   = cachedExec
        const isFlatpak = execStr.includes("flatpak run") || execStr.startsWith("flatpak ")

        if (isFlatpak) {
            const parts  = execStr.trim().split(/\s+/)
            const runIdx = parts.indexOf("run")
            let flatpakId = ""
            if (runIdx !== -1 && parts.length > runIdx + 1) {
                for (let i = runIdx + 1; i < parts.length; i++) {
                    if (!parts[i].startsWith("--") && !parts[i].startsWith("-")) {
                        flatpakId = parts[i]; break
                    }
                }
            }
            if (flatpakId === "") flatpakId = cachedId.replace(".desktop", "")

            pkgName = flatpakId

            currentCommand = ["/bin/sh", "-c",
                "ID=\"" + flatpakId + "\"; " +
                "INFO=$(flatpak info \"$ID\" 2>/dev/null); " +
                "VER=$(echo \"$INFO\" | grep -iE '^[[:space:]]*version[[:space:]]*:' | head -1 | sed 's/.*:[[:space:]]*//' | xargs); " +
                "SIZE=$(echo \"$INFO\" | grep -iE 'installed[[:space:]]+size' | head -1 | sed 's/.*:[[:space:]]*//' | xargs); " +
                "if [ -z \"$SIZE\" ]; then SIZE=$(flatpak info --show-size \"$ID\" 2>/dev/null | xargs); fi; " +
                "if echo \"$SIZE\" | grep -qE '^[0-9]+$'; then SIZE=$(numfmt --to=iec-i --suffix=B \"$SIZE\" 2>/dev/null); fi; " +
                "LIC=$(echo \"$INFO\" | grep -iE '^[[:space:]]*license' | head -1 | sed 's/.*:[[:space:]]*//' | xargs); " +
                "BRANCH=$(echo \"$INFO\" | grep -iE '^[[:space:]]*branch' | head -1 | sed 's/.*:[[:space:]]*//' | xargs); " +
                "DATE=$(stat -c '%y' ~/.local/share/flatpak/app/\"$ID\" 2>/dev/null | cut -d' ' -f1); " +
                "[ -z \"$DATE\" ] && DATE=$(stat -c '%y' /var/lib/flatpak/app/\"$ID\" 2>/dev/null | cut -d' ' -f1); " +
                "echo \"VER:${VER:-—}\"; " +
                "echo \"SIZE:${SIZE:-—}\"; " +
                "echo \"PKG:$ID\"; " +
                "echo \"DATE:${DATE:-—}\"; " +
                "RUNTIME=$(flatpak info --show-runtime \"$ID\" 2>/dev/null | xargs); " +
                "SDK=$(flatpak info --show-sdk \"$ID\" 2>/dev/null | xargs); " +
                "DEPS_STR=\"\"; [ -n \"$RUNTIME\" ] && DEPS_STR=\"$RUNTIME\"; " +
                "[ -n \"$SDK\" ] && DEPS_STR=\"${DEPS_STR:+$DEPS_STR|}$SDK\"; " +
                "echo \"DEPS:${DEPS_STR:-—}\"; " +
                "APP_DIR=$(flatpak info --show-location \"$ID\" 2>/dev/null | xargs); " +
                "[ -z \"$APP_DIR\" ] && APP_DIR=$(find ~/.local/share/flatpak/app/\"$ID\" /var/lib/flatpak/app/\"$ID\" -maxdepth 0 2>/dev/null | head -1); " +
                "FILES_COUNT=$(find \"$APP_DIR\" -type f 2>/dev/null | wc -l); " +
                "echo \"FILES:${FILES_COUNT:-—}\"; " +
                "echo \"LIC:${LIC:-${BRANCH:-—}}\"; "
            ]
            infoProc.running = false
            restartTimer.start()
            return
        }

        // ── Pacman ──
        const rawArgs = execStr.trim().split(/\s+/)
        let exec = rawArgs[0] || ""
        const shells = ["sh","bash","zsh","/bin/sh","/bin/bash","/usr/bin/sh","/usr/bin/bash"]
        if (shells.includes(exec) && rawArgs.includes("-c") && rawArgs.length > 2)
            exec = rawArgs[rawArgs.indexOf("-c") + 1].replace(/['"]/g,"").split(/\s+/)[0]
        exec = exec.replace(/%[a-zA-Z]/g,"").trim()

        currentCommand = ["/bin/sh","-c",
            "PKG=$(pacman -Qo \"/usr/share/applications/" + cachedId + "\" 2>/dev/null | awk '{print $(NF-1)}'); " +
            "if [ -z \"$PKG\" ]; then BIN=$(which \"" + exec + "\" 2>/dev/null); " +
            "[ -n \"$BIN\" ] && PKG=$(pacman -Qo \"$BIN\" 2>/dev/null | awk '{print $(NF-1)}'); fi; " +
            "if [ -z \"$PKG\" ]; then PKG=$(pacman -Qq \"" + cachedId.replace(".desktop","") + "\" 2>/dev/null); fi; " +
            "APPNAME_LOWER=$(echo \"" + cachedName.toLowerCase().replace(/\s+/g,"-") + "\" 2>/dev/null); " +
            "if [ -z \"$PKG\" ]; then PKG=$(pacman -Qq \"$APPNAME_LOWER\" 2>/dev/null); fi; " +
            "if [ -z \"$PKG\" ] && [ -n \"" + exec + "\" ]; then " +
            "  PKG=$(pacman -Qo $(which \"" + exec + "\" 2>/dev/null || echo '') 2>/dev/null | awk '{print $(NF-1)}'); fi; " +
            "if echo \"$PKG\" | grep -qE '^(bash|sh|zsh|dash|base|systemd|pacman|glibc|coreutils)$'; then PKG=''; fi; " +
            "if [ -n \"$PKG\" ]; then " +
            "  VER=$(pacman -Q \"$PKG\" 2>/dev/null | awk '{print $2}'); " +
            "  SIZE=$(pacman -Qi \"$PKG\" 2>/dev/null | grep 'Installed Size' | awk -F': ' '{print $2}' | xargs); " +
            "  LICENSE=$(pacman -Qi \"$PKG\" 2>/dev/null | grep '^Licenses' | awk -F': ' '{print $2}' | xargs); " +
            "  DATE=$(grep \" installed $PKG \" /var/log/pacman.log 2>/dev/null | tail -1 | awk '{print $1\" \"$2}' | tr -d '[]'); " +
            "  [ -z \"$DATE\" ] && DATE=$(stat -c '%y' /var/lib/pacman/local/${PKG}-*/desc 2>/dev/null | head -1 | cut -d' ' -f1); " +
            "  DEPS_NAMES=$(pacman -Qi \"$PKG\" 2>/dev/null | grep '^Depends On' | awk -F': ' '{print $2}' | tr ' ' '|' | sed 's/|*None|*//g'); " +
            "  DEPS_COUNT=$(echo \"$DEPS_NAMES\" | tr '|' '\\n' | grep -c '.'  2>/dev/null || echo 0); " +
            "  FILES=$(pacman -Ql \"$PKG\" 2>/dev/null | wc -l); " +
            "  echo \"VER:${VER:-—}\"; echo \"SIZE:${SIZE:-—}\"; echo \"PKG:${PKG}\"; " +
            "  echo \"DATE:${DATE:-—}\"; echo \"DEPSCOUNT:${DEPS_COUNT:-0}\"; echo \"DEPSNAMES:${DEPS_NAMES:-—}\"; echo \"FILES:${FILES:-—}\"; echo \"LIC:${LICENSE:-—}\"; " +
            "else " +
            "  BIN_PATH=$(which \"" + exec + "\" 2>/dev/null); " +
            "  BIN_SIZE=$(du -sh \"$BIN_PATH\" 2>/dev/null | awk '{print $1}'); " +
            "  echo 'VER:—'; echo \"SIZE:${BIN_SIZE:-—}\"; echo 'PKG:'; " +
            "  echo 'DATE:—'; echo 'DEPSCOUNT:—'; echo 'DEPSNAMES:—'; echo 'FILES:—'; echo 'LIC:—'; fi"
        ]
        infoProc.running = false
        restartTimer.start()
    }

    Timer { id: restartTimer;  interval: 50;   repeat: false; onTriggered: infoProc.running = true }
    Timer { id: retryTimer;    interval: 50;   repeat: false; onTriggered: uninstallProc.running = true }
    Timer { id: snackbarTimer; interval: 2500; repeat: false; onTriggered: sheet.snackbarVisible = false }

    Process {
        id: infoProc
        command: sheet.currentCommand
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of this.text.trim().split("\n")) {
                    if (line.startsWith("VER:"))        sheet.appVersion     = line.substring(4).trim()  || "—"
                    if (line.startsWith("SIZE:"))       sheet.appSize        = line.substring(5).trim()  || "—"
                    if (line.startsWith("PKG:"))        sheet.pkgName        = line.substring(4).trim()
                    if (line.startsWith("DATE:"))       sheet.appInstallDate = line.substring(5).trim()  || "—"
                    if (line.startsWith("DEPSCOUNT:"))  sheet.appDeps        = line.substring(10).trim() || "—"
                    if (line.startsWith("DEPSNAMES:")) {
                        const raw = line.substring(10).trim()
                        if (raw && raw !== "—") {
                            sheet.depsList = raw.split("|").map(s => s.trim()).filter(s => s.length > 0)
                        } else {
                            sheet.depsList = []
                        }
                    }
                    if (line.startsWith("DEPS:")) {
                        const raw = line.substring(5).trim()
                        if (raw && raw !== "—") {
                            const parts = raw.split(/[,|]/).map(s => s.trim()).filter(s => s.length > 0)
                            sheet.depsList = parts
                            sheet.appDeps  = String(parts.length)
                        } else {
                            sheet.appDeps = "—"
                        }
                    }
                    if (line.startsWith("FILES:"))      sheet.appFiles       = line.substring(6).trim()  || "—"
                    if (line.startsWith("LIC:"))        sheet.appLicense     = line.substring(4).trim()  || "—"
                }
            }
        }
    }

    Process {
        id: uninstallProc
        command: sheet.pkgName === "flatpak"
            ? ["flatpak","uninstall","--delete-data","-y",sheet.cachedId]
            : ["pkexec","pacman","--noconfirm","-Rns",sheet.pkgName]
        stdout: SplitParser { onRead: data => { sheet.uninstallLog += data + "\n" } }
        stderr: SplitParser { onRead: data => { sheet.uninstallLog += "⚠ " + data + "\n" } }
        onExited: exitCode => {
            sheet.uninstallExit  = exitCode
            sheet.uninstallState = exitCode === 0 ? "success" : "error"
        }
    }

    Process {
        id: openDirProc
        property string dir: "/usr/bin"
        command: ["/bin/sh", "-c", "nautilus --no-desktop \"" + dir + "\" &"]
    }
    Timer { id: openDirTimer; interval: 50; repeat: false; onTriggered: openDirProc.running = true }

    Process {
        id: findPathProc
        property string execName: ""
        command: [
            "/bin/sh", "-c",
            "which \"" + execName + "\" 2>/dev/null | xargs -I{} dirname {} 2>/dev/null || echo '/usr/bin'"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const dir = this.text.trim()
                openDirProc.dir = (dir !== "" ? dir : "/usr/bin")
                openDirTimer.start()
            }
        }
    }
    Timer { id: findPathTimer; interval: 50; repeat: false; onTriggered: findPathProc.running = true }

    function openDir(dir) {
        openDirProc.dir = dir
        openDirProc.running = false
        openDirTimer.start()
    }

    function openLocation(execStr) {
        const exec = sheet.resolveExec(execStr)
        if (exec !== "") {
            findPathProc.execName = exec
            findPathProc.running = false
            findPathTimer.start()
        } else {
            openDirProc.dir = "/usr/bin"
            openDirProc.running = false
            openDirTimer.start()
        }
    }

    Process { id: openDetailsProc }

    Process {
        id: pkgSearchProc
        property string targetPkg: ""
        command: ["/bin/sh", "-c",
            "T=$(which kitty alacritty foot wezterm xterm 2>/dev/null | head -1);" +
            "[ -z \"$T\" ] && T=xterm;" +
            "$T -e bash -c \"pacman -Si '" + pkgSearchProc.targetPkg + "' 2>/dev/null ||" +
            " yay -Si '" + pkgSearchProc.targetPkg + "' 2>/dev/null ||" +
            " echo 'الحزمة غير موجودة';" +
            " echo; read -p 'اضغط Enter للإغلاق...'\" &"
        ]
    }
    Timer { id: pkgSearchTimer; interval: 50; repeat: false; onTriggered: pkgSearchProc.running = true }

    function searchPackage(name) {
        pkgSearchProc.targetPkg = name
        pkgSearchProc.running   = false
        pkgSearchTimer.start()
        sheet.showSnack("فتح معلومات: " + name)
    }

    function openAppDetails() {
        const pkgId = sheet.pkgName !== "" && sheet.pkgName !== "flatpak"
            ? sheet.pkgName : sheet.cachedId.replace(".desktop","")
        if (sheet.gnomeSoftwareAvailable) {
            openDetailsProc.command = ["gnome-software","--details=" + pkgId]
            showSnack("فتح gnome-software...")
        } else {
            openDetailsProc.command = ["/bin/sh","-c",
                "xdg-open \"https://archlinux.org/packages/?q=" + encodeURIComponent(pkgId) + "\" 2>/dev/null & disown"
            ]
            showSnack("فتح صفحة الحزمة على الويب...")
        }
        openDetailsProc.running = false
        openDetailsProc.running = true
    }

    function copyAllInfo() {
        const info = [
            "التطبيق: " + sheet.cachedName,
            "الحزمة: "  + sheet.pkgName,
            "الإصدار: " + sheet.appVersion,
            "الحجم: "   + sheet.appSize,
            "تاريخ التثبيت: " + sheet.appInstallDate,
            "التبعيات: " + sheet.appDeps + (sheet.depsList.length > 0 ? " (" + sheet.depsList.join(", ") + ")" : ""),
            "الملفات: "  + sheet.appFiles,
            "الترخيص: "  + sheet.appLicense,
        ].join("\n")
        copyToClipboard(info)
    }

    // ══════════════════════════════════════════════════════
    // Scrim — محسَّن: opacity فقط بدون تأثير على layout
    // ══════════════════════════════════════════════════════
    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        opacity: (sheet.app !== null || sheet.isForceOpen) ? 1 : 0
        // ✅ تعطيل التفاعل أثناء الأنيميشن لمنع input lag
        enabled: opacity > 0.05
        Behavior on opacity {
            NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (sheet.uninstallState === "idle") {
                    sheet.isForceOpen = false
                    sheet.close()
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // Bottom Sheet — ✅ الأنيميشن المحسَّن بالكامل
    // ══════════════════════════════════════════════════════
    Rectangle {
        id: bottomSheet

        readonly property int  maxHeight: Math.min(sheet.height * 0.92, contentFlick.contentHeight + 72)
        readonly property bool isOpen:    sheet.app !== null || sheet.isForceOpen

        anchors.bottom: parent.bottom
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.leftMargin:  sheet.width > 680 ? (sheet.width - 640) / 2 : 0
        anchors.rightMargin: anchors.leftMargin

        // ✅ الارتفاع ثابت دائماً — لا يُعيد حساب layout في كل frame
        height: maxHeight

        topLeftRadius:  32
        topRightRadius: 32
        color: Theme.m3_surfaceContainerLow

        // ✅ clip فقط عند الحاجة الفعلية (أثناء السكرول) — لا overhead أثناء الأنيميشن
        clip: contentFlick.moving || contentFlick.flicking

        // ✅ layer يُفعَّل فقط بعد اكتمال الدخول — لا GPU overhead أثناء الأنيميشن
        layer.enabled: bottomSheet.isOpen
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowColor:          Qt.rgba(0, 0, 0, 0.32)
            shadowBlur:           1.4
            shadowVerticalOffset: -8
        }

        
        transform: Translate { id: sheetSlide; y: 0 }

        states: [
            State {
                name: "open"
                when: bottomSheet.isOpen
                PropertyChanges { target: sheetSlide;  y: 0 }
                PropertyChanges { target: bottomSheet; opacity: 1.0 }
            },
            State {
                name: "closed"
                when: !bottomSheet.isOpen
                PropertyChanges { target: sheetSlide;  y: bottomSheet.maxHeight + 35 }
                PropertyChanges { target: bottomSheet; opacity: 0.0 }
            }
        ]

        transitions: [
            // دخول: fast-out slow-in مع ارتداد خفيف جداً (Expressive)
            Transition {
                from: "closed"; to: "open"
                ParallelAnimation {
                    NumberAnimation {
                        target:   sheetSlide
                        property: "y"
                        duration: 380
                        easing.type:        Easing.BezierSpline
                        easing.bezierCurve: [0.3, 1.4, 0.6, 1.0]
                    }
                    NumberAnimation {
                        target:   bottomSheet
                        property: "opacity"
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            },
            // خروج: أسرع وبدون ارتداد
            Transition {
                from: "open"; to: "closed"
                ParallelAnimation {
                    NumberAnimation {
                        target:   sheetSlide
                        property: "y"
                        duration: 260
                        easing.type:        Easing.BezierSpline
                        easing.bezierCurve: [0.3, 0.0, 0.78, 0.15]
                    }
                    NumberAnimation {
                        target:   bottomSheet
                        property: "opacity"
                        duration: 220
                        easing.type: Easing.InCubic
                    }
                }
            }
        ]

        // ── طبقة التعتيم أثناء الإلغاء ──────────────────
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.38)
            opacity: sheet.uninstallState !== "idle" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }
            z: 5
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── Drag Handle ──────────────────────────────
            Item {
                Layout.fillWidth: true; height: 32
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top; anchors.topMargin: 10
                    width: 36; height: 4; radius: 2
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.35)
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.SizeVerCursor
                    onClicked: {
                        if (sheet.uninstallState === "idle") { sheet.isForceOpen = false; sheet.close() }
                    }
                }
            }

            // ── Scrollable Content ───────────────────────
            Flickable {
                id: contentFlick
                Layout.fillWidth: true; Layout.fillHeight: true
                contentHeight: mainCol.implicitHeight + 40
                clip: true; boundsBehavior: Flickable.StopAtBounds
                interactive: sheet.uninstallState === "idle"
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded; width: 3
                    contentItem: Rectangle { radius: 2; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.2) }
                }

                ColumnLayout {
                    id: mainCol
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
                    spacing: 14

                    // ── Hero Header ──────────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: headerRow.implicitHeight + 32
                        radius: 28
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.22)
                        border.color: Qt.alpha(Theme.m3_primary, 0.1)
                        border.width: 1

                        RowLayout {
                            id: headerRow
                            anchors { fill: parent; margins: 16 }
                            spacing: 16

                            Rectangle {
                                width: 76; height: 76; radius: 24
                                color: Qt.alpha(Theme.m3_secondaryContainer, 0.9)
                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    shadowEnabled: true
                                    shadowColor: Qt.alpha(Theme.m3_primary, 0.25)
                                    shadowBlur: 1.0; shadowVerticalOffset: 4
                                }
                                Image {
                                    anchors.centerIn: parent; width: 52; height: 52
                                    source: Quickshell.iconPath(sheet.cachedIcon, "application-x-executable")
                                    fillMode: Image.PreserveAspectFit; smooth: true; asynchronous: true
                                    onStatusChanged: if (status === Image.Error)
                                        source = Quickshell.iconPath("application-x-executable", "")
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: sheet.cachedName
                                    font.pixelSize: 22; font.weight: Font.ExtraBold
                                    color: Theme.m3_onSurface; elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: sheet.cachedGeneric
                                    font.pixelSize: 12; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.85)
                                    visible: sheet.cachedGeneric !== ""; elide: Text.ElideRight
                                }

                                Flow {
                                    Layout.fillWidth: true; spacing: 6
                                    Rectangle {
                                        height: 24; radius: 12; width: vt.implicitWidth + 16
                                        color: Qt.alpha(Theme.m3_primaryContainer, 0.8)
                                        RowLayout { anchors.centerIn: parent; spacing: 4
                                            Text { text: "󰏫"; font.pixelSize: 10; color: Theme.m3_onPrimaryContainer }
                                            Text { id: vt; text: sheet.appVersion; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.m3_onPrimaryContainer }
                                        }
                                    }
                                    Rectangle {
                                        height: 24; radius: 12; width: st.implicitWidth + 16
                                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.75)
                                        RowLayout { anchors.centerIn: parent; spacing: 4
                                            Text { text: "󰉋"; font.pixelSize: 10; color: Theme.m3_onSecondaryContainer }
                                            Text { id: st; text: sheet.appSize; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.m3_onSecondaryContainer }
                                        }
                                    }
                                    Rectangle {
                                        height: 24; radius: 12; width: lt.implicitWidth + 16
                                        visible: sheet.appLicense !== "—" && sheet.appLicense !== "جارٍ التحميل..."
                                        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.7)
                                        RowLayout { anchors.centerIn: parent; spacing: 4
                                            Text { text: "󰿃"; font.pixelSize: 10; color: Theme.m3_onTertiaryContainer }
                                            Text { id: lt; text: sheet.appLicense; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.m3_onTertiaryContainer }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 38; height: 38; radius: 19
                                color: closeM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.05)
                                Behavior on color { ColorAnimation { duration: 150 } }
                                scale: closeM.pressed ? 0.86 : 1.0
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 17; color: Qt.alpha(Theme.m3_onSurface, 0.7) }
                                MouseArea {
                                    id: closeM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    enabled: sheet.uninstallState === "idle"
                                    onClicked: { sheet.isForceOpen = false; sheet.close() }
                                }
                            }
                        }
                    }

                    // ── Description ──────────────────────
                    Text {
                        Layout.fillWidth: true; Layout.leftMargin: 4
                        text: sheet.cachedComment
                        font.pixelSize: 13; color: Qt.alpha(Theme.m3_onSurface, 0.65)
                        wrapMode: Text.WordWrap; lineHeight: 1.5
                        visible: sheet.cachedComment !== ""
                    }

                    // ── Launch Button ─────────────────────
                    Rectangle {
                        Layout.fillWidth: true; height: 56; radius: 28
                        visible: sheet.app !== null
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: launchM.containsMouse ? Qt.lighter(Theme.m3_primary, 1.1) : Theme.m3_primary }
                            GradientStop { position: 1.0; color: launchM.containsMouse ? Theme.m3_primary : Qt.darker(Theme.m3_primary, 1.15) }
                        }
                        scale: launchM.pressed ? 0.97 : 1.0
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        RowLayout { anchors.centerIn: parent; spacing: 10
                            Text { text: "󰐊"; font.pixelSize: 21; color: Theme.m3_onPrimary }
                            Text { text: "تشغيل التطبيق"; font.pixelSize: 15; font.weight: Font.ExtraBold; color: Theme.m3_onPrimary }
                        }
                        MouseArea {
                            id: launchM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (sheet.app) { sheet.app.execute(); sheet.close() } }
                        }
                    }

                    // ── Action Chips ──────────────────────
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 4; columnSpacing: 8; rowSpacing: 8

                        component ActionChip: Rectangle {
                            property string chipIcon:      ""
                            property string chipLabel:     ""
                            property color  activeColor:   Theme.m3_secondaryContainer
                            property color  activeOnColor: Theme.m3_onSecondaryContainer
                            property bool   chipEnabled:   true

                            height: 64; radius: 20
                            color: chipM.containsMouse && chipEnabled
                                ? Qt.alpha(activeColor, 0.95)
                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, chipM.containsMouse ? 0 : 0.3)
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: 160 } }
                            scale: chipM.pressed && chipEnabled ? 0.93 : 1.0
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            opacity: chipEnabled ? 1.0 : 0.45

                            signal tapped()

                            ColumnLayout {
                                anchors.centerIn: parent; spacing: 5
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: chipIcon; font.pixelSize: 20
                                    color: chipM.containsMouse && parent.parent.chipEnabled
                                        ? parent.parent.activeOnColor : Theme.m3_onSurfaceVariant
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: chipLabel; font.pixelSize: 11; font.weight: Font.Medium
                                    color: chipM.containsMouse && parent.parent.chipEnabled
                                        ? parent.parent.activeOnColor : Qt.alpha(Theme.m3_onSurfaceVariant, 0.8)
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                }
                            }
                            MouseArea {
                                id: chipM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                enabled: parent.chipEnabled
                                onClicked: parent.tapped()
                            }
                        }

                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: "󱂵"; chipLabel: "المسار"
                            activeColor: Theme.m3_secondaryContainer
                            activeOnColor: Theme.m3_onSecondaryContainer
                            onTapped: sheet.openLocation(sheet.cachedExec)
                        }
                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: sheet.gnomeSoftwareAvailable ? "󰮯" : "󰖟"
                            chipLabel: sheet.gnomeSoftwareAvailable ? "تفاصيل" : "الويب"
                            activeColor: Theme.m3_tertiaryContainer
                            activeOnColor: Theme.m3_onTertiaryContainer
                            onTapped: sheet.openAppDetails()
                        }
                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: "󰆏"; chipLabel: "نسخ"
                            activeColor: Theme.m3_primaryContainer
                            activeOnColor: Theme.m3_onPrimaryContainer
                            onTapped: sheet.copyAllInfo()
                        }
                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: "󰒃"; chipLabel: "الصلاحيات"
                            activeColor: Theme.m3_tertiaryContainer
                            activeOnColor: Theme.m3_onTertiaryContainer
                            onTapped: permsSheet.open()
                        }
                    }

                    // ── Package Info Card ─────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: infoCardHeader.height + 1 + infoGrid.implicitHeight + 48
                        radius: 24
                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                        border.width: 1

                        RowLayout {
                            id: infoCardHeader
                            anchors { top: parent.top; left: parent.left; right: parent.right
                                      topMargin: 14; leftMargin: 16; rightMargin: 16 }
                            height: 36; spacing: 8
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: Qt.alpha(Theme.m3_primary, 0.12)
                                Text { anchors.centerIn: parent; text: "󰏖"; font.pixelSize: 14; color: Theme.m3_primary }
                            }
                            Text {
                                text: "معلومات الحزمة"
                                font.pixelSize: 13; font.weight: Font.Bold
                                color: Qt.alpha(Theme.m3_onSurface, 0.75)
                            }
                        }

                        Rectangle {
                            id: headerDivider
                            anchors { top: infoCardHeader.bottom; topMargin: 10
                                      left: parent.left; right: parent.right
                                      leftMargin: 16; rightMargin: 16 }
                            height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                        }

                        GridLayout {
                            id: infoGrid
                            anchors {
                                top: headerDivider.bottom; topMargin: 10
                                left: parent.left; right: parent.right
                                leftMargin: 12; rightMargin: 12
                            }
                            columns: 2; columnSpacing: 8; rowSpacing: 6

                            Repeater {
                                model: [
                                    { label: "الإصدار",        value: sheet.appVersion,     icon: "󰏫" },
                                    { label: "الحجم",          value: sheet.appSize,        icon: "󰉋" },
                                    { label: "تاريخ التثبيت", value: sheet.appInstallDate, icon: "󰃭" },
                                    { label: "الترخيص",       value: sheet.appLicense,     icon: "󰿃" },
                                    { label: "الملفات",       value: sheet.appFiles !== "—" && sheet.appFiles !== "جارٍ التحميل..." ? sheet.appFiles + " ملف" : sheet.appFiles, icon: "󰈔" },
                                ]
                                delegate: Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: infoItemCol.implicitHeight + 20
                                    radius: 16
                                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                                    visible: (modelData.value ?? "") !== "" && modelData.value !== "جارٍ التحميل..."

                                    ColumnLayout {
                                        id: infoItemCol
                                        anchors { fill: parent; margins: 12 }
                                        spacing: 4
                                        RowLayout { spacing: 6
                                            Text { text: modelData.icon; font.pixelSize: 13; color: Qt.alpha(Theme.m3_primary, 0.75) }
                                            Text { text: modelData.label; font.pixelSize: 11; color: Qt.alpha(Theme.m3_onSurface, 0.5) }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.value ?? ""
                                            font.pixelSize: 13; font.weight: Font.Medium
                                            color: Theme.m3_onSurface
                                            wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: depsSummaryCol.implicitHeight + 20
                                radius: 16
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                                visible: sheet.appDeps !== "" && sheet.appDeps !== "جارٍ التحميل..."

                                ColumnLayout {
                                    id: depsSummaryCol
                                    anchors { fill: parent; margins: 12 }
                                    spacing: 4
                                    RowLayout { spacing: 6
                                        Text { text: "󰡴"; font.pixelSize: 13; color: Qt.alpha(Theme.m3_primary, 0.75) }
                                        Text { text: "التبعيات"; font.pixelSize: 11; color: Qt.alpha(Theme.m3_onSurface, 0.5) }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: sheet.appDeps !== "—" ? sheet.appDeps + " حزمة" : "—"
                                        font.pixelSize: 13; font.weight: Font.Medium
                                        color: Theme.m3_onSurface; wrapMode: Text.WrapAnywhere
                                    }
                                }
                            }

                            Repeater {
                                model: [
                                    { label: "الحزمة", value: sheet.pkgName,    icon: "󰏖", mono: true },
                                    { label: "الأمر",  value: sheet.cachedExec, icon: "󰆍", mono: true },
                                ]
                                delegate: Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: cmdItemCol.implicitHeight + 20
                                    radius: 16
                                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                                    visible: (modelData.value ?? "") !== ""

                                    ColumnLayout {
                                        id: cmdItemCol
                                        anchors { fill: parent; margins: 12 }
                                        spacing: 4
                                        RowLayout { spacing: 6
                                            Text { text: modelData.icon; font.pixelSize: 13; color: Qt.alpha(Theme.m3_primary, 0.75) }
                                            Text { text: modelData.label; font.pixelSize: 11; color: Qt.alpha(Theme.m3_onSurface, 0.5) }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.value ?? ""
                                            font.pixelSize: 12
                                            font.family: modelData.mono ? "monospace" : undefined
                                            color: Theme.m3_onSurface
                                            wrapMode: Text.WrapAnywhere; maximumLineCount: 3; elide: Text.ElideRight
                                        }
                                    }
                                }
                            }

                            // ── بطاقة التبعيات القابلة للتوسع ──
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: depsToggleCol.implicitHeight + 20
                                radius: 16
                                color: depsToggleM.containsMouse
                                    ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
                                    : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                                visible: sheet.depsList.length > 0
                                Behavior on color { ColorAnimation { duration: 150 } }

                                ColumnLayout {
                                    id: depsToggleCol
                                    anchors { fill: parent; margins: 12 }
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 6
                                        Text { text: "󰅃"; font.pixelSize: 13; color: Qt.alpha(Theme.m3_primary, 0.75) }
                                        Text { text: "التبعيات"; font.pixelSize: 11; color: Qt.alpha(Theme.m3_onSurface, 0.5) }
                                        Item { Layout.fillWidth: true }
                                        Rectangle {
                                            height: 22; radius: 11
                                            width: depsToggleCountRow.implicitWidth + 14
                                            color: Qt.alpha(Theme.m3_primaryContainer, sheet.depsExpanded ? 0.9 : 0.65)
                                            border.color: Qt.alpha(Theme.m3_primary, 0.18); border.width: 1
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                            RowLayout {
                                                id: depsToggleCountRow
                                                anchors.centerIn: parent; spacing: 4
                                                Text {
                                                    text: sheet.appDeps !== "—" ? sheet.appDeps + " حزمة" : (sheet.depsList.length + " حزمة")
                                                    font.pixelSize: 10; font.weight: Font.DemiBold
                                                    color: Theme.m3_onPrimaryContainer
                                                }
                                                Text {
                                                    text: sheet.depsExpanded ? "󰅃" : "󰅀"
                                                    font.pixelSize: 11; color: Theme.m3_onPrimaryContainer
                                                }
                                            }
                                        }
                                    }
                                }
                                MouseArea {
                                    id: depsToggleM; anchors.fill: parent
                                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: sheet.depsExpanded = !sheet.depsExpanded
                                }
                            }

                            Rectangle {
                                Layout.columnSpan: 2; Layout.fillWidth: true
                                implicitHeight: sheet.depsExpanded ? depsExpandCol.implicitHeight + 20 : 0
                                radius: 16
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                                visible: sheet.depsList.length > 0
                                clip: true
                                opacity: sheet.depsExpanded ? 1 : 0
                                Behavior on implicitHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                Behavior on opacity        { NumberAnimation { duration: 180 } }

                                ColumnLayout {
                                    id: depsExpandCol
                                    anchors { fill: parent; margins: 12 }
                                    spacing: 6

                                    Rectangle {
                                        Layout.fillWidth: true; height: 1
                                        color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                                        visible: sheet.depsExpanded
                                    }

                                    Flow {
                                        id: depsFlow; Layout.fillWidth: true
                                        spacing: 6; visible: sheet.depsExpanded
                                        Repeater {
                                            model: sheet.depsList
                                            delegate: Rectangle {
                                                height: 28; radius: 14
                                                width: depChipRow.implicitWidth + 18
                                                color: depChipM.containsMouse
                                                    ? Qt.alpha(Theme.m3_primaryContainer, 0.95)
                                                    : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                                border.color: depChipM.containsMouse
                                                    ? Qt.alpha(Theme.m3_primary, 0.35)
                                                    : Qt.alpha(Theme.m3_outlineVariant, 0.30)
                                                border.width: 1
                                                Behavior on color        { ColorAnimation { duration: 140 } }
                                                Behavior on border.color { ColorAnimation { duration: 140 } }
                                                scale: depChipM.pressed ? 0.88 : 1.0
                                                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                                                RowLayout {
                                                    id: depChipRow; anchors.centerIn: parent; spacing: 5
                                                    Text {
                                                        text: "󰏖"; font.pixelSize: 11
                                                        color: depChipM.containsMouse ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurfaceVariant, 0.50)
                                                        Behavior on color { ColorAnimation { duration: 140 } }
                                                    }
                                                    Text {
                                                        text: modelData; font.pixelSize: 11; font.weight: Font.Medium
                                                        font.family: "monospace"
                                                        color: depChipM.containsMouse ? Theme.m3_onPrimaryContainer : Qt.alpha(Theme.m3_onSurface, 0.85)
                                                        Behavior on color { ColorAnimation { duration: 140 } }
                                                    }
                                                }
                                                MouseArea {
                                                    id: depChipM; anchors.fill: parent
                                                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked:      pkgDetailsSheet.openForPackage(modelData)
                                                    onPressAndHold: sheet.copyToClipboard(modelData)
                                                    ToolTip.visible: containsMouse
                                                    ToolTip.delay:   500
                                                    ToolTip.text:    "نقر: فتح صفحة الحزمة  |  ضغط مطوّل: نسخ"
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── Uninstall Button ──────────────────
                    Rectangle {
                        Layout.fillWidth: true; height: 52; radius: 26
                        visible: sheet.pkgName !== ""
                            && sheet.appVersion !== "جارٍ التحميل..."
                            && !sheet.systemPkgs.includes(sheet.pkgName)
                            && sheet.app !== null
                        color: uninstM.containsMouse ? Qt.alpha(Theme.m3_errorContainer, 1.0) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.7)
                        border.color: Qt.alpha(Theme.m3_error, uninstM.containsMouse ? 0 : 0.2); border.width: 1
                        Behavior on color { ColorAnimation { duration: 160 } }
                        scale: uninstM.pressed ? 0.97 : 1.0
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        RowLayout { anchors.centerIn: parent; spacing: 10
                            Text { text: "󰆴"; font.pixelSize: 18; color: uninstM.containsMouse ? Theme.m3_onErrorContainer : Qt.alpha(Theme.m3_error, 0.8) }
                            Text { text: "إلغاء التثبيت"; font.pixelSize: 14; font.weight: Font.Bold; color: uninstM.containsMouse ? Theme.m3_onErrorContainer : Qt.alpha(Theme.m3_error, 0.8) }
                        }
                        MouseArea { id: uninstM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (!sheet.systemPkgs.includes(sheet.pkgName)) confirmDialog.visible = true } }
                    }

                    Item { Layout.preferredHeight: 12 }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // Confirm Dialog
    // ══════════════════════════════════════════════════════
    Rectangle {
        id: confirmDialog
        anchors.centerIn: parent
        width: Math.min(sheet.width - 48, 340); height: confirmCol.implicitHeight + 48
        radius: 32; color: Theme.m3_surfaceContainerHighest
        visible: false; z: 120
        scale: visible ? 1.0 : 0.84; opacity: visible ? 1.0 : 0.0
        Behavior on scale   { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0,0,0,0.45); shadowBlur: 1.6; shadowVerticalOffset: 12 }

        ColumnLayout {
            id: confirmCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 28 }
            spacing: 20

            Rectangle {
                Layout.alignment: Qt.AlignHCenter; width: 68; height: 68; radius: 34
                color: Qt.alpha(Theme.m3_errorContainer, 0.85)
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.alpha(Theme.m3_error, 0.3); shadowBlur: 0.8; shadowVerticalOffset: 4 }
                Text { anchors.centerIn: parent; text: "󰆴"; font.pixelSize: 34; color: Theme.m3_onErrorContainer }
            }

            ColumnLayout { Layout.fillWidth: true; spacing: 8
                Text { Layout.fillWidth: true; text: "إلغاء التثبيت؟"; font.pixelSize: 22; font.weight: Font.ExtraBold; color: Theme.m3_onSurface; horizontalAlignment: Text.AlignHCenter }
                Text { Layout.fillWidth: true; text: "هل أنت متأكد من رغبتك في إزالة\n\"" + sheet.cachedName + "\" نهائياً؟"
                    font.pixelSize: 14; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.85); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.4 }
            }

            Rectangle {
                Layout.fillWidth: true; height: 36; radius: 18
                color: Qt.alpha(Theme.m3_errorContainer, 0.38)
                visible: sheet.pkgName !== "" && sheet.pkgName !== "flatpak"
                Text { anchors.centerIn: parent; text: sheet.pkgName; font.pixelSize: 12; color: Theme.m3_error; font.family: "monospace" }
            }

            RowLayout { Layout.fillWidth: true; spacing: 12
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 24
                    color: cancelBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
                    border.color: Qt.alpha(Theme.m3_outline, 0.6); border.width: 1
                    Behavior on color { ColorAnimation { duration: 150 } }
                    scale: cancelBtn.pressed ? 0.95 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Text { anchors.centerIn: parent; text: "إلغاء"; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.m3_onSurface }
                    MouseArea { id: cancelBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: confirmDialog.visible = false }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 24
                    color: confirmBtn.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                    Behavior on color { ColorAnimation { duration: 150 } }
                    scale: confirmBtn.pressed ? 0.95 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Text { anchors.centerIn: parent; text: "تأكيد الحذف"; font.pixelSize: 14; font.weight: Font.Bold
                        color: confirmBtn.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                    MouseArea { id: confirmBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { confirmDialog.visible = false; sheet.isForceOpen = true
                            sheet.uninstallState = "running"; sheet.uninstallLog = ""; uninstallProc.running = true } }
                }
            }
            Item { Layout.preferredHeight: 4 }
        }
    }

    // ══════════════════════════════════════════════════════
    // Uninstall Panel
    // ══════════════════════════════════════════════════════
    Rectangle {
        id: uninstallPanel
        anchors.centerIn: parent
        width: Math.min(sheet.width - 32, 460); height: panelCol.implicitHeight + 52
        radius: 32; color: Theme.m3_surfaceContainerHighest; z: 130
        visible: sheet.uninstallState !== "idle"
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.2); border.width: 1
        scale: visible ? 1.0 : 0.86; opacity: visible ? 1.0 : 0.0
        Behavior on scale   { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        Behavior on opacity { NumberAnimation { duration: 240 } }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0,0,0,0.48); shadowBlur: 1.6; shadowVerticalOffset: 14 }

        ColumnLayout {
            id: panelCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 28 }
            spacing: 18

            RowLayout { Layout.fillWidth: true; spacing: 16
                Rectangle {
                    width: 54; height: 54; radius: 27
                    color: sheet.uninstallState === "success" ? Qt.alpha(Theme.m3_primaryContainer, 0.9)
                        : sheet.uninstallState === "error"   ? Qt.alpha(Theme.m3_errorContainer, 0.9)
                        : Qt.alpha(Theme.m3_secondaryContainer, 0.9)
                    Behavior on color { ColorAnimation { duration: 350 } }
                    RotationAnimator { target: statusIcon; from: 0; to: 360; duration: 900
                        loops: Animation.Infinite; running: sheet.uninstallState === "running" }
                    Text {
                        id: statusIcon; anchors.centerIn: parent; font.pixelSize: 25
                        text: sheet.uninstallState === "success" ? "󰄬" : sheet.uninstallState === "error" ? "󰅙" : "󰑐"
                        color: sheet.uninstallState === "success" ? Theme.m3_onPrimaryContainer
                            : sheet.uninstallState === "error" ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                }
                ColumnLayout { Layout.fillWidth: true; spacing: 5
                    Text {
                        Layout.fillWidth: true
                        text: sheet.uninstallState === "success" ? "اكتمل إلغاء التثبيت"
                            : sheet.uninstallState === "error" ? "فشل إلغاء التثبيت" : "جارٍ إلغاء التثبيت..."
                        font.pixelSize: 17; font.weight: Font.ExtraBold
                        color: sheet.uninstallState === "success" ? Theme.m3_primary
                            : sheet.uninstallState === "error" ? Theme.m3_error : Theme.m3_onSurface
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                    Text { Layout.fillWidth: true; text: sheet.cachedName; font.pixelSize: 13; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.75); elide: Text.ElideRight }
                }
            }

            Rectangle {
                Layout.fillWidth: true; height: 6; radius: 3
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                visible: sheet.uninstallState === "running"; clip: true
                Rectangle {
                    id: progressBar; height: parent.height; radius: 3; width: parent.width * 0.42
                    color: Theme.m3_primary
                    SequentialAnimation on x {
                        loops: Animation.Infinite; running: sheet.uninstallState === "running"
                        NumberAnimation { from: -progressBar.width; to: progressBar.parent.width; duration: 1100; easing.type: Easing.InOutCubic }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true; height: 156; radius: 16
                color: Qt.rgba(0,0,0,0.28)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.18); border.width: 1; clip: true
                ListView {
                    id: logView; anchors { fill: parent; margins: 14 }
                    model: sheet.uninstallLog.trim() === "" ? [] : sheet.uninstallLog.trim().split("\n")
                    clip: true; spacing: 3
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    onCountChanged: positionViewAtEnd()
                    delegate: Text {
                        required property string modelData
                        width: logView.width; text: modelData
                        font.pixelSize: 11; font.family: "monospace"; wrapMode: Text.WrapAnywhere
                        color: modelData.startsWith("⚠") || modelData.toLowerCase().includes("error")
                            ? Theme.m3_error : Qt.alpha(Theme.m3_onSurface, 0.82)
                    }
                    Item {
                        anchors.centerIn: parent
                        visible: sheet.uninstallLog.trim() === ""
                        ColumnLayout { anchors.centerIn: parent; spacing: 8
                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰔟"; font.pixelSize: 28; color: Qt.alpha(Theme.m3_onSurface, 0.2) }
                            Text { text: "في انتظار المخرجات..."; font.pixelSize: 12; color: Qt.alpha(Theme.m3_onSurface, 0.3) }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 12
                visible: sheet.uninstallState === "success" || sheet.uninstallState === "error"
                opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 300 } }

                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 24
                    visible: sheet.uninstallState === "error"
                    color: retryM.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    scale: retryM.pressed ? 0.95 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    RowLayout { anchors.centerIn: parent; spacing: 8
                        Text { text: "󰑐"; font.pixelSize: 16; color: Theme.m3_onSecondaryContainer }
                        Text { text: "إعادة المحاولة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSecondaryContainer }
                    }
                    MouseArea { id: retryM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { sheet.uninstallState = "running"; sheet.uninstallLog = ""; uninstallProc.running = false; retryTimer.start() } }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 24
                    color: sheet.uninstallState === "success"
                        ? (doneM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                        : (doneM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8))
                    Behavior on color { ColorAnimation { duration: 150 } }
                    scale: doneM.pressed ? 0.95 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    RowLayout { anchors.centerIn: parent; spacing: 8
                        Text {
                            text: sheet.uninstallState === "success" ? "󰄬" : "󰅖"; font.pixelSize: 16
                            color: sheet.uninstallState === "success"
                                ? (doneM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                : Theme.m3_onSurface
                        }
                        Text {
                            text: sheet.uninstallState === "success" ? "تم" : "إغلاق"; font.pixelSize: 13; font.weight: Font.Bold
                            color: sheet.uninstallState === "success"
                                ? (doneM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                : Theme.m3_onSurface
                        }
                    }
                    MouseArea { id: doneM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            sheet.isForceOpen = false
                            if (sheet.uninstallState === "success") { sheet.uninstallState = "idle"; sheet.close() }
                            else { sheet.uninstallState = "idle" }
                        }
                    }
                }
            }
            Item { Layout.preferredHeight: 4 }
        }
    }

    PackageDetailsSheet {
        id: pkgDetailsSheet
        anchors.fill: parent
        onClose: {}
    }

    AppPermissionsSheet {
        id: permsSheet
        appName:    sheet.cachedName
        appId:      sheet.cachedId
        execString: sheet.cachedExec
        onClosed:   {}
    }

    // ══════════════════════════════════════════════════════
    // Snackbar
    // ══════════════════════════════════════════════════════
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 28
        width: snackLabel.implicitWidth + 52; height: 46; radius: 23
        color: Theme.m3_inverseSurface; z: 9999
        opacity: sheet.snackbarVisible ? 1.0 : 0.0
        transform: Translate { y: sheet.snackbarVisible ? 0 : 16 }
        Behavior on opacity   { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
        Behavior on transform { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
        layer.enabled: sheet.snackbarVisible
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0,0,0,0.3); shadowBlur: 0.8; shadowVerticalOffset: 4 }
        RowLayout { anchors.centerIn: parent; spacing: 8
            Text { text: "󰆏"; font.pixelSize: 14; color: Theme.m3_inverseOnSurface }
            Text { id: snackLabel; text: sheet.snackbarText; font.pixelSize: 13; color: Theme.m3_inverseOnSurface }
        }
    }
}