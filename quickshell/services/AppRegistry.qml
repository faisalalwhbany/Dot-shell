// services/AppRegistry.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.themes 1.0

Singleton {
    id: registry

    property var classToIcon:     ({})
    property var desktopIdToIcon: ({})
    property var nameToIcon:      ({})

    // ===== الدالة الرئيسية =====
    function iconForClass(id) {
        if (!id) return ""
        const lower = id.toLowerCase()

        // بحث مباشر
        if (classToIcon[lower])     return resolveIcon(classToIcon[lower])
        if (desktopIdToIcon[lower]) return resolveIcon(desktopIdToIcon[lower])
        if (nameToIcon[lower])      return resolveIcon(nameToIcon[lower])

        // بحث جزئي
        for (let key in classToIcon)
            if (lower.includes(key) || key.includes(lower))
                return resolveIcon(classToIcon[key])

        for (let key in desktopIdToIcon)
            if (lower.includes(key) || key.includes(lower))
                return resolveIcon(desktopIdToIcon[key])

        for (let key in nameToIcon)
            if (lower.includes(key) || key.includes(lower))
                return resolveIcon(nameToIcon[key])

        // fallback
        return Quickshell.iconPath(id, "application-x-executable", true)
    }

    // ===== دالة تحليل الأيقونة =====
    function resolveIcon(icon) {
        if (!icon) return ""
        if (icon.startsWith("file://") || icon.startsWith("qrc://")) return icon
        if (icon.startsWith("/")) return "file://" + icon
        return Quickshell.iconPath(icon, "application-x-executable", true)
    }

    // ===== تسجيل تطبيق =====
    function registerApp(name, icon, wmClass, desktopId) {
        if (wmClass)   classToIcon[wmClass.toLowerCase()]     = icon
        if (desktopId) desktopIdToIcon[desktopId.toLowerCase()] = icon
        if (name)      nameToIcon[name.toLowerCase()]           = icon

        // aliases معروفة
        const lName = (name ?? "").toLowerCase()
        const lIcon = (icon ?? "").toLowerCase()
        if (lName.includes("visual studio code") || lIcon.includes("vscode") || lIcon.includes("/code")) {
            classToIcon["code"]             = icon
            classToIcon["code-oss"]         = icon
            classToIcon["code-url-handler"] = icon
        }
        if (lName.includes("brave"))
            classToIcon["brave-browser"] = icon
        if (lName.includes("chromium"))
            classToIcon["chromium"] = icon
    }

    // ===== قراءة ملفات .desktop =====
    Process {
        id: loader
        running: true
        command: [
            "bash", "-c",
            // يقرأ كل ملفات .desktop ويستخرج Name, Icon, StartupWMClass
            "grep -rh -A0 '' /usr/share/applications ~/.local/share/applications " +
            "--include='*.desktop' -l | xargs -I{} bash -c " +
            "'f=\"{}\"; name=$(grep -m1 \"^Name=\" \"$f\" | cut -d= -f2-); " +
            "icon=$(grep -m1 \"^Icon=\" \"$f\" | cut -d= -f2-); " +
            "wm=$(grep -m1 \"^StartupWMClass=\" \"$f\" | cut -d= -f2-); " +
            "id=$(basename \"$f\" .desktop); " +
            "echo \"$name|$icon|$wm|$id\"' 2>/dev/null"
        ]

        stdout: SplitParser {
            onRead: data => {
                const lines = data.trim().split("\n")
                for (let line of lines) {
                    if (!line.trim()) continue
                    const parts = line.split("|")
                    if (parts.length >= 2) {
                        registry.registerApp(
                            parts[0]?.trim() ?? "",
                            parts[1]?.trim() ?? "",
                            parts[2]?.trim() ?? "",
                            parts[3]?.trim() ?? ""
                        )
                    }
                }
            }
        }
    }
}
