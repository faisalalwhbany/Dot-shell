//@ pragma IconTheme Papirus
//@ pragma UseQApplication

import Quickshell
import QtQuick
import qs.components.Bar
import qs.components.Notifi
import qs.components.overview
import qs.components.lockscreen
import qs.components.polkit
import qs.components.screencapture
import qs.components.osd
import qs.components.desktop
import qs.components.RecentsPanel
import qs.components.Settings
import qs.components.DynamicIsland
import qs.components.Dock
import qs.components.PowerMenu
import qs.services
import qs.modules

ShellRoot {
    id: shellRoot

    // ── الشريط: يُنشأ فقط عند اختيار نمط "شريط" ──
    LazyLoader {
        id: barLoader
        active: SettingsManager._ready && SettingsManager.barStyle === "bar"
        component: MainBar { id: mainBar }
    }

    // ── الجزيرة: تُنشأ فقط عند اختيار نمط "جزيرة" ──
    LazyLoader {
        id: islandLoader
        active: SettingsManager._ready && SettingsManager.barStyle === "island"
        component: DynamicIsland {}
    }
    PolkitAgent {}

    

    LazyLoader {
        //loading: true
        active: SettingsManager._ready && SettingsManager.barStyle === "bar"
        component: NotificationPopup { id: globalNotificationPopup }
    }

    LazyLoader {
        //loading: true
        active:  SettingsManager.dockEnabled
        component: DockWindow { id: _dock }
    }

    LazyLoader {
        loading: true
        component: Overview {}
    }

    LazyLoader {
        loading: true
        component: LockScreen {}
    }

    /*LazyLoader {
        loading: true
        component: PolkitAgent {}
    }*/

    LazyLoader {
        loading: true
        component: ScreenCapture {}
    }

    LazyLoader {
        active: SettingsManager._ready && SettingsManager.barStyle === "bar"
        component: OsdWindow {}
    }

    LazyLoader {
        loading: true
        component: M3RecentsPanel { id: recentAppsWindow }
    }

    /*LazyLoader {
        loading: true
        component: DesktopEntryInstaller {}
    }*/
    LazyLoader {
        loading: true
        component: DesktopBackground {}
    }

    /*LazyLoader {
        loading: true
        component: DynamicIsland {}
    }*/

    LazyLoader {
        loading: true
        component: PowerMenuWindow {}
    }
    LazyLoader {
        id: settingsLoader
        loading: false

        SettingsPopup { id: settingsPopup }
    }

    LazyLoader {
        id: virtualKb
        loading: true
        component: VirtualKeyboard {}
    }
    
}