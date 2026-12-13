// ينشئ تلقائياً ملف .desktop لفتح نافذة الإعدادات عبر لانشر التطبيقات
// عند أول تشغيل، ويعيد كتابته إن تغيّر المحتوى المطلوب لاحقاً (مثل تغيير اسم إعداد الشل)

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: installer

    // ✏️ عدّل هذا إلى اسم إعداد الشل الذي تشغّله عبر: qs -c <الاسم>
    //readonly property string shellConfigName: ""

    readonly property string appsDir: Quickshell.env("HOME") + "/.local/share/applications"
    readonly property string desktopPath: installer.appsDir + "/quickshell-settings.desktop"

    // لا حاجة لاسم إعداد لأن shell.qml يعمل كإعداد افتراضي (default) بدون -c
    readonly property string desiredContent:
        "[Desktop Entry]\n" +
        "Type=Application\n" +
        "Name=الإعدادات  \n" +
        "Comment=فتح لوحة إعدادات Hyprland وQuickshell المخصصة\n" +
        "Exec=qs ipc call settings toggle\n" +
        "Icon=preferences-system\n" +
        "Terminal=false\n" +
        "Categories=Settings;DesktopSettings;\n" +
        "NoDisplay=false\n" +
        "StartupNotify=false\n"

    FileView {
        id: entryFile
        path: installer.desktopPath
        printErrors: false

        onLoaded: {
            // الملف موجود — أعد كتابته فقط إن كان قديماً/مختلفاً عن المطلوب
            if (entryFile.text() !== installer.desiredContent)
                mkdirProc.running = true
        }
        onLoadFailed: function(error) {
            // الملف غير موجود بعد — هذا هو "أول تشغيل"
            mkdirProc.running = true
        }
        onSaved: updateDbProc.running = true
    }

    Process {
        id: mkdirProc
        command: ["mkdir", "-p", installer.appsDir]
        onExited: function(exitCode) {
            if (exitCode === 0) entryFile.setText(installer.desiredContent)
        }
    }

    Process {
        id: updateDbProc
        command: ["update-desktop-database", installer.appsDir]
    }
}