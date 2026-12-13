// LauncherButton.qml
import QtQuick
import Quickshell
import qs.themes 1.0
import qs.components.Bar.modules

BarPill {
    id: root

    property string iconSource: "󰀻"

    readonly property bool isOpen: launcherLoader.item ? launcherLoader.item.visible : false

    implicitWidth: 44
    pillHeight:    40
    pillRadius:    14
    isActive:      root.isOpen

    onClicked: {
        if (!launcherLoader.item) {
            // الوصول إلى .item يفرض إنهاء التحميل فورًا إن لم يكتمل بعد،
            // وإن كان loading: true فسيكون التحميل شبه جاهز عمليًا
            launcherLoader.loading = true
        }
        if (launcherLoader.item)
            launcherLoader.item.visible = !launcherLoader.item.visible
    }

    Text {
        anchors.centerIn: parent
        text:           root.iconSource
        font.pixelSize: 20
        color:          root.isOpen ? Theme.m3_onSecondaryContainer : root.derivedFg

        rotation: root.isOpen ? 45 : 0
        Behavior on rotation {
            NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
        }
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    // ✅ LazyLoader: مخصص للنوافذ المستقلة (Window-derived) بعكس Loader العادي
    LazyLoader {
        id: launcherLoader
        loading: false   // لا تحميل عند إقلاع الشريط، فقط عند أول نقرة

        LauncherWindow {}
    }
}