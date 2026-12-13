// LeftSection.qml
import QtQuick
import QtQuick.Layouts
import qs.themes
import qs.services
import qs.components.AppsLauncher
import "."
import qs.components.Bar.modules
import qs.components.Settings

RowLayout {
    id:      leftSectionRoot
    spacing: 12

    // ✅ زر اللانشر
    LauncherButton {
        visible:     SettingsManager.showLauncher
        iconSource:  "󰀻"
    }

    // ✅ مساحات العمل
    Workspaces {
        visible: SettingsManager.showWorkspaces
    }

    // ✅ صينية النظام
    SystemTray {
        visible:      SettingsManager.showTray
        parentWindow: mainBar
    }

    // ✅ شريط المهام
    TaskBar {
        visible: SettingsManager.showTaskbar
    }

    Rectangle {
        width:   1; height: 16
        color:   Theme.m3_outline
        opacity: 0.2
        visible: SettingsManager.showMedia && mediaPlayerModule.visible
    }

    // ✅ مشغل الوسائط
    MediaPlayer {
        id:      mediaPlayerModule
        visible: SettingsManager.showMedia
    }

    BarContent {}

    /*Rectangle {
        width: 36
        height: 36
        radius: 18
        color: recentAppsMouse.containsMouse ? Theme.m3_surfaceContainerHigh : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
        
        // الأيقونة (استخدمت أيقونة المربعات المتداخلة من Nerd Fonts)
        Text {
            anchors.centerIn: parent
            text: "󰕰" 
            font.pixelSize: 18
            color: recentAppsMouse.containsMouse ? Theme.m3_primary : Theme.m3_onSurface
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        MouseArea {
            id: recentAppsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                // استدعاء نافذة المهام التي أنشأناها مسبقاً
                // قم بتغيير 'recentAppsWindow' إلى الـ id الفعلي للنافذة في ملفك الرئيسي (main.qml)
                recentAppsWindow.visible = !recentAppsWindow.visible
            }
        }
    }*/
}
