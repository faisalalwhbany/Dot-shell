//BatteryManager.qml
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower


Singleton {
    id: batteryManager


    // ==================== بيانات البطارية ====================

    readonly property var batteryDevice: UPower.devices.values
        .find(device => device.isLaptopBattery) ?? UPower.displayDevice

    readonly property int percentage: batteryDevice
        ? Math.round(batteryDevice.percentage * 100) : 0

    readonly property bool isCharging: batteryDevice
        ? batteryDevice.state === UPowerDeviceState.Charging : false

    readonly property bool isDischarging: batteryDevice
        ? batteryDevice.state === UPowerDeviceState.Discharging : false

    readonly property bool isFullyCharged: batteryDevice
        ? batteryDevice.state === UPowerDeviceState.FullyCharged : false

    readonly property bool isCritical: percentage > 0 && percentage <= 10 && !isCharging
    readonly property bool isLow:      percentage > 0 && percentage <= 25 && !isCharging


    // ==================== البيانات التفصيلية (shell) ====================

    property real   batteryHealth:   0
    property int    batteryCycles:   0
    property string batteryModel:    "—"
    property string batteryMfr:      "—"
    property string batteryTech:     "—"
    property real   batteryWatts:    0
    property real   batteryWhFull:   0
    property real   batteryWhNow:    0
    property real   batteryWhDesign: 0
    property int    batteryTemp:     0
    property real   batteryVoltage:  0


    // ==================== وقت البطارية المتبقي ====================

    readonly property int timeToEmpty: batteryDevice
        ? Math.round(batteryDevice.timeToEmpty / 60) : -1

    readonly property int timeToFull: batteryDevice
        ? Math.round(batteryDevice.timeToFull / 60) : -1

    readonly property string timeRemainingText: {
        if (isFullyCharged) return qsTr("مشحونة بالكامل")
        if (isCharging && timeToFull > 0) {
            const h = Math.floor(timeToFull / 60)
            const m = timeToFull % 60
            return h > 0
                ? qsTr("%1 س %2 د للشحن الكامل").arg(h).arg(m)
                : qsTr("%1 د للشحن الكامل").arg(m)
        }
        if (isDischarging && timeToEmpty > 0) {
            const h = Math.floor(timeToEmpty / 60)
            const m = timeToEmpty % 60
            return h > 0
                ? qsTr("%1 س %2 د متبقية").arg(h).arg(m)
                : qsTr("%1 د متبقية").arg(m)
        }
        return qsTr("جاري الحساب...")
    }


    // ==================== أيقونة البطارية ====================

    // ==================== أيقونة البطارية (نسخة آمنة) ====================
    readonly property string batteryIcon: {

        if (isFullyCharged || (isCharging && percentage === 100))

        return "battery-full-charged-symbolic"

        if (isCharging) {

        if (percentage >= 90) return "battery-full-charging-symbolic"

        if (percentage >= 60) return "battery-good-charging-symbolic"

        if (percentage >= 30) return "battery-low-charging-symbolic"

        return "battery-caution-charging-symbolic"

        }

        if (percentage >= 90) return "battery-full-symbolic"

        if (percentage >= 60) return "battery-good-symbolic"

        if (percentage >= 30) return "battery-low-symbolic"

        if (percentage >= 10) return "battery-caution-symbolic"

        return "battery-empty-symbolic"

    }


    // ==================== منطق أوضاع الطاقة ====================

    readonly property var    powerProfiles:     PowerProfiles
    readonly property bool   profilesAvailable: powerProfiles !== null && powerProfiles !== undefined

    readonly property string currentProfile: {
        if (!powerProfiles) return "balanced"
        switch (powerProfiles.profile) {
            case PowerProfile.Performance: return "performance"
            case PowerProfile.PowerSaver:  return "power-saver"
            default:                       return "balanced"
        }
    }

    function setProfile(profileStr) {
        if (!profilesAvailable) {
            console.warn("BatteryManager: PowerProfiles غير متاح")
            return
        }
        switch (profileStr) {
            case "performance": powerProfiles.profile = PowerProfile.Performance; break
            case "power-saver": powerProfiles.profile = PowerProfile.PowerSaver;  break
            default:            powerProfiles.profile = PowerProfile.Balanced;    break
        }
    }

    function cycleProfile() {
        if (!profilesAvailable) return
        switch (powerProfiles.profile) {
            case PowerProfile.Performance: powerProfiles.profile = PowerProfile.PowerSaver;  break
            case PowerProfile.Balanced:    powerProfiles.profile = PowerProfile.Performance; break
            case PowerProfile.PowerSaver:  powerProfiles.profile = PowerProfile.Balanced;    break
        }
    }


    // ==================== جلب البيانات التفصيلية ====================

    function fetchDetails() {
        detailsProc.running = false
        detailsProc.running = true
    }

    Process {
        id: detailsProc
        running: false
        command: ["bash", "-c",
            "bat=$(ls /sys/class/power_supply/ | grep -i bat | head -1); " +
            "[ -z \"$bat\" ] && echo 'no_battery' && exit; " +
            "base=\"/sys/class/power_supply/$bat\"; " +

            "energy_full=$(cat $base/energy_full 2>/dev/null || cat $base/charge_full 2>/dev/null || echo 0); " +
            "energy_now=$(cat $base/energy_now 2>/dev/null || cat $base/charge_now 2>/dev/null || echo 0); " +
            "energy_design=$(cat $base/energy_full_design 2>/dev/null || cat $base/charge_full_design 2>/dev/null || echo 0); " +
            "power_now=$(cat $base/power_now 2>/dev/null || echo 0); " +
            "current_now=$(cat $base/current_now 2>/dev/null || echo 0); " +
            "voltage_now=$(cat $base/voltage_now 2>/dev/null || echo 0); " +

            // درجة الحرارة
            "temp=0; " +
            "for f in /sys/class/hwmon/hwmon*/temp*_input; do " +
            "  label=$(cat ${f%_input}_label 2>/dev/null | tr '[:upper:]' '[:lower:]'); " +
            "  case \"$label\" in *bat*|*acpi*) v=$(cat $f 2>/dev/null); temp=$((v/1000)) ;; esac; " +
            "done; " +

            "cycles=$(cat $base/cycle_count 2>/dev/null || echo 0); " +
            "model=$(cat $base/model_name 2>/dev/null || echo 'Unknown'); " +
            "manufacturer=$(cat $base/manufacturer 2>/dev/null || echo 'Unknown'); " +
            "technology=$(cat $base/technology 2>/dev/null || echo 'Unknown'); " +

            // صحة البطارية
            "health=0; " +
            "[ \"$energy_design\" -gt 0 ] && " +
            "health=$(awk \"BEGIN{printf \\\"%.1f\\\", ($energy_full/$energy_design)*100}\"); " +

            // الواط الحالي
            "watts=0; " +
            "if [ \"$power_now\" -gt 0 ]; then " +
            "  watts=$(awk \"BEGIN{printf \\\"%.2f\\\", $power_now/1000000}\"); " +
            "elif [ \"$current_now\" -gt 0 ] && [ \"$voltage_now\" -gt 0 ]; then " +
            "  watts=$(awk \"BEGIN{printf \\\"%.2f\\\", ($current_now*$voltage_now)/1000000000000}\"); " +
            "fi; " +

            "wh_full=$(awk \"BEGIN{printf \\\"%.1f\\\", $energy_full/1000000}\" 2>/dev/null || echo 0); " +
            "wh_now=$(awk  \"BEGIN{printf \\\"%.1f\\\", $energy_now/1000000}\"  2>/dev/null || echo 0); " +
            "wh_design=$(awk \"BEGIN{printf \\\"%.1f\\\", $energy_design/1000000}\" 2>/dev/null || echo 0); " +
            "voltage_v=$(awk \"BEGIN{printf \\\"%.2f\\\", $voltage_now/1000000}\" 2>/dev/null || echo 0); " +

            "echo \"$health|$cycles|$model|$manufacturer|$technology|$watts|$wh_full|$wh_now|$wh_design|$temp|$voltage_v\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line || line === "no_battery") return
                const p = line.split("|")
                if (p.length < 11) return
                batteryManager.batteryHealth   = parseFloat(p[0])  || 0
                batteryManager.batteryCycles   = parseInt(p[1])    || 0
                batteryManager.batteryModel    = p[2]
                batteryManager.batteryMfr      = p[3]
                batteryManager.batteryTech     = p[4]
                batteryManager.batteryWatts    = parseFloat(p[5])  || 0
                batteryManager.batteryWhFull   = parseFloat(p[6])  || 0
                batteryManager.batteryWhNow    = parseFloat(p[7])  || 0
                batteryManager.batteryWhDesign = parseFloat(p[8])  || 0
                batteryManager.batteryTemp     = parseInt(p[9])    || 0
                batteryManager.batteryVoltage  = parseFloat(p[10]) || 0
            }
        }
    }

    // تحديث كل 5 ثوان
    Timer {
        interval: 5000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: batteryManager.fetchDetails()
    }


    // ==================== إشارات مخصصة ====================

    signal criticalBatteryAlert(int level)
    signal profileChanged(string profile)

    onCurrentProfileChanged: profileChanged(currentProfile)

    property bool _wasNotCritical: true

    property var _criticalWatch: Binding {
        when: isCritical && batteryManager._wasNotCritical
        value: {
            batteryManager.criticalBatteryAlert(percentage)
            batteryManager._wasNotCritical = false
            return false
        }
        restoreMode: Binding.RestoreBindingOrValue
    }

    property var _resetCritical: Binding {
        when: !isCritical
        value: { batteryManager._wasNotCritical = true; return true }
        restoreMode: Binding.RestoreBindingOrValue
    }

    property var _sync: Connections {
        target: batteryManager.powerProfiles
        ignoreUnknownSignals: true
        function onProfileChanged() {}
    }
}
