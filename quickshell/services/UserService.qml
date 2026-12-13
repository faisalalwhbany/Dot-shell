// services/UserService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    // =========================================================================
    // 1. الخصائص التفاعلية (Reactive State)
    // =========================================================================
    property string currentUser: ""
    property string currentUid: ""
    property string currentGroup: ""
    property string currentShell: ""
    property string currentHome: ""
    property var currentGroups: []
    property string avatarPath: ""
    property int avatarRevision: 0
    property bool isAdmin: false
    property bool isBusy: false

    property var userList: []
    property var availableShells: ["/bin/bash", "/bin/zsh", "/usr/bin/fish", "/bin/sh"]

    property var _tempUsers: []
    property var _sudoSet: ({})
    property var _lockedSet: ({})

    Component.onCompleted: refreshAll()

    function refreshAll() {
        fetchCurrentUser.running = false
        fetchCurrentUser.running = true
        fetchAvailableShells.running = false
        fetchAvailableShells.running = true
        refreshUsers()
        refreshAvatar()
    }

    function refreshUsers() {
        _tempUsers = []
        _sudoSet = ({})
        _lockedSet = ({})
        fetchUsers.running = false
        fetchUsers.running = true
    }

    function refreshAvatar() {
        fetchAvatar.running = false
        fetchAvatar.running = true
    }

    // =========================================================================
    // 2. دوال مساعدة للأمان وتقييم كلمات المرور
    // =========================================================================
    function evaluatePasswordStrength(pass) {
        if (!pass || pass.length === 0) return { score: 0, label: "", level: "none" }
        let score = 0
        if (pass.length >= 6) score += 1
        if (pass.length >= 10) score += 1
        if (/[A-Z]/.test(pass) && /[a-z]/.test(pass)) score += 1
        if (/[0-9]/.test(pass)) score += 1
        if (/[^A-Za-z0-9]/.test(pass)) score += 1

        if (score <= 1) return { score: 1, label: "ضعيفة", level: "weak" }
        if (score === 2) return { score: 2, label: "مقبولة", level: "fair" }
        if (score === 3 || score === 4) return { score: 3, label: "قوية", level: "good" }
        return { score: 4, label: "ممتازة", level: "strong" }
    }

    function generateSecurePassword(length) {
        const len = length || 14
        const chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%&*_-+"
        let result = ""
        for (let i = 0; i < len; i++) {
            result += chars.charAt(Math.floor(Math.random() * chars.length))
        }
        return result
    }

    function isValidUsername(name) {
        return /^[a-z_][a-z0-9_-]{1,31}$/.test(name)
    }

    // =========================================================================
    // 3. عمليات جلب البيانات (System Inspection Processes)
    // =========================================================================
    Process {
        id: fetchCurrentUser
        running: false
        command: [
            "bash", "-c",
            "u=$(whoami); echo \"$u|$(id -u)| $(id -gn)|$(getent passwd \"$u\" | cut -d: -f6)|$(getent passwd \"$u\" | cut -d: -f7)|$(id -Gn)\""
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const p = line.trim().split("|")
                root.currentUser   = (p[0] ?? "").trim()
                root.currentUid    = (p[1] ?? "").trim()
                root.currentGroup  = (p[2] ?? "").trim()
                root.currentHome   = (p[3] ?? "").trim()
                root.currentShell  = (p[4] ?? "").trim()
                const grps = (p[5] ?? "").trim().split(/\s+/).filter(g => g.length > 0)
                root.currentGroups = grps
                root.isAdmin = grps.includes("wheel") || grps.includes("sudo")
            }
        }
    }

    Process {
        id: fetchAvailableShells
        running: false
        property var collected: []
        command: [
            "bash", "-c",
            "grep -E '^/' /etc/shells 2>/dev/null | awk '!seen[$0]++' | while read -r s; do [ -x \"$s\" ] && echo \"$s\"; done"
        ]
        onRunningChanged: {
            if (running) collected = []
            else if (collected.length > 0) root.availableShells = collected
        }
        stdout: SplitParser {
            onRead: function(line) {
                const s = line.trim()
                if (s !== "") fetchAvailableShells.collected.push(s)
            }
        }
    }

    Process {
        id: fetchUsers
        running: false
        command: [
            "bash", "-c",
            "getent passwd | awk -F: '$3>=1000 && $3<65534 {print $1\"|\"$3\"|\"$5\"|\"$6\"|\"$7}' | sort"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const p = line.trim().split("|")
                if (p[0]) {
                    const rawGecos = (p[2] ?? "").split(",")[0].trim()
                    root._tempUsers.push({
                        name: p[0],
                        uid: p[1] ?? "",
                        gecos: rawGecos || p[0],
                        home: p[3] ?? "",
                        shell: p[4] ?? "/bin/bash",
                        isSudo: false,
                        isLocked: false
                    })
                }
            }
        }
        onRunningChanged: {
            if (!running) fetchSudoUsers.running = true
        }
    }

    Process {
        id: fetchSudoUsers
        running: false
        command: [
            "bash", "-c",
            "getent group wheel sudo 2>/dev/null | cut -d: -f4 | tr ',' '\\n' | sort -u"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const name = line.trim()
                if (name !== "") root._sudoSet[name] = true
            }
        }
        onRunningChanged: {
            if (!running) fetchLockedStatus.running = true
        }
    }

    Process {
        id: fetchLockedStatus
        running: false
        command: [
            "bash", "-c",
            "for u in $(getent passwd | awk -F: '$3>=1000 && $3<65534 {print $1}'); do " +
            "  st=$(LC_ALL=C passwd -S \"$u\" 2>/dev/null | awk '{print $2}'); " +
            "  [ \"$st\" = \"L\" ] || [ \"$st\" = \"LK\" ] && echo \"$u\"; " +
            "done"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const name = line.trim()
                if (name !== "") root._lockedSet[name] = true
            }
        }
        onRunningChanged: {
            if (!running) {
                root.userList = root._tempUsers.map(u => Object.assign({}, u, {
                    isSudo: !!root._sudoSet[u.name],
                    isLocked: !!root._lockedSet[u.name]
                }))
            }
        }
    }

    Process {
        id: fetchAvatar
        running: false
        command: [
            "bash", "-c",
            "f=\"$HOME/.face\"; " +
            "if [ -f \"$f\" ]; then echo \"$f\"; " +
            "elif [ -f \"/var/lib/AccountsService/icons/$(whoami)\" ]; then echo \"/var/lib/AccountsService/icons/$(whoami)\"; " +
            "else echo \"\"; fi"
        ]
        stdout: SplitParser {
            onRead: function(l) {
                root.avatarPath = l.trim()
                root.avatarRevision++
            }
        }
    }

    // =========================================================================
    // 4. واجهة الأوامر الإدارية المؤمّنة (Public Action Methods)
    // =========================================================================
    function changePassword(username, newPassword) {
        if (!username || !newPassword) return
        adminActionProc.exec(
            "printf '%s:%s\\n' \"$1\" \"$2\" | sudo chpasswd 2>/dev/null",
            [username, newPassword],
            Translations.t("user_notify_pass_ok"),
            Translations.t("user_notify_pass_fail"),
            false
        )
    }

    function disablePassword(username) {
        if (!username) return
        adminActionProc.exec(
            "sudo passwd -d \"$1\" 2>/dev/null",
            [username],
            Translations.t("user_notify_pass_disabled") + " " + username,
            Translations.t("user_notify_pass_disable_fail"),
            true
        )
    }

    function setUserLocked(username, lock) {
        if (!username) return
        const flag = lock ? "-l" : "-u"
        const okMsg = lock
            ? (Translations.t("user_notify_locked") + " " + username)
            : (Translations.t("user_notify_unlocked") + " " + username)
        adminActionProc.exec(
            "sudo passwd " + flag + " \"$1\" 2>/dev/null",
            [username],
            okMsg,
            Translations.t("user_notify_pass_fail"),
            true
        )
    }

    function createUser(username, fullname, makeSudo) {
        if (!isValidUsername(username)) return
        const safeFullname = (fullname || username).trim()
        const script = makeSudo
            ? "sudo useradd -m -c \"$2\" -s /bin/bash \"$1\" && { sudo usermod -aG wheel \"$1\" 2>/dev/null || sudo usermod -aG sudo \"$1\" 2>/dev/null || true; } && id \"$1\" >/dev/null 2>&1"
            : "sudo useradd -m -c \"$2\" -s /bin/bash \"$1\" && id \"$1\" >/dev/null 2>&1"
        adminActionProc.exec(
            script,
            [username, safeFullname],
            Translations.t("user_notify_created") + " " + username,
            Translations.t("user_notify_create_fail"),
            true
        )
    }

    function deleteUser(username) {
        if (!username || username === root.currentUser) return
        adminActionProc.exec(
            "sudo userdel -r \"$1\" 2>/dev/null",
            [username],
            Translations.t("user_notify_deleted") + " " + username,
            Translations.t("user_notify_delete_fail"),
            true
        )
    }

    function setSudoAccess(username, grant) {
        if (!username || username === root.currentUser) return
        const script = grant
            ? "sudo usermod -aG wheel \"$1\" 2>/dev/null; sudo usermod -aG sudo \"$1\" 2>/dev/null; id -Gn \"$1\" | grep -qwE 'wheel|sudo'"
            : "sudo gpasswd -d \"$1\" wheel 2>/dev/null; sudo gpasswd -d \"$1\" sudo 2>/dev/null; ! id -Gn \"$1\" | grep -qwE 'wheel|sudo'"
        const okMsg = grant
            ? (Translations.t("user_notify_sudo_granted") + " " + username)
            : (Translations.t("user_notify_sudo_revoked") + " " + username)
        adminActionProc.exec(
            script,
            [username],
            okMsg,
            Translations.t("user_notify_pass_fail"),
            true
        )
    }

    function changeDisplayName(username, newName) {
        if (!username || !newName.trim()) return
        adminActionProc.exec(
            "sudo chfn -f \"$2\" \"$1\" 2>/dev/null",
            [username, newName.trim()],
            Translations.t("user_notify_name_ok"),
            Translations.t("user_notify_name_fail"),
            true
        )
    }

    function changeShell(username, shellPath) {
        if (!username || !shellPath) return
        adminActionProc.exec(
            "sudo chsh -s \"$2\" \"$1\" 2>/dev/null",
            [username, shellPath],
            Translations.t("user_notify_shell_ok"),
            Translations.t("user_notify_shell_fail"),
            true
        )
    }

    function pickAvatar() {
        avatarPickerProc.running = false
        avatarPickerProc.running = true
    }

    function setAvatar(imagePath) {
        if (!imagePath) return
        changeAvatarProc.run(imagePath)
    }

    function removeAvatar() {
        removeAvatarProc.running = false
        removeAvatarProc.running = true
    }

    function runSessionAction(action) {
        let cmd = ""
        switch (action) {
            case "lock":    cmd = "qs ipc call lockscreen lock || loginctl lock-session"; break
            case "logout":  cmd = "hyprctl dispatch exit || loginctl terminate-user \"$USER\""; break
            case "suspend": cmd = "systemctl suspend"; break
            case "reboot":  cmd = "systemctl reboot"; break
            case "poweroff": cmd = "systemctl poweroff"; break
            default: return
        }
        sessionProc.run(cmd)
    }

    // =========================================================================
    // 5. منفذ العمليات الإدارية الموحّد (Unified Action Runner)
    // =========================================================================
    Process {
        id: adminActionProc
        running: false
        property bool shouldRefreshUsers: false

        function exec(script, args, successMsg, failMsg, refreshAfter) {
            shouldRefreshUsers = !!refreshAfter
            const title = Translations.t("user_notify_title")
            const fullCmd = "(" + script + ") && notify-send '󰟵 " + title + "' \"$OK_MSG\" || notify-send -u critical '󰟵 " + title + "' \"$FAIL_MSG\""
            environment = ({ "OK_MSG": successMsg, "FAIL_MSG": failMsg })
            command = ["bash", "-c", fullCmd, "_"].concat(args)
            root.isBusy = true
            running = false
            running = true
        }

        onRunningChanged: {
            if (!running) {
                root.isBusy = false
                fetchCurrentUser.running = false
                fetchCurrentUser.running = true
                if (shouldRefreshUsers) root.refreshUsers()
            }
        }
    }

    Process {
        id: changeAvatarProc
        running: false
        function run(imagePath) {
            const title = Translations.t("user_notify_title")
            const msg = Translations.t("user_notify_avatar_changed")
            environment = ({ "OK_MSG": msg })
            command = [
                "bash", "-c",
                "cp \"$1\" \"$HOME/.face\" 2>/dev/null && " +
                "sudo cp \"$1\" \"/var/lib/AccountsService/icons/$2\" 2>/dev/null; " +
                "notify-send '󰟵 " + title + "' \"$OK_MSG\"",
                "_", imagePath, root.currentUser
            ]
            running = false
            running = true
        }
        onRunningChanged: {
            if (!running) root.refreshAvatar()
        }
    }

    Process {
        id: removeAvatarProc
        running: false
        command: [
            "bash", "-c",
            "rm -f \"$HOME/.face\" 2>/dev/null; sudo rm -f \"/var/lib/AccountsService/icons/$(whoami)\" 2>/dev/null"
        ]
        onRunningChanged: {
            if (!running) root.refreshAvatar()
        }
    }

    Process {
        id: avatarPickerProc
        running: false
        command: [
            "bash", "-c",
            "f=$(zenity --file-selection --file-filter='Images | *.png *.jpg *.jpeg *.webp' --title='" + Translations.t("user_avatar_picker_title") + "' 2>/dev/null) && echo \"$f\""
        ]
        stdout: SplitParser {
            onRead: function(l) {
                if (l.trim()) root.setAvatar(l.trim())
            }
        }
    }

    Process {
        id: sessionProc
        running: false
        function run(cmd) {
            command = ["bash", "-c", cmd]
            running = false
            running = true
        }
    }
}