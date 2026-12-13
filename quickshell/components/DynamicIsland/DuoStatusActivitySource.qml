// DuoStatusActivitySource.qml
// نشاط "الحالة الموحّدة" بأسلوب iPhone Duo + Material Symbols
// يغذي الحلقة والوضع الموسع بأسماء أيقونات Material Symbols مباشرة.

import QtQuick
import Quickshell.Networking
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "duo.status"
    property bool alwaysVisible: true

    readonly property bool chargerActive: BatteryManager.isCharging || BatteryManager.isFullyCharged
    readonly property bool fullyCharged: BatteryManager.isFullyCharged ?? false

    readonly property string networkType: NetworkManager.ethConnected
        ? "ethernet"
        : (NetworkManager.connected ? "wifi" : "none")

    readonly property int signalStrength: {
        if (NetworkManager.ethConnected) return 4
        if (!NetworkManager.connected) return 0
        const s = NetworkManager.strength ?? 0
        if (s > 75) return 4
        if (s > 50) return 3
        if (s > 25) return 2
        if (s > 0) return 1
        return 0
    }

    // إرجاع اسم أيقونة Material Symbols للشبكة
    readonly property string networkIcon: {
        if (NetworkManager.ethConnected) return "lan"
        if (!Networking.wifiEnabled) return "wifi_off"
        if (!NetworkManager.connected) return "wifi_find"

        switch (source.signalStrength) {
            case 4: return "wifi"
            case 3: return "network_wifi_3_bar"
            case 2: return "network_wifi_2_bar"
            case 1: return "network_wifi_1_bar"
            default: return "wifi_off"
        }
    }

    // إرجاع اسم أيقونة Material Symbols للبطارية حسب النسبة والشحن
    readonly property string batteryIcon: {
        if (source.chargerActive) return "battery_charging_full"
        if (BatteryManager.isCritical || BatteryManager.percentage <= 15) return "battery_alert"
        const p = BatteryManager.percentage
        if (p >= 95) return "battery_full"
        if (p >= 80) return "battery_6_bar"
        if (p >= 65) return "battery_5_bar"
        if (p >= 50) return "battery_4_bar"
        if (p >= 35) return "battery_3_bar"
        if (p >= 20) return "battery_2_bar"
        return "battery_1_bar"
    }

    readonly property string networkLabel: {
        if (NetworkManager.ethConnected) return "إيثرنت متصل"
        if (NetworkManager.connected) {
            const ssid = NetworkManager.ssid || NetworkManager.activeName || NetworkManager.networkName || ""
            return ssid !== "" ? ssid : "واي فاي متصل"
        }
        if (!Networking.wifiEnabled) return "الواي فاي مغلق"
        return "غير متصل"
    }

    readonly property string batteryStatusText: {
        if (source.fullyCharged) return "مشحونة بالكامل"
        if (BatteryManager.isCharging) return "جاري الشحن"
        if (BatteryManager.isCritical) return "البطارية حرجة"
        if (BatteryManager.percentage <= 20) return "البطارية منخفضة"
        return "تعمل على البطارية"
    }

    readonly property var snapshot: source.alwaysVisible ? {
        id: source.activityId,
        kind: "duoStatus",
        persistent: false,
        priority: 4,
        dismissible: false,
        title: "الحالة",
        subtitle: BatteryManager.percentage + "%",
        progress: Math.max(0, Math.min(1, BatteryManager.percentage / 100)),
        meta: {
            percentage: BatteryManager.percentage,
            charging: source.chargerActive,
            fullyCharged: source.fullyCharged,
            low: BatteryManager.isCritical || BatteryManager.percentage <= 20,
            batteryStatus: source.batteryStatusText,
            batteryIcon: source.batteryIcon,
            networkType: source.networkType,
            networkLabel: source.networkLabel,
            signalStrength: source.signalStrength,
            networkIcon: source.networkIcon
        }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    onAlwaysVisibleChanged: if (!alwaysVisible) registry.end(activityId)

    Component.onCompleted: if (snapshot) registry.publish(snapshot)
}