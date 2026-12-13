// AppContextMenu.qml
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.themes
import qs.services
import qs.components.desktop
import qs.components.desktop.components
import qs.components.Dock
import qs.services

M3Popup {
    id: root
    property var targetApp: null
    property Item hostItem: parent

    // ── حجب النقر على ما تحت القائمة ──
    // modal: النقرة الأولى خارج القائمة تُستهلك لإغلاقها فقط ولا تصل للعناصر تحتها.
    // dim: false + Overlay.modal شفاف → بدون أي تعتيم مرئي.
    modal: true
    dim: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    Overlay.modal: Rectangle { color: "transparent" }

    // إشارات تُرفَع للخارج بدل استدعاء دوال مباشرة، لتقليل الترابط مع الملف الأب
    signal launchRequested(var app)
    signal addToDesktopRequested(var app)
    signal propertiesRequested(var app)

    width: 240
    property real menuHeight: menuColumn.implicitHeight + 16

    function openFor(app, px, py) {
        if (!app) return
        targetApp = app
        let fx = px, fy = py
        const w = hostItem ? hostItem.width  : px + width
        const h = hostItem ? hostItem.height : py + menuHeight
        if (fx + width > w) fx = w - width - 12
        if (fy + menuHeight > h) fy = h - menuHeight - 12
        x = fx; y = fy
        open()
    }

    contentItem: Column {
        id: menuColumn
        width: root.width
        topPadding: 8
        bottomPadding: 8
        spacing: 2

        readonly property int _usageCount:
            LauncherUsageStore.counts[root.targetApp?.id]?.count || 0

        M3MenuItem {
            text: "فتح"
            iconGlyph: "open_in_new"
            onClicked: {
                root.launchRequested(root.targetApp)
                root.close()
            }
        }

        M3MenuDivider {}

        M3MenuItem {
            text: menuColumn._usageCount > 0
                ? "إزالة من الأكثر استخداماً"
                : "تثبيت في الأكثر استخداماً"
            iconGlyph: "star"
            onClicked: {
                const app = root.targetApp
                if (app) {
                    if (menuColumn._usageCount > 0) LauncherUsageStore.remove(app.id)
                    else LauncherUsageStore.bump(app.id)
                }
                root.close()
            }
        }

        M3MenuItem {
            text: "إضافة إلى سطح المكتب"
            iconGlyph: "add_to_home_screen"
            onClicked: {
                root.addToDesktopRequested(root.targetApp)
                root.close()
            }
        }

        readonly property bool _isPinned: DockPinnedStore.isPinned(root.targetApp?.id)

        M3MenuItem {
            text: menuColumn._isPinned ? "إلغاء التثبيت من الدوك" : "تثبيت على الدوك"
            iconGlyph: menuColumn._isPinned ? "keep_off" : "keep"
            onClicked: {
                const app = root.targetApp
                if (app) {
                    DockPinnedStore.togglePin(app.id, app.icon, app.command)
                }
                root.close()
            }
        }

        M3MenuDivider {}

        M3MenuItem {
            text: "نسخ اسم الأمر"
            iconGlyph: "content_copy"
            onClicked: {
                if (root.targetApp) {
                    Quickshell.clipboardText = (root.targetApp.command || []).join(" ")
                }
                root.close()
            }
        }

        M3MenuItem {
            text: "إظهار ملف .desktop"
            iconGlyph: "folder_open"
            onClicked: {
                const app = root.targetApp
                if (app && app.id) {
                    const rawId = app.id.replace(/\.desktop$/i, "")
                    Quickshell.execDetached(["sh", "-c",
                        "id=" + JSON.stringify(rawId) + "; " +
                        "dirs='/usr/share/applications /usr/local/share/applications " +
                        "$HOME/.local/share/applications /var/lib/flatpak/exports/share/applications " +
                        "$HOME/.local/share/flatpak/exports/share/applications'; " +
                        "p=''; " +
                        "for d in $dirs; do " +
                        "  [ -f \"$d/$id.desktop\" ] && p=\"$d/$id.desktop\" && break; " +
                        "done; " +
                        "if [ -z \"$p\" ]; then " +
                        "  p=$(find $dirs -iname \"*$id*.desktop\" 2>/dev/null | head -n1); " +
                        "fi; " +
                        "if [ -n \"$p\" ]; then " +
                        "  dbus-send --session --print-reply --dest=org.freedesktop.FileManager1 " +
                        "    /org/freedesktop/FileManager1 org.freedesktop.FileManager1.ShowItems " +
                        "    array:string:\"file://$p\" string:\"\" >/dev/null 2>&1; " +
                        "  if [ $? -ne 0 ]; then xdg-open \"$(dirname \"$p\")\" 2>/dev/null; fi; " +
                        "fi"
                    ])
                }
                root.close()
            }
        }

        M3MenuDivider {}

        M3MenuItem {
            text: "خصائص"
            iconGlyph: "info"
            onClicked: {
                root.propertiesRequested(root.targetApp)
                root.close()
            }
        }
    }
}