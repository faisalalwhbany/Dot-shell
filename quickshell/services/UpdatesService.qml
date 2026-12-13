pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // ============================================================
    // ===== مصدر بيانات موحّد: نتائج الفحص (بدون تكرار) ==========
    // ============================================================

    property var updates: []
    property bool checking: false
    property bool updating: false
    property string lastChecked: ""
    property string error: ""
    property string updateError: ""
    property string retryNote: ""
    property int selectedCount: 0
    property var selectedPackages: []
    property real progress: -1
    property string currentPkg: ""
    property var pkgOps: ({})

    property int _totalPkgs: 0
    property int _installedPkgs: 0
    property bool _officialDone: false
    property bool _aurDone: false
    property bool _flatpakDone: false
    property bool _repoDone: false
    property int _lastNotifiedCount: -1
    property var _log: []
    property var _lastPkgs: []
    property int _retryCount: 0

    // ── المستودعات والتصفية ──
    property var    _repoMap: ({})          // اسم الحزمة -> المستودع (core / extra / multilib ...)
    property string repoFilter: "all"       // المستودع المحدّد حالياً للتصفية

    // ── Flatpak ──
    property var    _fpInstalled: ({})      // "appId//branch" -> الإصدار الحالي
    property var    _flatpakQueue: null     // مفاتيح Flatpak المنتظرة بعد مرحلة النظام
    property string _phase: ""              // "system" | "flatpak" | ""

    // ── أحجام التنزيل ──
    property var _sizeMap: ({})

    // ── مراقبة التنزيل ──
    property var  _dlMap: ({})        // اسم الملف -> { name, size }
    property var  _pollBuf: ({})      // اسم الملف -> الحجم الحالي (من أسطر @@DL)
    property bool _downloading: false
    property var  _pendingProc: null

    // يعمل كـ root داخل pkexec: يراقب ملفات التنزيل أثناء تشغيل الأمر $1
    readonly property string _monScript: [
        'M=$(mktemp)',
        '( while :; do find /var/cache/pacman/pkg -maxdepth 2 -type f \\( -name "*.part" -o -name "*.pkg.tar.*" \\) ! -name "*.sig" ! -name "*.sig.part" -cnewer "$M" -printf "@@DL|%f|%s\\n" 2>/dev/null; sleep 0.4; done ) &',
        'MON=$!',
        'eval "$1"',
        'RC=$?',
        'kill $MON 2>/dev/null; wait $MON 2>/dev/null; rm -f "$M"',
        'exit $RC'
    ].join("\n")

    signal checkFinished()
    signal updateFinished(bool success)

    // ── خصائص مشتقة يستخدمها البار (UpdatesModule / UpdatesPopup) ──
    readonly property var updatesList: updates
        .filter(u => u.repo !== "aur" && u.repo !== "flatpak")
        .map(u => ({ name: u.name, oldVer: u.currentVersion, newVer: u.newVersion }))

    readonly property var aurUpdatesList: updates
        .filter(u => u.repo === "aur")
        .map(u => ({ name: u.name, oldVer: u.currentVersion, newVer: u.newVersion }))

    readonly property var flatpakUpdatesList: updates
        .filter(u => u.repo === "flatpak")
        .map(u => ({ name: u.title || u.name, oldVer: u.currentVersion, newVer: u.newVersion }))

    readonly property int  updateCount:        updatesList.length
    readonly property int  aurUpdateCount:     aurUpdatesList.length
    readonly property int  flatpakUpdateCount: flatpakUpdatesList.length
    readonly property int  totalCount:         updates.length
    readonly property bool hasUpdates:         totalCount > 0
    readonly property bool isChecking:         checking
    readonly property bool hasError:           error !== ""

    // ── عدّاد كل مستودع + قائمة المستودعات المرتبة ──
    readonly property var repoCounts: {
        const m = {}
        updates.forEach(u => { const r = u.repo ?? "pacman"; m[r] = (m[r] || 0) + 1 })
        return m
    }

    readonly property var repoList: {
        const order = ["pacman", "core", "extra", "multilib", "aur", "flatpak"]
        const present = Object.keys(repoCounts)
        return order.filter(r => present.indexOf(r) !== -1)
            .concat(present.filter(r => order.indexOf(r) === -1).sort())
    }

    // لو اختفى المستودع المحدّد بعد فحص/تحديث نعود إلى "all"
    readonly property string activeRepoFilter:
        (repoFilter === "all" || repoList.indexOf(repoFilter) !== -1) ? repoFilter : "all"

    readonly property var filteredUpdates: activeRepoFilter === "all"
        ? updates
        : updates.filter(u => (u.repo ?? "pacman") === activeRepoFilter)

    readonly property int filteredCount: filteredUpdates.length

    // ── قائمة موحّدة لـ UpdatesPanelContent (خاصية packages) ──
    readonly property var allUpdatesList: updates.map(u => ({
        name: u.title || u.name,
        oldVer: u.currentVersion,
        newVer: u.newVersion,
        repo: u.repo ?? "pacman",
        size: u.size || 0
    }))

    readonly property real totalDownloadSize:
        updates.reduce((s, u) => s + (u.size || 0), 0)

    function formatSize(b) {
        if (!b || b <= 0) return ""
        const u = ["B", "KiB", "MiB", "GiB"]
        let i = 0, v = b
        while (v >= 1024 && i < u.length - 1) { v /= 1024; i++ }
        return (i === 0 ? v.toFixed(0) : v.toFixed(v >= 100 ? 0 : 1)) + " " + u[i]
    }

    function _isFlatpak(name) {
        const u = updates.find(x => x.name === name)
        return !!u && u.repo === "flatpak"
    }

    // ── واجهة توافق قديمة: checkUpdates() تُستخدم في البار ──
    function checkUpdates() { check() }

    Component.onCompleted: check()

    Timer {
        interval: 30 * 60 * 1000
        running:  true
        repeat:   true
        onTriggered: root.check()
    }

    // ── الإشعار عند اكتمال الفحص ──
    function _sendNotification() {
        if (totalCount === 0) return
        if (totalCount === _lastNotifiedCount) return

        const labels = { pacman: "Pacman", core: "Core", extra: "Extra", multilib: "Multilib",
                         aur: "AUR", flatpak: "Flatpak" }
        const body = repoList
            .map(r => (labels[r] ?? r) + ": " + repoCounts[r] + " تحديث")
            .join("\n")

        notifyProc.command = [
            "notify-send",
            "--app-name=Package Manager",
            "--icon=system-software-update",
            "--urgency=normal",
            "--expire-time=5000",
            `󰚰  ${totalCount} تحديث متاح`,
            body
        ]
        notifyProc.running = true
        _lastNotifiedCount = totalCount
    }

    Connections {
        target: root
        function onCheckFinished() { root._sendNotification() }
    }

    Process { id: notifyProc; running: false }

    // ============================================================
    // ===== فحص الحزم (مصدر وحيد) =================================
    // ============================================================

    function check() {
        checking = true
        error = ""
        updates = []
        _officialDone = false
        _aurDone = false
        _flatpakDone = false
        _repoDone = false
        _fpInstalled = ({})
        _repoMap = ({})
        repoProc.running = true
        checkProc.running = true
        checkAurProc.running = true
        checkFlatpakProc.running = true
    }

    function _maybeFinish() {
        if (_officialDone && _aurDone && _flatpakDone && _repoDone) {
            // وسم حزم pacman بمستودعها الفعلي (الاحتياط "pacman" إن فشل pacman -Sl)
            root.updates = root.updates.map(u =>
                (u.repo === "pacman" && root._repoMap[u.name])
                    ? Object.assign({}, u, { repo: root._repoMap[u.name] })
                    : u)
            checking = false
            lastChecked = new Date().toLocaleTimeString("ar-SA")
            checkFinished()
            _fetchSizes()
        }
    }

    function _addPkg(name, currentVer, newVer, repo, extra) {
        const existing = root.updates.find(u => u.name === name)
        if (!existing) {
            let arr = [...root.updates]
            arr.push(Object.assign(
                { name, currentVersion: currentVer, newVersion: newVer, size: 0, repo, selected: false },
                extra || {}))
            root.updates = arr
        }
    }

    // ── اكتشاف مستودع كل حزمة (checkupdates لا يطبعه) ──
    Process {
        id: repoProc
        command: [
            "/bin/sh", "-c",
            "pacman -Sl 2>/dev/null | awk '!s[$2]++ { print $2 \"|\" $1 }'"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const i = line.indexOf("|")
                if (i > 0) root._repoMap[line.slice(0, i)] = line.slice(i + 1).trim()
            }
        }
        onExited: function(code, status) {
            root._repoDone = true
            root._maybeFinish()
        }
    }

    Process {
        id: checkProc
        command: ["checkupdates"]
        stdout: SplitParser {
            onRead: function(data) {
                const parts = data.trim().split(/\s+/)
                if (parts.length >= 4)
                    root._addPkg(parts[0], parts[1], parts[3], "pacman")
            }
        }
        onExited: function(code, status) {
            if (code > 1) root.error = "checkupdates_failed"
            root._officialDone = true
            root._maybeFinish()
        }
    }

    Process {
        id: checkAurProc
        command: ["/bin/sh", "-c", "which yay &>/dev/null && yay -Qua --aur 2>/dev/null || echo ''"]
        stdout: SplitParser {
            onRead: function(data) {
                const line = data.trim()
                if (line === "") return
                const m = line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/)
                if (m)
                    root._addPkg(m[1], m[2], m[3], "aur")
            }
        }
        onExited: function(code, status) {
            root._aurDone = true
            root._maybeFinish()
        }
    }

    // ── فحص Flatpak ──
    // "10.5 MB" -> بايت (flatpak يستخدم وحدات عشرية؛ \s تطابق المسافة غير المنقسمة)
    function _parseFlatpakSize(s) {
        const m = (s || "").trim().match(/^([\d.,]+)\s*(bytes|kB|MB|GB|TB)?/i)
        if (!m) return 0
        const v = parseFloat(m[1].replace(",", "."))
        const mul = { bytes: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12 }
        return Math.round(v * (mul[(m[2] || "bytes").toLowerCase()] || 1))
    }

    // المفتاح "appId//branch": يميّز org.gnome.Platform//49 عن //50
    Process {
        id: checkFlatpakProc
        command: [
            "/bin/sh", "-c",
            "command -v flatpak >/dev/null 2>&1 || exit 0; " +
            "flatpak list --columns=application,branch,version 2>/dev/null | sed 's/^/I|/'; " +
            "for s in --system --user; do " +
            " flatpak remote-ls $s --updates " +
            "  --columns=application,name,version,branch,origin,download-size 2>/dev/null | sed 's/^/U|/'; " +
            "done"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                if (line.length < 3) return
                const kind = line[0]
                const f = line.slice(2).split("\t")
                if (kind === "I") {
                    // application, branch, version
                    if (f[0])
                        root._fpInstalled[f[0].trim() + "//" + (f[1] || "").trim()] = (f[2] || "").trim()
                } else if (kind === "U" && f.length >= 5) {
                    const id = f[0].trim()
                    if (!id) return
                    const branch = (f[3] || "").trim()
                    const key = id + "//" + branch
                    const newVer = (f[2] || "").trim() || branch
                    const cur = root._fpInstalled[key] || branch
                    root._addPkg(key, cur, newVer, "flatpak", {
                        title: (f[1] || "").trim() || id,
                        appId: id,
                        branch: branch,
                        origin: (f[4] || "").trim(),
                        size: root._parseFlatpakSize(f[5])
                    })
                }
            }
        }
        onExited: function(code, status) {
            root._flatpakDone = true
            root._maybeFinish()
        }
    }

    // ── جلب أحجام التنزيل لكل تحديث (يستخدم قاعدة checkupdates المؤقتة) ──
    function _fetchSizes() {
        if (!updates.some(u => u.repo !== "aur" && u.repo !== "flatpak")) return
        _sizeMap = {}
        sizeCheckProc.running = true
    }

    function _applySizes() {
        root.updates = root.updates.map(u =>
            Object.assign({}, u, { size: root._sizeMap[u.name] ?? u.size ?? 0 }))
    }

    Process {
        id: sizeCheckProc
        command: [
            "/bin/sh", "-c",
            'D="${TMPDIR:-/tmp}/checkup-db-$(id -u)"; ' +
            '[ -d "$D" ] || D=$(ls -d "${TMPDIR:-/tmp}"/checkup-db-* 2>/dev/null | head -n1); ' +
            'if [ -n "$D" ]; then pacman --dbpath "$D" -Sup --print-format "%n|%l|%s" 2>/dev/null; ' +
            'else pacman -Sup --print-format "%n|%l|%s" 2>/dev/null; fi'
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const p = line.trim().split("|")
                if (p.length < 3) return
                const s = parseInt(p[2])
                if (!isNaN(s)) root._sizeMap[p[0]] = s
            }
        }
        onExited: function(code, status) { root._applySizes() }
    }


    // ============================================================
    // ===== القسم 1: التحديث عبر الطرفية (يُستخدم في البار) =======
    // ============================================================

    function upgradeAll() {
        allUpgradeProc.running = true
    }

    Process {
        id:      allUpgradeProc
        command: ["kitty", "--hold", "-e", "/bin/sh", "-c",
                  "yay -Syu; command -v flatpak >/dev/null && flatpak update"]
        running: false
        onExited: (code) => { if (code === 0) root.checkUpdates() }
    }


    // ============================================================
    // ===== القسم 2: التحديث الداخلي (يُستخدم في UpdatesTab) =======
    // ============================================================

    // تقدم تقديري أثناء التثبيت فقط (يتوقف أثناء التنزيل الفعلي)
    Timer {
        id: _fakeProgressTimer
        interval: 280
        repeat: true
        running: root.updating && !root._downloading

        onTriggered: {
            var ops = Object.assign({}, root.pkgOps)
            var changed = false
            Object.keys(ops).forEach(function(key) {
                // حزم Flatpak لا تتحرك أثناء مرحلة النظام
                if (root._phase === "system" && root._isFlatpak(key)) return
                if (ops[key].status === "running" && ops[key].progress < 0.85) {
                    ops[key] = Object.assign({}, ops[key])
                    ops[key].progress = Math.min(ops[key].progress + 0.018, 0.85)
                    changed = true
                }
            })
            if (changed) root.pkgOps = ops
        }
    }

    function _startPkgOp(pkgName) {
        var ops = Object.assign({}, root.pkgOps)
        ops[pkgName] = { status: "running", progress: 0.02 }
        root.pkgOps = ops
    }

    function _finishPkgOp(pkgName, success) {
        var ops = Object.assign({}, root.pkgOps)
        if (ops[pkgName]) {
            ops[pkgName] = { status: success ? "done" : "error", progress: 1.0 }
            root.pkgOps = ops
        }
    }

    // لا تُنقص النسبة أبداً
    function _setPkgProgress(pkgName, prog) {
        if (!pkgName || pkgName === "") return
        var ops = Object.assign({}, root.pkgOps)
        if (ops[pkgName] && ops[pkgName].status === "running" && prog > ops[pkgName].progress) {
            ops[pkgName] = Object.assign({}, ops[pkgName])
            ops[pkgName].progress = Math.min(prog, 0.98)
            root.pkgOps = ops
        }
    }

    function _initProgress(pkgs) {
        root._totalPkgs = pkgs.length
        root._installedPkgs = 0
        root.progress = pkgs.length > 0 ? 0.02 : -1
        root.currentPkg = ""
        var ops = {}
        pkgs.forEach(function(name) {
            ops[name] = { status: "running", progress: 0.02 }
        })
        root.pkgOps = ops
    }

    // ── مراقبة تنزيل الحزم ───────────────────────────────────

    // أمر يعمل كـ root ويطبع أسطر @@DL أثناء تشغيل innerCmd
    function _monitored(innerCmd) {
        return ["pkexec", "/bin/sh", "-c", _monScript, "sh", innerCmd]
    }

    // تشغيل أمر الأحجام أولاً (إن وُجد)، ثم العملية الفعلية
    function _beginRun(sizeArgs, proc) {
        _dlMap = {}
        _pollBuf = {}
        _pendingProc = proc

        if (sizeArgs === "") {
            _downloading = false
            proc.running = true
            return
        }

        sizeProc.command = [
            "/bin/sh", "-c",
            "pacman " + sizeArgs + " --print-format '%n|%l|%s' 2>/dev/null"
        ]
        sizeProc.running = true
    }

    Process {
        id: sizeProc
        stdout: SplitParser {
            onRead: function(line) {
                const p = line.trim().split("|")
                if (p.length < 3) return
                const file = p[1].split("/").pop()
                const size = parseInt(p[2])
                if (!file || isNaN(size) || size <= 0) return
                const m = Object.assign({}, root._dlMap)
                m[file] = { name: p[0], size: size }
                root._dlMap = m
            }
        }
        onExited: function(code, status) {
            root._downloading = Object.keys(root._dlMap).length > 0
            if (root._pendingProc) root._pendingProc.running = true
        }
    }

    Timer {
        id: _applyTimer
        interval: 300
        repeat: true
        running: root._downloading && root.updating
        onTriggered: root._applyDownloadProgress()
    }

    function _applyDownloadProgress() {
        let got = 0, total = 0
        const ops = Object.assign({}, pkgOps)

        Object.keys(_dlMap).forEach(function(file) {
            const e = _dlMap[file]
            total += e.size

            let cur = 0
            if (_pollBuf[file] !== undefined)                cur = e.size
            else if (_pollBuf[file + ".part"] !== undefined) cur = Math.min(_pollBuf[file + ".part"], e.size)
            got += cur

            const o = ops[e.name]
            if (o && o.status === "running") {
                const p = 0.02 + 0.58 * (cur / e.size)
                if (p > o.progress) ops[e.name] = { status: "running", progress: p }
            }
        })
        pkgOps = ops

        if (total > 0) {
            const overall = 0.02 + 0.5 * (got / total)
            if (overall > progress) progress = overall
            if (got >= total) _downloading = false
        }
    }

    // ── سجل المخرجات + استخراج سبب الفشل ──
    function _pushLog(line) {
        const t = line.trim()
        if (t === "") return
        _log.push(t)
        if (_log.length > 300) _log.shift()
    }

    function _buildError(code) {
        if (_phase !== "flatpak") {
            if (code === 126) return "تم إلغاء نافذة المصادقة (pkexec) أو رُفض الإذن."
            if (code === 127) return "تعذّر تشغيل pkexec: المستخدم غير مخوّل أو لا يوجد وكيل مصادقة (polkit agent)."
        }

        const re = /error|failed|failure|could not|unable|conflict|target not found|not found|invalid|corrupt|signature|unresolvable|breaks dependency|permission denied|timed out|connection/i
        const hits = _log.filter(l => re.test(l)).slice(-8)
        const lines = hits.length > 0 ? hits : _log.slice(-6)

        const body = lines.join("\n")
        return body !== "" ? body : ("انتهت العملية برمز الخروج " + code)
    }

    // ── الحزم التي تعطّلت بسبب تحديث حزمة أخرى (breaks dependency) ──
    function _findBreakers() {
        const re = /breaks dependency '[^']+' required by (\S+)/
        const found = new Set()
        _log.forEach(function(l) {
            const m = l.match(re)
            if (m) found.add(m[1])
        })
        return Array.from(found).filter(n => updates.some(u => u.name === n))
    }

    function _parseLine(line) {
        const t = line.trim()

        // أسطر المراقب: لا تدخل السجل ولا تُحلَّل كمخرجات pacman
        if (t.startsWith("@@DL|")) {
            const p = t.split("|")
            if (p.length >= 3) {
                const sz = parseInt(p[2])
                if (!isNaN(sz)) root._pollBuf[p[1]] = sz
            }
            return
        }

        root._pushLog(line)
        if (t === "") return

        // أول سطر "(n/N)" يعني انتهاء التنزيل وبدء المعالجة
        if (/^\(\d+\/\d+\)\s/.test(t)) root._downloading = false

        const m1 = t.match(
            /^\((\d+)\/(\d+)\)\s+(?:installing|upgrading|removing|reinstalling|يثبّت|يرقّي|يحذف|يعيد)\s+([a-zA-Z0-9_\-+][a-zA-Z0-9_\-+.]*[a-zA-Z0-9_\-+]|[a-zA-Z0-9_\-+]+)/i
        )
        if (m1) {
            const cur = parseInt(m1[1])
            const total = parseInt(m1[2])
            const pkg = m1[3]

            if (root.currentPkg && root.currentPkg !== pkg) {
                root._finishPkgOp(root.currentPkg, true)
            }
            root.currentPkg = pkg
            root._installedPkgs = cur
            const base = root._totalPkgs > 0 ? root._totalPkgs : total

            if (!root.pkgOps[pkg]) {
                root._startPkgOp(pkg)
            }

            const instFrac = Math.min(cur / base, 1)
            const overall = Object.keys(root._dlMap).length > 0 ? 0.5 + 0.5 * instFrac : instFrac
            if (overall > root.progress) root.progress = Math.min(overall, 0.98)
            root._setPkgProgress(pkg, 0.65)
            return
        }

        const m1b = t.match(/^\((\d+)\/(\d+)\)\s/)
        if (m1b) {
            if (root.currentPkg) {
                root._finishPkgOp(root.currentPkg, true)
                root.currentPkg = ""
            }
            return
        }

        const m2 = t.match(
            /^(?:[-=]>+\s*)?(?:يرقّي|يثبّت|يحذف|يعيد|upgrading|installing|removing|reinstalling)\s+([a-zA-Z0-9_\-+][a-zA-Z0-9_\-+.]*[a-zA-Z0-9_\-+]|[a-zA-Z0-9_\-+]+)(?:\s|$|\.\.\.)/i
        )
        if (m2) {
            const pkg = m2[1]
            if (root.currentPkg && root.currentPkg !== pkg) {
                root._finishPkgOp(root.currentPkg, true)
            }
            root.currentPkg = pkg
            if (!root.pkgOps[pkg]) root._startPkgOp(pkg)
            if (root._totalPkgs > 0) {
                root._installedPkgs = Math.min(root._installedPkgs + 1, root._totalPkgs)
                const f = Math.min(root._installedPkgs / root._totalPkgs, 1)
                const overall = Object.keys(root._dlMap).length > 0 ? 0.5 + 0.5 * f : f
                if (overall > root.progress) root.progress = Math.min(overall, 0.98)
            }
            root._setPkgProgress(pkg, 0.65)
            return
        }

        if (!t.startsWith("::") && !t.startsWith("==>") && !t.startsWith("warning")) {
            const m3 = t.match(/\b(\d{1,3})%/)
            if (m3) {
                const pct = parseInt(m3[1])
                if (pct > 0 && pct <= 100) {
                    const v = pct / 100.0
                    if (v > root.progress) root.progress = v
                    root._setPkgProgress(root.currentPkg, v)
                }
            }
        }
    }

    // ── تحليل مخرجات flatpak update (يطابق المعرّف والفرع معاً) ──
    function _parseFlatpakLine(line) {
        const t = line.trim()
        _pushLog(line)
        if (t === "") return

        const keys = Object.keys(pkgOps).filter(n => _isFlatpak(n))
        let hit = ""
        for (let i = 0; i < keys.length; i++) {
            const u = updates.find(x => x.name === keys[i])
            if (!u || !u.appId || t.indexOf(u.appId) === -1) continue
            if (t.indexOf("/" + u.branch) !== -1) { hit = keys[i]; break }
            if (hit === "") hit = keys[i]
        }

        if (hit && hit !== currentPkg) {
            if (currentPkg) _finishPkgOp(currentPkg, true)
            currentPkg = hit
            _installedPkgs = Math.min(_installedPkgs + 1, Math.max(_totalPkgs, 1))
            const f = keys.length > 0 ? (keys.indexOf(hit) + 1) / keys.length : 0
            if (f > progress) progress = Math.min(f, 0.98)
            _setPkgProgress(hit, 0.5)
        }

        const m = t.match(/\b(\d{1,3})%/)
        if (m) {
            const v = parseInt(m[1]) / 100.0
            if (v > 0 && v <= 1) _setPkgProgress(currentPkg, v)
        }
    }

    // ── التحديد والتصفية ──
    function toggleSelect(pkgName) {
        let a = [...selectedPackages]
        const i = a.indexOf(pkgName)
        if (i === -1) a.push(pkgName); else a.splice(i, 1)
        selectedPackages = a
        selectedCount = a.length
    }

    function isSelected(pkgName) { return selectedPackages.indexOf(pkgName) !== -1 }

    function setRepoFilter(repo) { repoFilter = repo }

    // تحديد ضمن التصفية الحالية فقط
    function selectAll() {
        selectedPackages = filteredUpdates.map(u => u.name)
        selectedCount = selectedPackages.length
    }
    function deselectAll() { selectedPackages = []; selectedCount = 0 }

    function _namesOf(repo) {
        return (repo === "all" ? updates : updates.filter(u => (u.repo ?? "pacman") === repo))
            .map(u => u.name)
    }

    function isRepoFullySelected(repo) {
        const names = _namesOf(repo)
        return names.length > 0 && names.every(n => selectedPackages.indexOf(n) !== -1)
    }

    function selectRepo(repo) {
        const set = new Set(selectedPackages)
        _namesOf(repo).forEach(n => set.add(n))
        selectedPackages = Array.from(set)
        selectedCount = selectedPackages.length
    }

    // تحديث كل حزم المستودع المحدّد (أو الكل)
    function updateRepo(repo) {
        const names = _namesOf(repo)
        if (names.length === 0) return
        if (repo === "all") updateAll()
        else updateSelected(names)
    }

    // ── مرحلة النظام (pacman / yay) ──
    function _runSystemPhase(sysPkgs, all) {
        _phase = "system"
        const hasAur = sysPkgs.some(p => updates.find(u => u.name === p && u.repo === "aur"))

        if (all) {
            if (hasAur) {
                fullUpdateProc.command = [
                    "/bin/sh", "-c",
                    "if which yay &>/dev/null; then " +
                    " stdbuf -oL -eL pkexec yay --noconfirm --ask=4 -Syu 2>&1; " +
                    "else " +
                    " pkexec stdbuf -oL -eL pacman --noconfirm --ask=4 -Syu 2>&1; " +
                    "fi"
                ]
                _beginRun("", fullUpdateProc)
            } else {
                fullUpdateProc.command = _monitored(
                    "stdbuf -oL -eL pacman --noconfirm --ask=4 -Syu 2>&1"
                )
                _beginRun("-Sup", fullUpdateProc)
            }
            return
        }

        if (hasAur) {
            // مسار yay: لا يمكن مراقبة التنزيل، تبقى الحركة التقديرية
            partialProc.command = [
                "/bin/sh", "-c",
                "stdbuf -oL -eL pkexec yay --noconfirm --ask=4 -S " + sysPkgs.join(" ") + " 2>&1"
            ]
            _beginRun("", partialProc)
        } else {
            // مسار pacman: مراقبة التنزيل داخل جلسة root نفسها
            partialProc.command = _monitored(
                "stdbuf -oL -eL pacman --noconfirm --ask=4 -Sy " + sysPkgs.join(" ") + " 2>&1"
            )
            _beginRun("-Sp " + sysPkgs.join(" "), partialProc)
        }
    }

    // ── مرحلة Flatpak (المفاتيح هي مراجع id//branch جاهزة للأمر) ──
    function _startFlatpak() {
        const ids = _flatpakQueue || []
        _flatpakQueue = null
        _phase = "flatpak"
        _downloading = false
        _dlMap = {}
        flatpakProc.command = [
            "/bin/sh", "-c",
            "export LC_ALL=C; stdbuf -oL -eL flatpak update -y --noninteractive " + ids.join(" ") + " 2>&1"
        ]
        flatpakProc.running = true
    }

    function updateSelected(pkgsOverride, isRetry) {
        const pkgs = (pkgsOverride && pkgsOverride.length > 0)
            ? pkgsOverride : selectedPackages
        if (pkgs.length === 0) return

        if (!isRetry) { _retryCount = 0; retryNote = "" }
        _lastPkgs = pkgs.slice()

        updating = true
        _log = []
        updateError = ""
        _initProgress(pkgs)

        const fpPkgs  = pkgs.filter(p => _isFlatpak(p))
        const sysPkgs = pkgs.filter(p => !_isFlatpak(p))
        _flatpakQueue = fpPkgs

        if (sysPkgs.length > 0) _runSystemPhase(sysPkgs, false)
        else _startFlatpak()
    }

    function updateAll() {
        _retryCount = 0
        retryNote = ""
        _lastPkgs = []
        updating = true
        _log = []
        updateError = ""
        _initProgress(updates.map(u => u.name))

        _flatpakQueue = updates.filter(u => u.repo === "flatpak").map(u => u.name)
        const sys = updates.filter(u => u.repo !== "flatpak").map(u => u.name)

        if (sys.length > 0) _runSystemPhase(sys, true)
        else _startFlatpak()
    }

    function _onUpdateFinished(code) {
        root._downloading = false

        // انتهت مرحلة النظام بنجاح وبقيت حزم Flatpak
        if (_phase === "system" && code === 0 && _flatpakQueue && _flatpakQueue.length > 0) {
            var o = Object.assign({}, root.pkgOps)
            Object.keys(o).forEach(function(k) {
                if (!root._isFlatpak(k) && o[k].status === "running")
                    o[k] = { status: "done", progress: 1.0 }
            })
            root.pkgOps = o
            root.currentPkg = ""
            _startFlatpak()
            return
        }

        // إعادة تلقائية: إضافة الحزم التي تعطّلت بسبب هذا التحديث
        if (_phase === "system" && code !== 0 && _retryCount < 3 && _lastPkgs.length > 0) {
            const extra = _findBreakers().filter(n => !_lastPkgs.includes(n))
            if (extra.length > 0) {
                _retryCount++
                retryNote = "أُضيفت حزم مرتبطة: " + extra.join("، ")
                root.updating = false
                root.updateSelected(_lastPkgs.concat(extra), true)
                return
            }
        }

        // الخطأ يُبنى قبل تصفير المرحلة (لأن _buildError يعتمد عليها)
        const errText = (code === 0) ? "" : root._buildError(code)
        _phase = ""
        _flatpakQueue = null

        var ops = Object.assign({}, root.pkgOps)
        Object.keys(ops).forEach(function(key) {
            if (ops[key].status === "running") {
                ops[key] = { status: code === 0 ? "done" : "error", progress: 1.0 }
            }
        })
        root.pkgOps = ops
        root.progress = (code === 0) ? 1.0 : -1
        root.currentPkg = ""
        root.updating = false

        // يجب ضبط الخطأ قبل إرسال الإشارة
        root.updateError = errText
        root.updateFinished(code === 0)

        if (code === 0) {
            root.updates = []
            root.selectedPackages = []
            root.selectedCount = 0
            _clearTimer.restart()
        }
    }

    Timer {
        id: _clearTimer
        interval: 1200
        repeat: false
        onTriggered: {
            root.pkgOps = {}
            root.check()
        }
    }

    Process {
        id: partialProc
        stdout: SplitParser { onRead: function(line) { root._parseLine(line) } }
        stderr: SplitParser { onRead: function(line) { root._parseLine(line) } }
        onExited: function(code, status) { root._onUpdateFinished(code) }
    }

    Process {
        id: fullUpdateProc
        stdout: SplitParser { onRead: function(line) { root._parseLine(line) } }
        stderr: SplitParser { onRead: function(line) { root._parseLine(line) } }
        onExited: function(code, status) { root._onUpdateFinished(code) }
    }

    Process {
        id: flatpakProc
        stdout: SplitParser { onRead: function(line) { root._parseFlatpakLine(line) } }
        stderr: SplitParser { onRead: function(line) { root._parseFlatpakLine(line) } }
        onExited: function(code, status) { root._onUpdateFinished(code) }
    }
}