// Battery.qml
import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.components.overview.common.widgets

BarPill {
    id: batteryRoot

    readonly property int    cap:             BatteryManager.percentage
    readonly property bool   isChargingState: BatteryManager.isCharging
    readonly property bool   isFullyCharged:  BatteryManager.isFullyCharged
    readonly property bool   isCritical:      BatteryManager.isCritical
    readonly property bool   isLow:           BatteryManager.isLow
    readonly property string profile:         BatteryManager.currentProfile

    isCharging: isChargingState || isFullyCharged
    isError:    isCritical
    isWarning:  isLow && !isCritical
    isActive:   !isChargingState && !isFullyCharged && !isCritical && !isLow

    implicitWidth: pillRow.implicitWidth + 24

    // ===== تتبع الإشعارات =====
    property bool notified20:   false
    property bool notified10:   false
    property bool notifiedFull: false

    function sendNotification(title, body, icon, urgency) {
        Quickshell.execDetached([
            "notify-send",
            "-a", "إدارة البطارية",
            "-i", icon,
            "-u", urgency,
            title, body
        ])
    }

    onCapChanged:             checkBatteryState()
    onIsChargingStateChanged: checkBatteryState()

    function checkBatteryState() {
        if (cap <= 0) return

        if (isChargingState) {
            if (cap > 20) notified20 = false
            if (cap > 10) notified10 = false

            if ((cap === 100 || isFullyCharged) && !notifiedFull) {
                if (SettingsManager.batteryLowAlert)
                    sendNotification(
                        "اكتمل الشحن",
                        "البطارية ممتلئة بنسبة 100%",
                        "battery-full-charged", "normal"
                    )
                notifiedFull = true
            }
        } else {
            if (cap < 100 && !isFullyCharged) notifiedFull = false

            if (cap <= SettingsManager.batteryLowThreshold && cap > 10 && !notified20) {
                if (SettingsManager.batteryLowAlert)
                    sendNotification(
                        "انخفاض البطارية",
                        "مستوى البطارية وصل إلى " + cap + "%",
                        "battery-low", "normal"
                    )
                notified20 = true
            }

            if (cap <= 10 && !notified10) {
                if (SettingsManager.batteryCriticalAlert)
                    sendNotification(
                        "تحذير: البطارية ضعيفة جداً",
                        "مستوى البطارية " + cap + "% فقط! يرجى توصيل الشاحن فوراً.",
                        "battery-empty", "critical"
                    )
                notified10 = true
                notified20 = true
            }

            // التحوّل التلقائي لوضع التوفير
            if (SettingsManager.autoSaveMode
                    && BatteryManager.profilesAvailable
                    && cap <= SettingsManager.autoSaveThreshold
                    && BatteryManager.currentProfile !== "power-saver") {
                BatteryManager.setProfile("power-saver")
            }
        }
    }

    Component.onCompleted: checkBatteryState()

    // ===== دوال مساعدة =====
    function profileIcon() {
        if (profile === "performance") return "󰓅"
        if (profile === "power-saver") return "󰌪"
        return "󰗑"
    }

    function profileAccent() {
        if (profile === "performance") return "#ff6b6b"
        if (profile === "power-saver") return "#69db7c"
        return derivedFg
    }

    function mapBatteryIcon(name) {
        if (!name) return "󰂑"
        if (name.includes("full-charged"))     return "󰂄"
        if (name.includes("full-charging"))    return "󰂅"
        if (name.includes("good-charging"))    return "󰂊"
        if (name.includes("low-charging"))     return "󰂆"
        if (name.includes("caution-charging")) return "󰢜"
        if (name.includes("full"))             return "󰁹"
        if (name.includes("good"))             return "󰁿"
        if (name.includes("low"))              return "󰁻"
        if (name.includes("caution"))          return "󰁺"
        if (name.includes("empty"))            return "󰂃"
        return "󰂑"
    }

    // ===== التلميح =====
    BarTooltip {
        id:        batteryTip
        callerItem: batteryRoot
        showDelay:  500
        text: {
            if (BatteryManager.isFullyCharged) return "󰂄  مشحونة بالكامل"
            if (BatteryManager.isCharging)     return "󱐋  " + BatteryManager.timeRemainingText
            return "󰁹  " + BatteryManager.timeRemainingText
        }
    }
    onHoveredChanged: hovered ? batteryTip.show() : batteryTip.hide()

    // ===== نافذة الطاقة (Lazy Loading) =====
    Loader {
        id: popLoader
        active: false           // عدم التحميل عند تشغيل البرنامج
        asynchronous: true      // التحميل في الخلفية لمنع تجميد الواجهة

        sourceComponent: Component {
            PowerPopup {
                batteryRef: BatteryManager
                callerItem: batteryRoot
            }
        }

        onLoaded: {
            // بمجرد انتهاء البناء (بعد الضغطة الأولى)، نقوم بفتح النافذة
            if (item) {
                item.isOpen = true
            }
        }
    }

    onClicked: function(mouse) {
        batteryTip.hide()
        
        if (!popLoader.active) {
            // الضغطة الأولى: تفعيل بناء النافذة
            popLoader.active = true
        } else if (popLoader.status === Loader.Ready && popLoader.item) {
            // الضغطات اللاحقة: التبديل بين إظهار وإخفاء النافذة الموجودة مسبقاً
            popLoader.item.isOpen = !popLoader.item.isOpen
        }
    }

    // ===== Connections =====
    /*Connections {
        target: BatteryManager
        function onCriticalBatteryAlert(level) {
            console.warn("تحذير: بطارية حرجة عند", level + "%")
        }
    }*/

    // ===== المحتوى =====
    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 5

        // أيقونة وضع الطاقة
        Text {
            id:               profileIconText
            Layout.alignment: Qt.AlignVCenter
            visible:          BatteryManager.profilesAvailable
            text:             profileIcon()
            font.pixelSize:   13
            color:            profileAccent()
            Behavior on color { ColorAnimation { duration: 250 } }

            SequentialAnimation on scale {
                id: profileChangeAnim; running: false
                NumberAnimation { to: 0.6; duration: 100; easing.type: Easing.InCubic }
                NumberAnimation { to: 1.0; duration: 200; easing.type: Easing.OutBack; easing.overshoot: 3 }
            }

            Connections {
                target: BatteryManager
                function onProfileChanged() { profileChangeAnim.restart() }
            }
        }

        // أيقونة البطارية
        Text {
            id:               batteryIconText
            Layout.alignment: Qt.AlignVCenter
            text:             mapBatteryIcon(BatteryManager.batteryIcon)
            font.pixelSize:   16
            color:            batteryRoot.derivedFg
            Behavior on color { ColorAnimation { duration: 300 } }

            // نبض أثناء الشحن
            SequentialAnimation on scale {
                running: batteryRoot.isChargingState
                loops:   Animation.Infinite
                NumberAnimation { to: 1.1; duration: 800; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                onStopped: batteryIconText.scale = 1.0
            }

            // وميض عند الحرج
            SequentialAnimation on opacity {
                running: batteryRoot.isCritical && !batteryRoot.isChargingState
                loops:   Animation.Infinite
                NumberAnimation { to: 0.3; duration: 650; easing.type: Easing.InOutQuad }
                NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutQuad }
                onStopped: batteryIconText.opacity = 1.0
            }
        }

        // النسبة المئوية
        Text {
            Layout.alignment: Qt.AlignVCenter
            visible:          SettingsManager.showBatteryPct
            text:             cap + "%"
            font.pixelSize:   12
            font.weight:      Font.DemiBold
            color:            batteryRoot.derivedFg
            Behavior on color { ColorAnimation { duration: 300 } }
            Behavior on text {
                SequentialAnimation {
                    NumberAnimation { target: parent; property: "opacity"; to: 0.3; duration: 80  }
                    NumberAnimation { target: parent; property: "opacity"; to: 1.0; duration: 150 }
                }
            }
        }
    }
}