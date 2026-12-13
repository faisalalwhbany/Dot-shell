// AppDetailSheetFullSc.qml — M3 Expressive
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.modules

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
    property bool   isFlatpakApp:   false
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

    property bool _contentEverOpened:    false
    property bool _uninstallFlowRequested: false

    readonly property var systemPkgs: [
        "bash","sh","zsh","dash","base","base-devel",
        "systemd","pacman","glibc","linux","linux-firmware",
        "coreutils","util-linux","shadow","pam"
    ]

    signal close()
    signal launchRequested(var app)

    anchors.fill: parent
    z: 99
    visible: opacity > 0.01
    opacity: (sheet.app !== null || sheet.isForceOpen) ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    readonly property bool isOpen: sheet.app !== null || sheet.isForceOpen

    onIsOpenChanged: if (sheet.isOpen && !sheet._contentEverOpened) sheet._contentEverOpened = true

    Keys.onEscapePressed: if (sheet.uninstallState === "idle") { sheet.isForceOpen = false; sheet.close() }
    Keys.onBackPressed:   if (sheet.uninstallState === "idle") { sheet.isForceOpen = false; sheet.close() }
    focus: sheet.isOpen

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

    function launchApp(app) {
        if (!app) return
        sheet.launchRequested(app)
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
        sheet.isFlatpakApp = isFlatpak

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

        sheet.isFlatpakApp = false
        const rawArgs = execStr.trim().split(/\s+/)
        let exec = rawArgs[0] || ""
        const shells = ["sh","bash","zsh","/bin/sh","/bin/bash","/usr/bin/sh","/usr/bin/bash"]
        if (shells.includes(exec) && rawArgs.includes("-c") && rawArgs.length > 2)
            exec = rawArgs[rawArgs.indexOf("-c") + 1].replace(/['"]/g,"").split(/\s+/)[0]
        exec = exec.replace(/%[a-zA-Z]/g,"").trim()

        currentCommand = ["/bin/sh", "-c",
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
                        sheet.depsList = (raw && raw !== "—") ? raw.split("|").map(s => s.trim()).filter(s => s.length > 0) : []
                    }
                    if (line.startsWith("DEPS:")) {
                        const raw = line.substring(5).trim()
                        if (raw && raw !== "—") {
                            const parts = raw.split(/[,|]/).map(s => s.trim()).filter(s => s.length > 0)
                            sheet.depsList = parts
                            sheet.appDeps  = String(parts.length)
                        } else { sheet.appDeps = "—" }
                    }
                    if (line.startsWith("FILES:"))      sheet.appFiles       = line.substring(6).trim()  || "—"
                    if (line.startsWith("LIC:"))        sheet.appLicense     = line.substring(4).trim()  || "—"
                }
            }
        }
    }

    Process {
        id: uninstallProc
        command: sheet.isFlatpakApp
            ? ["flatpak","uninstall","--delete-data","-y",sheet.pkgName]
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
        property string target: "/usr/bin"
        command: ["/bin/sh", "-c", "nautilus --no-desktop \"" + target + "\" &"]
    }
    Timer { id: openDirTimer; interval: 50; repeat: false; onTriggered: openDirProc.running = true }

    Process {
        id: findPathProc
        property string execName: ""
        command: ["/bin/sh", "-c", "which \"" + execName + "\" 2>/dev/null | xargs -I{} readlink -f {} 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const fullPath = this.text.trim()
                openDirProc.target = (fullPath !== "" ? fullPath : "/usr/bin")
                openDirTimer.start()
            }
        }
    }
    Timer { id: findPathTimer; interval: 50; repeat: false; onTriggered: findPathProc.running = true }

    function openDir(dir) {
        openDirProc.target = dir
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
            openDirProc.target = "/usr/bin"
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
        const pkgId = !sheet.isFlatpakApp && sheet.pkgName !== ""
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

    function openPackageDetails(pkgName) {
        pkgDetailsLoader.active = true
        pkgDetailsLoader.item.openForPackage(pkgName)
    }
    function openPermissionsSheet() {
        permsLoader.active = true
        permsLoader.item.open()
    }
    function requestUninstallFlow() {
        sheet._uninstallFlowRequested = true
        confirmDialogLoader.item.visible = true
    }

    // ══════════════════════════════════════════════════════
    // 1) الصفحة الكاملة — Spring Bounce Expressive
    // ══════════════════════════════════════════════════════
    Rectangle {
        id: page
        anchors.fill: parent
        color: Theme.m3_surface
        radius: 24
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        scale: 0.88

        layer.enabled: sheet.isOpen
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowColor:          Qt.rgba(0, 0, 0, 0.28)
            shadowBlur:           1.8
            shadowVerticalOffset: 10
        }

        states: [
            State {
                name: "open"
                when: sheet.isOpen
                PropertyChanges { target: page; scale: 1.0; opacity: 1.0 }
            },
            State {
                name: "closed"
                when: !sheet.isOpen
                PropertyChanges { target: page; scale: 0.88; opacity: 0.0 }
            }
        ]

        transitions: [
            Transition {
                from: "closed"; to: "open"
                ParallelAnimation {
                    NumberAnimation { target: page; property: "scale"; duration: 480; easing.type: Easing.OutBack; easing.overshoot: 1.18 }
                    NumberAnimation { target: page; property: "opacity"; duration: 260; easing.type: Easing.OutCubic }
                }
            },
            Transition {
                from: "open"; to: "closed"
                ParallelAnimation {
                    NumberAnimation { target: page; property: "scale"; duration: 280; easing.type: Easing.InCubic }
                    NumberAnimation { target: page; property: "opacity"; duration: 220; easing.type: Easing.InCubic }
                }
            }
        ]

        // ── طبقة التعتيم أثناء الإلغاء ──
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Qt.alpha(Theme.m3_scrim, 0.5)
            opacity: sheet.uninstallState !== "idle" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            z: 5
        }

        Loader {
            id: mainContentLoader
            anchors.fill: parent
            active: sheet._contentEverOpened
            asynchronous: false
            sourceComponent: mainContentComponent
        }
    }

    Component {
        id: mainContentComponent

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── شريط علوي تعبيري مع زر رجوع وشارة النوع ──
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.topMargin: 12
                spacing: 14

                Rectangle {
                    width: 46; height: 46
                    radius: backM.pressed ? 14 : 23
                    color: backM.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1
                    scale: backM.pressed ? 0.88 : 1.0

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "arrow_back"
                        size: 22
                        color: Theme.m3_onSurface
                    }

                    MouseArea {
                        id: backM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: sheet.uninstallState === "idle"
                        onClicked: { sheet.isForceOpen = false; sheet.close() }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: sheet.cachedName
                    font.pixelSize: 22
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                    elide: Text.ElideRight
                }

                // شارة مصدر الحزمة (Flatpak / Arch Package)
                Rectangle {
                    visible: sheet.pkgName !== ""
                    height: 30
                    implicitWidth: pkgTypeRow.implicitWidth + 20
                    radius: 15
                    color: sheet.isFlatpakApp ? Theme.m3_tertiaryContainer : Theme.m3_secondaryContainer
                    border.color: Qt.alpha(sheet.isFlatpakApp ? Theme.m3_tertiary : Theme.m3_secondary, 0.3)
                    border.width: 1

                    RowLayout {
                        id: pkgTypeRow
                        anchors.centerIn: parent
                        spacing: 6
                        MaterialSymbol {
                            icon: sheet.isFlatpakApp ? "layers" : "deployed_code"
                            size: 15
                            filled: true
                            color: sheet.isFlatpakApp ? Theme.m3_onTertiaryContainer : Theme.m3_onSecondaryContainer
                        }
                        Text {
                            text: sheet.isFlatpakApp ? "Flatpak" : "Arch Pkg"
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: sheet.isFlatpakApp ? Theme.m3_onTertiaryContainer : Theme.m3_onSecondaryContainer
                        }
                    }
                }
            }

            // ── Scrollable Content ──
            Flickable {
                id: contentFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: mainCol.implicitHeight + 48
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: sheet.uninstallState === "idle"

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 5
                    contentItem: Rectangle {
                        radius: 2.5
                        color: Qt.alpha(Theme.m3_primary, 0.35)
                    }
                }

                ColumnLayout {
                    id: mainCol
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
                    spacing: 20

                    // ── Hero Header Card ──
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: headerRow.implicitHeight + 44
                        radius: 32
                        color: Theme.m3_surfaceContainerHigh
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.32)
                        border.width: 1

                        // لمعة علوية خفيفة بأسلوب M3 Expressive
                        Rectangle {
                            width: parent.width * 0.7
                            height: 1
                            anchors.top: parent.top
                            anchors.topMargin: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: Qt.alpha("white", 0.14)
                        }

                        RowLayout {
                            id: headerRow
                            anchors { fill: parent; margins: 22 }
                            spacing: 22

                            // حاوية أيقونة التطبيق الكبيرة التفاعلية
                            Item {
                                width: 92; height: 92
                                scale: iconMouse.pressed ? 0.90 : (iconMouse.containsMouse ? 1.08 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

                                AdaptiveIcon {
                                    id: adaptiveIcon
                                    anchors.fill: parent
                                    size: 92
                                    showBackground: true
                                    iconScaleFactor: 0.68
                                    iconItem: imgHead
                                }

                                Image {
                                    id: imgHead
                                    visible: false
                                    source: Quickshell.iconPath(sheet.cachedIcon, "application-x-executable")
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    asynchronous: true
                                    onStatusChanged: if (status === Image.Error)
                                        source = Quickshell.iconPath("application-x-executable", "")
                                }

                                MouseArea {
                                    id: iconMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: sheet.cachedName
                                    font.pixelSize: 28
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: sheet.cachedGeneric
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                    visible: sheet.cachedGeneric !== ""
                                    elide: Text.ElideRight
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Layout.topMargin: 2

                                    // شارة الإصدار
                                    Rectangle {
                                        height: 30; radius: 15
                                        width: vtRow.implicitWidth + 22
                                        color: Theme.m3_primaryContainer
                                        border.color: Qt.alpha(Theme.m3_primary, 0.25)
                                        border.width: 1
                                        RowLayout {
                                            id: vtRow
                                            anchors.centerIn: parent
                                            spacing: 6
                                            MaterialSymbol { icon: "sell"; size: 14; filled: true; color: Theme.m3_onPrimaryContainer }
                                            Text { text: sheet.appVersion; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                        }
                                    }

                                    // شارة الحجم
                                    Rectangle {
                                        height: 30; radius: 15
                                        width: stRow.implicitWidth + 22
                                        color: Theme.m3_secondaryContainer
                                        border.color: Qt.alpha(Theme.m3_secondary, 0.25)
                                        border.width: 1
                                        RowLayout {
                                            id: stRow
                                            anchors.centerIn: parent
                                            spacing: 6
                                            MaterialSymbol { icon: "hard_drive"; size: 14; filled: true; color: Theme.m3_onSecondaryContainer }
                                            Text { text: sheet.appSize; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                        }
                                    }

                                    // شارة الترخيص
                                    Rectangle {
                                        height: 30; radius: 15
                                        width: ltRow.implicitWidth + 22
                                        visible: sheet.appLicense !== "—" && sheet.appLicense !== "جارٍ التحميل..."
                                        color: Theme.m3_tertiaryContainer
                                        border.color: Qt.alpha(Theme.m3_tertiary, 0.25)
                                        border.width: 1
                                        RowLayout {
                                            id: ltRow
                                            anchors.centerIn: parent
                                            spacing: 6
                                            MaterialSymbol { icon: "verified_user"; size: 14; filled: true; color: Theme.m3_onTertiaryContainer }
                                            Text { text: sheet.appLicense; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── الوصف ──
                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        text: sheet.cachedComment
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: Theme.m3_onSurfaceVariant
                        wrapMode: Text.WordWrap
                        lineHeight: 1.5
                        visible: sheet.cachedComment !== ""
                    }

                    // ── زر التشغيل الرئيسي (Expressive Extended FAB Style) ──
                    Rectangle {
                        Layout.fillWidth: true
                        height: 60
                        radius: launchM.pressed ? 18 : 30
                        visible: sheet.app !== null
                        color: Theme.m3_primary
                        scale: launchM.pressed ? 0.96 : 1.0

                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Theme.m3_onPrimary
                            opacity: launchM.pressed ? 0.12 : (launchM.containsMouse ? 0.08 : 0)
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 12
                            MaterialSymbol { icon: "play_arrow"; size: 26; filled: true; color: Theme.m3_onPrimary }
                            Text { text: "تشغيل التطبيق"; font.pixelSize: 17; font.weight: Font.Black; color: Theme.m3_onPrimary }
                        }

                        MouseArea {
                            id: launchM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (sheet.app) sheet.launchApp(sheet.app)
                                sheet.close()
                            }
                        }
                    }

                    // ── أزرار الإجراءات السريعة (Expressive Bento Action Tiles) ──
                    GridLayout {
                        Layout.fillWidth: true
                        columns: sheet.width < 460 ? 2 : 4
                        columnSpacing: 10
                        rowSpacing: 10

                        component ActionChip: Rectangle {
                            property string chipIcon:      ""
                            property string chipLabel:     ""
                            property color  activeColor:   Theme.m3_secondaryContainer
                            property color  activeOnColor: Theme.m3_onSecondaryContainer
                            property bool   chipEnabled:   true

                            height: 78
                            radius: chipM.pressed && chipEnabled ? 16 : (chipM.containsMouse && chipEnabled ? 28 : 22)
                            color: chipM.containsMouse && chipEnabled
                                ? activeColor
                                : Theme.m3_surfaceContainerLow
                            border.color: chipM.containsMouse && chipEnabled
                                ? Qt.alpha(activeOnColor, 0.25)
                                : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1
                            scale: chipM.pressed && chipEnabled ? 0.93 : 1.0
                            opacity: chipEnabled ? 1.0 : 0.48

                            Behavior on color  { ColorAnimation  { duration: 180 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

                            signal tapped()

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 34; height: 34; radius: 12
                                    color: chipM.containsMouse && parent.parent.chipEnabled
                                           ? Qt.alpha(parent.parent.activeOnColor, 0.14)
                                           : Qt.alpha(parent.parent.activeColor, 0.55)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: chipIcon
                                        size: 20
                                        filled: chipM.containsMouse && parent.parent.parent.chipEnabled
                                        color: chipM.containsMouse && parent.parent.parent.chipEnabled
                                               ? parent.parent.parent.activeOnColor
                                               : Theme.m3_onSurface
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: chipLabel
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: chipM.containsMouse && parent.parent.chipEnabled
                                           ? parent.parent.activeOnColor
                                           : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: chipM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: parent.chipEnabled
                                onClicked: parent.tapped()
                            }
                        }

                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: "folder_open"
                            chipLabel: "المسار"
                            activeColor: Theme.m3_secondaryContainer
                            activeOnColor: Theme.m3_onSecondaryContainer
                            onTapped: sheet.openLocation(sheet.cachedExec)
                        }
                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: sheet.gnomeSoftwareAvailable ? "storefront" : "language"
                            chipLabel: sheet.gnomeSoftwareAvailable ? "المتجر" : "الويب"
                            activeColor: Theme.m3_tertiaryContainer
                            activeOnColor: Theme.m3_onTertiaryContainer
                            onTapped: sheet.openAppDetails()
                        }
                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: "content_copy"
                            chipLabel: "نسخ"
                            activeColor: Theme.m3_primaryContainer
                            activeOnColor: Theme.m3_onPrimaryContainer
                            onTapped: sheet.copyAllInfo()
                        }
                        ActionChip {
                            Layout.fillWidth: true
                            chipIcon: "shield_lock"
                            chipLabel: "الصلاحيات"
                            activeColor: Theme.m3_tertiaryContainer
                            activeOnColor: Theme.m3_onTertiaryContainer
                            onTapped: sheet.openPermissionsSheet()
                        }
                    }

                    // ── بطاقة معلومات الحزمة (M3 Expressive Segmented Grid) ──
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: infoCardHeader.height + 1 + infoGrid.implicitHeight + 56
                        radius: 32
                        color: Theme.m3_surfaceContainerLow
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        RowLayout {
                            id: infoCardHeader
                            anchors {
                                top: parent.top; left: parent.left; right: parent.right
                                topMargin: 18; leftMargin: 22; rightMargin: 22
                            }
                            height: 44
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Theme.m3_primaryContainer
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "inventory_2"
                                    size: 20
                                    filled: true
                                    color: Theme.m3_onPrimaryContainer
                                }
                            }

                            Text {
                                text: "معلومات الحزمة"
                                font.pixelSize: 16
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                                Layout.fillWidth: true
                            }
                        }

                        Rectangle {
                            id: headerDivider
                            anchors {
                                top: infoCardHeader.bottom; topMargin: 14
                                left: parent.left; right: parent.right
                                leftMargin: 22; rightMargin: 22
                            }
                            height: 1
                            color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        }

                        GridLayout {
                            id: infoGrid
                            anchors {
                                top: headerDivider.bottom; topMargin: 14
                                left: parent.left; right: parent.right
                                leftMargin: 18; rightMargin: 18
                            }
                            columns: sheet.width < 520 ? 1 : 2
                            columnSpacing: 8
                            rowSpacing: 8

                            Repeater {
                                model: [
                                    { label: "الإصدار",        value: sheet.appVersion,     icon: "sell",           visible: sheet.appVersion !== "—" && sheet.appVersion !== "جارٍ التحميل..." },
                                    { label: "الحجم",          value: sheet.appSize,        icon: "hard_drive",     visible: sheet.appSize !== "—" && sheet.appSize !== "جارٍ التحميل..." },
                                    { label: "تاريخ التثبيت", value: sheet.appInstallDate, icon: "calendar_today", visible: sheet.appInstallDate !== "—" && sheet.appInstallDate !== "جارٍ التحميل..." },
                                    { label: "الترخيص",       value: sheet.appLicense,     icon: "verified_user",  visible: sheet.appLicense !== "—" && sheet.appLicense !== "جارٍ التحميل..." },
                                    { label: "الملفات",       value: sheet.appFiles !== "—" && sheet.appFiles !== "جارٍ التحميل..." ? sheet.appFiles + " ملف" : sheet.appFiles, icon: "description", visible: sheet.appFiles !== "—" && sheet.appFiles !== "جارٍ التحميل..." },
                                    { label: "التبعيات",      value: sheet.appDeps !== "—" ? sheet.appDeps + " حزمة" : "—", icon: "account_tree", visible: sheet.appDeps !== "" && sheet.appDeps !== "جارٍ التحميل..." },
                                    { label: "الحزمة",        value: sheet.pkgName,         icon: "deployed_code",  visible: sheet.pkgName !== "", mono: true },
                                    { label: "الأمر",         value: sheet.cachedExec,      icon: "terminal",       visible: sheet.cachedExec !== "", mono: true }
                                ]
                                delegate: Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: infoItemCol.implicitHeight + 26
                                    radius: 20
                                    color: Theme.m3_surfaceContainerHigh
                                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.22)
                                    border.width: 1
                                    visible: modelData.visible

                                    ColumnLayout {
                                        id: infoItemCol
                                        anchors { fill: parent; margins: 14 }
                                        spacing: 6

                                        RowLayout {
                                            spacing: 8
                                            MaterialSymbol { icon: modelData.icon; size: 16; filled: true; color: Theme.m3_primary }
                                            Text { text: modelData.label; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.value ?? ""
                                            font.pixelSize: 13
                                            font.weight: Font.Black
                                            font.family: modelData.mono ? "JetBrainsMono Nerd Font" : undefined
                                            color: Theme.m3_onSurface
                                            wrapMode: Text.WrapAnywhere
                                            maximumLineCount: 3
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }

                            // ── بطاقة التبعيات القابلة للتوسع ──
                            Rectangle {
                                Layout.columnSpan: infoGrid.columns
                                Layout.fillWidth: true
                                implicitHeight: depsToggleCol.implicitHeight + 24
                                radius: sheet.depsExpanded ? 22 : 20
                                color: depsToggleM.containsMouse
                                    ? Theme.m3_surfaceContainerHighest
                                    : Theme.m3_surfaceContainerHigh
                                border.color: sheet.depsExpanded
                                    ? Qt.alpha(Theme.m3_primary, 0.4)
                                    : Qt.alpha(Theme.m3_outlineVariant, 0.22)
                                border.width: 1
                                visible: sheet.depsList.length > 0

                                Behavior on color        { ColorAnimation  { duration: 180 } }
                                Behavior on border.color { ColorAnimation  { duration: 180 } }

                                ColumnLayout {
                                    id: depsToggleCol
                                    anchors { fill: parent; margins: 14 }
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        MaterialSymbol { icon: "account_tree"; size: 18; filled: true; color: Theme.m3_primary }
                                        Text { text: "قائمة التبعيات الكاملة"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                                        Item { Layout.fillWidth: true }

                                        Rectangle {
                                            height: 30; radius: 15
                                            width: depsToggleCountRow.implicitWidth + 22
                                            color: sheet.depsExpanded ? Theme.m3_primary : Theme.m3_primaryContainer
                                            Behavior on color { ColorAnimation { duration: 180 } }

                                            RowLayout {
                                                id: depsToggleCountRow
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text {
                                                    text: sheet.appDeps !== "—" ? sheet.appDeps + " حزمة" : (sheet.depsList.length + " حزمة")
                                                    font.pixelSize: 12
                                                    font.weight: Font.Black
                                                    color: sheet.depsExpanded ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                                }
                                                MaterialSymbol {
                                                    icon: sheet.depsExpanded ? "expand_less" : "expand_more"
                                                    size: 16
                                                    color: sheet.depsExpanded ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                                }
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: depsToggleM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sheet.depsExpanded = !sheet.depsExpanded
                                }
                            }

                            Rectangle {
                                Layout.columnSpan: infoGrid.columns
                                Layout.fillWidth: true
                                implicitHeight: sheet.depsExpanded ? depsExpandCol.implicitHeight + 24 : 0
                                radius: 22
                                color: Theme.m3_surfaceContainerHigh
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.22)
                                border.width: sheet.depsExpanded ? 1 : 0
                                visible: sheet.depsList.length > 0
                                clip: true
                                opacity: sheet.depsExpanded ? 1 : 0

                                Behavior on implicitHeight { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
                                Behavior on opacity        { NumberAnimation { duration: 220 } }

                                ColumnLayout {
                                    id: depsExpandCol
                                    anchors { fill: parent; margins: 14 }
                                    spacing: 12

                                    Flow {
                                        id: depsFlow
                                        Layout.fillWidth: true
                                        spacing: 8
                                        visible: sheet.depsExpanded

                                        Repeater {
                                            model: sheet.depsList
                                            delegate: Rectangle {
                                                height: 34
                                                radius: depChipM.pressed ? 11 : 17
                                                width: depChipRow.implicitWidth + 22
                                                color: depChipM.containsMouse
                                                    ? Theme.m3_secondaryContainer
                                                    : Theme.m3_surfaceContainerLow
                                                border.color: depChipM.containsMouse
                                                    ? Theme.m3_secondary
                                                    : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                                border.width: 1
                                                scale: depChipM.pressed ? 0.93 : 1.0

                                                Behavior on color  { ColorAnimation  { duration: 160 } }
                                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                                Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                                RowLayout {
                                                    id: depChipRow
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    MaterialSymbol {
                                                        icon: "deployed_code"
                                                        size: 14
                                                        filled: depChipM.containsMouse
                                                        color: depChipM.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                                    }
                                                    Text {
                                                        text: modelData
                                                        font.pixelSize: 12
                                                        font.weight: Font.Bold
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        color: depChipM.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                                    }
                                                }

                                                MouseArea {
                                                    id: depChipM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked:      sheet.openPackageDetails(modelData)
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

                    // ── زر إلغاء التثبيت (Tonal Error Button) ──
                    Rectangle {
                        Layout.fillWidth: true
                        height: 60
                        radius: uninstM.pressed ? 18 : 30
                        visible: sheet.pkgName !== ""
                            && sheet.appVersion !== "جارٍ التحميل..."
                            && (sheet.isFlatpakApp || !sheet.systemPkgs.includes(sheet.pkgName))
                            && sheet.app !== null
                        color: uninstM.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                        border.color: Qt.alpha(Theme.m3_error, 0.35)
                        border.width: 1
                        scale: uninstM.pressed ? 0.96 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 12
                            MaterialSymbol {
                                icon: "delete_forever"
                                size: 22
                                filled: true
                                color: uninstM.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                            }
                            Text {
                                text: "إلغاء التثبيت"
                                font.pixelSize: 16
                                font.weight: Font.Black
                                color: uninstM.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                            }
                        }

                        MouseArea {
                            id: uninstM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (sheet.isFlatpakApp || !sheet.systemPkgs.includes(sheet.pkgName))
                                    sheet.requestUninstallFlow()
                            }
                        }
                    }

                    Item { Layout.preferredHeight: 20 }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // 2) Confirm Dialog
    // ══════════════════════════════════════════════════════
    Loader {
        id: confirmDialogLoader
        anchors.centerIn: parent
        active: sheet._uninstallFlowRequested
        asynchronous: false
        sourceComponent: confirmDialogComponent
    }

    Component {
        id: confirmDialogComponent

        Rectangle {
            id: confirmDialog
            width: Math.min(sheet.width - 48, 400)
            height: confirmCol.implicitHeight + 56
            radius: 32
            color: Theme.m3_surfaceContainerHighest
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
            border.width: 1
            visible: false
            z: 120

            scale: visible ? 1.0 : 0.85
            opacity: visible ? 1.0 : 0.0
            Behavior on scale   { NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }
            Behavior on opacity { NumberAnimation { duration: 220 } }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Qt.rgba(0, 0, 0, 0.32)
                shadowBlur: 2.0
                shadowVerticalOffset: 14
            }

            ColumnLayout {
                id: confirmCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 28 }
                spacing: 20

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 72; height: 72; radius: 26
                    color: Theme.m3_errorContainer
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "delete_forever"
                        size: 36
                        filled: true
                        color: Theme.m3_onErrorContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        Layout.fillWidth: true
                        text: "إلغاء التثبيت؟"
                        font.pixelSize: 22
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                        horizontalAlignment: Text.AlignHCenter
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "هل أنت متأكد من رغبتك في إزالة\n\"" + sheet.cachedName + "\" نهائياً؟"
                        font.pixelSize: 14
                        color: Theme.m3_onSurfaceVariant
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        lineHeight: 1.4
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: Theme.m3_surfaceContainer
                    visible: sheet.pkgName !== ""
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: sheet.pkgName
                        font.pixelSize: 13
                        color: Theme.m3_error
                        font.family: "JetBrainsMono Nerd Font"
                        font.weight: Font.Bold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        height: 52
                        radius: cancelBtn.pressed ? 16 : 26
                        color: "transparent"
                        border.color: Theme.m3_outline
                        border.width: 1
                        scale: cancelBtn.pressed ? 0.95 : 1.0

                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Theme.m3_onSurface
                            opacity: cancelBtn.containsMouse ? 0.08 : 0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "إلغاء"
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                        }

                        MouseArea {
                            id: cancelBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: confirmDialog.visible = false
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 52
                        radius: confirmBtn.pressed ? 16 : 26
                        color: confirmBtn.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                        scale: confirmBtn.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: "تأكيد الحذف"
                            font.pixelSize: 15
                            font.weight: Font.Black
                            color: confirmBtn.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                        }

                        MouseArea {
                            id: confirmBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                confirmDialog.visible = false
                                sheet.isForceOpen = true
                                sheet.uninstallState = "running"
                                sheet.uninstallLog = ""
                                uninstallProc.running = true
                            }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // 3) Uninstall Panel
    // ══════════════════════════════════════════════════════
    Loader {
        id: uninstallPanelLoader
        anchors.centerIn: parent
        active: sheet._uninstallFlowRequested
        asynchronous: false
        sourceComponent: uninstallPanelComponent
    }

    Component {
        id: uninstallPanelComponent

        Rectangle {
            id: uninstallPanel
            width: Math.min(sheet.width - 32, 500)
            height: panelCol.implicitHeight + 56
            radius: 32
            color: Theme.m3_surfaceContainerHighest
            z: 130
            visible: sheet.uninstallState !== "idle"
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.32)
            border.width: 1

            scale: visible ? 1.0 : 0.88
            opacity: visible ? 1.0 : 0.0
            Behavior on scale   { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }
            Behavior on opacity { NumberAnimation { duration: 240 } }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Qt.rgba(0, 0, 0, 0.32)
                shadowBlur: 2.0
                shadowVerticalOffset: 16
            }

            ColumnLayout {
                id: panelCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 28 }
                spacing: 20

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Rectangle {
                        width: 58; height: 58; radius: 22
                        color: sheet.uninstallState === "success" ? Theme.m3_primaryContainer
                            : sheet.uninstallState === "error"   ? Theme.m3_errorContainer
                            : Theme.m3_secondaryContainer
                        Behavior on color { ColorAnimation { duration: 320 } }

                        RotationAnimator {
                            target: statusIcon
                            from: 0; to: 360; duration: 900
                            loops: Animation.Infinite
                            running: sheet.uninstallState === "running"
                        }

                        MaterialSymbol {
                            id: statusIcon
                            anchors.centerIn: parent
                            size: 28
                            filled: true
                            icon: sheet.uninstallState === "success" ? "check_circle"
                                : sheet.uninstallState === "error"   ? "error"
                                : "sync"
                            color: sheet.uninstallState === "success" ? Theme.m3_onPrimaryContainer
                                : sheet.uninstallState === "error"   ? Theme.m3_onErrorContainer
                                : Theme.m3_onSecondaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            Layout.fillWidth: true
                            text: sheet.uninstallState === "success" ? "اكتمل إلغاء التثبيت"
                                : sheet.uninstallState === "error"   ? "فشل إلغاء التثبيت"
                                : "جارٍ إلغاء التثبيت..."
                            font.pixelSize: 19
                            font.weight: Font.Black
                            color: sheet.uninstallState === "success" ? Theme.m3_primary
                                : sheet.uninstallState === "error"   ? Theme.m3_error
                                : Theme.m3_onSurface
                        }
                        Text {
                            Layout.fillWidth: true
                            text: sheet.cachedName
                            font.pixelSize: 14
                            color: Theme.m3_onSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 6
                    radius: 3
                    color: Theme.m3_surfaceContainerLow
                    visible: sheet.uninstallState === "running"
                    clip: true

                    Rectangle {
                        id: progressBar
                        height: parent.height
                        radius: 3
                        width: parent.width * 0.42
                        color: Theme.m3_primary
                        SequentialAnimation on x {
                            loops: Animation.Infinite
                            running: sheet.uninstallState === "running"
                            NumberAnimation { from: -progressBar.width; to: progressBar.parent.width; duration: 1100; easing.type: Easing.InOutCubic }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 170
                    radius: 22
                    color: Theme.m3_surfaceContainerLow
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1
                    clip: true

                    ListView {
                        id: logView
                        anchors { fill: parent; margins: 14 }
                        model: sheet.uninstallLog.trim() === "" ? [] : sheet.uninstallLog.trim().split("\n")
                        clip: true
                        spacing: 6
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                        onCountChanged: positionViewAtEnd()
                        delegate: Text {
                            required property string modelData
                            width: logView.width
                            text: modelData
                            font.pixelSize: 12
                            font.family: "JetBrainsMono Nerd Font"
                            wrapMode: Text.WrapAnywhere
                            color: modelData.startsWith("⚠") || modelData.toLowerCase().includes("error")
                                ? Theme.m3_error : Theme.m3_onSurface
                        }
                        Item {
                            anchors.centerIn: parent
                            visible: sheet.uninstallLog.trim() === ""
                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 10
                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignHCenter
                                    icon: "hourglass_empty"
                                    size: 32
                                    color: Theme.m3_onSurfaceVariant
                                }
                                Text {
                                    text: "في انتظار المخرجات..."
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: sheet.uninstallState === "success" || sheet.uninstallState === "error"
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 52
                        radius: retryM.pressed ? 16 : 26
                        visible: sheet.uninstallState === "error"
                        color: retryM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                        scale: retryM.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 10
                            MaterialSymbol {
                                icon: "refresh"
                                size: 20
                                color: retryM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                            }
                            Text {
                                text: "إعادة المحاولة"
                                font.pixelSize: 15
                                font.weight: Font.Black
                                color: retryM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                            }
                        }

                        MouseArea {
                            id: retryM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                sheet.uninstallState = "running"
                                sheet.uninstallLog = ""
                                uninstallProc.running = false
                                retryTimer.start()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 52
                        radius: doneM.pressed ? 16 : 26
                        color: sheet.uninstallState === "success"
                            ? (doneM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                            : (doneM.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)
                        border.color: sheet.uninstallState !== "success" ? Theme.m3_outline : "transparent"
                        border.width: sheet.uninstallState !== "success" ? 1 : 0
                        scale: doneM.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 10
                            MaterialSymbol {
                                icon: sheet.uninstallState === "success" ? "check" : "close"
                                size: 20
                                color: sheet.uninstallState === "success"
                                    ? (doneM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                    : Theme.m3_onSurface
                            }
                            Text {
                                text: sheet.uninstallState === "success" ? "تم" : "إغلاق"
                                font.pixelSize: 15
                                font.weight: Font.Black
                                color: sheet.uninstallState === "success"
                                    ? (doneM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                    : Theme.m3_onSurface
                            }
                        }

                        MouseArea {
                            id: doneM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                sheet.isForceOpen = false
                                if (sheet.uninstallState === "success") {
                                    sheet.uninstallState = "idle"
                                    sheet.close()
                                } else {
                                    sheet.uninstallState = "idle"
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: pkgDetailsLoader
        anchors.fill: parent
        active: false
        asynchronous: false
        sourceComponent: Component {
            PackageDetailsSheet {
                anchors.fill: parent
                onClose: {}
            }
        }
    }

    Loader {
        id: permsLoader
        anchors.fill: parent
        active: false
        asynchronous: false
        sourceComponent: Component {
            AppPermissionsSheet {
                appName:    sheet.cachedName
                appId:      sheet.cachedId
                execString: sheet.cachedExec
                onClosed:   {}
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // 4) Snackbar
    // ══════════════════════════════════════════════════════
    Rectangle {
        id: snackbarRect
        property real maxSnackWidth: sheet.width - 48
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        width: Math.min(maxSnackWidth, Math.max(200, snackLabel.implicitWidth + 72))
        height: snackRow.implicitHeight + 28
        radius: 24
        color: Theme.m3_inverseSurface
        z: 9999
        opacity: sheet.snackbarVisible ? 1.0 : 0.0
        transform: Translate { y: sheet.snackbarVisible ? 0 : 20 }

        Behavior on opacity   { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on transform { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
        Behavior on height    { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on width     { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        layer.enabled: sheet.snackbarVisible
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.32)
            shadowBlur: 1.0
            shadowVerticalOffset: 6
        }

        RowLayout {
            id: snackRow
            anchors.centerIn: parent
            width: parent.width - 32
            spacing: 10

            MaterialSymbol {
                icon: "check_circle"
                size: 18
                filled: true
                color: Theme.m3_inversePrimary
            }

            Text {
                id: snackLabel
                Layout.fillWidth: true
                text: sheet.snackbarText
                font.pixelSize: 13
                font.weight: Font.Bold
                color: Theme.m3_inverseOnSurface
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignLeft
                lineHeight: 1.3
            }
        }
    }
}