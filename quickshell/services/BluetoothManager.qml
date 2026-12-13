// BluetoothManager.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import qs.themes 1.0

Singleton {
    id: root

    // ===== الخصائص الأساسية =====
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false

    // ===== حالة طلب الاقتران النشط =====
    // شكل الكائن: { type: "confirm"|"pin"|"passkey"|"authorize"|"display", name: "", address: "", passkey: "123456" }
    property var pairingRequest: null
    readonly property bool hasPairingRequest: pairingRequest !== null

    // ===== وكيل الاقتران (BlueZ D-Bus Agent) =====
    Process {
        id: agentProc
        running: root.enabled
        command: ["python3", Quickshell.shellPath("scripts/bt-agent.py")]

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (line) => {
                const raw = line.trim();
                if (!raw)
                    return;
                try {
                    const msg = JSON.parse(raw);
                    if (msg.event === "request" || msg.event === "display") {
                        root.pairingRequest = msg;
                        root.sendPairingNotification(msg);
                    } else if (msg.event === "cleared") {
                        root.pairingRequest = null;
                    }
                } catch (e) {}
            }
        }

        onExited: {
            root.pairingRequest = null;
            if (root.enabled)
                agentRestartTimer.start();
        }
    }

    Timer {
        id: agentRestartTimer
        interval: 2000
        onTriggered: {
            if (root.enabled && !agentProc.running)
                agentProc.running = true;
        }
    }

    // إرسال إشعار نظام تفاعلي عند طلب الاقتران
    Process {
        id: notifyPairingProc
        property string targetAddr: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const res = this.text.trim();
                if (res === "accept")
                    root.acceptPairing("");
                else if (res === "reject")
                    root.rejectPairing();
            }
        }
    }

    function sendPairingNotification(req) {
        const title = "طلب اقتران بلوتوث • " + (req.name || "جهاز غير معروف");
        const body = req.passkey
                     ? `رمز التأكيد: <b>${req.passkey}</b>\nتأكد من تطابق الرمز على الجهازين`
                     : "يرغب هذا الجهاز في الاقتران بحاسوبك";

        notifyPairingProc.running = false;
        notifyPairingProc.command = [
            "notify-send",
            "-a", "Bluetooth",
            "-i", "bluetooth",
            "-u", "critical",
            "-t", "30000",
            "-A", "accept=تأكيد الاقتران",
            "-A", "reject=رفض",
            title,
            body
        ];
        notifyPairingProc.running = true;
    }

    function acceptPairing(pin) {
        if (!agentProc.running)
            return;
        agentProc.write(JSON.stringify({ "action": "accept", "pin": pin || "" }) + "\n");
        root.pairingRequest = null;
    }

    function rejectPairing() {
        if (!agentProc.running)
            return;
        agentProc.write(JSON.stringify({ "action": "reject" }) + "\n");
        root.pairingRequest = null;
    }

    // ===== حالة الاتصال =====
    readonly property bool connected: {
        if (!adapter || !adapter.devices)
            return false;

        let isConnected = false;
        adapter.devices.values.forEach((dev) => {
            if (dev && dev.connected)
                isConnected = true;
        });
        return isConnected;
    }

    readonly property var connectedDevice: {
        if (!adapter || !adapter.devices)
            return null;

        return adapter.devices.values.find((dev) => {
            return dev && dev.connected;
        }) ?? null;
    }

    // ===== قوائم الأجهزة =====
    readonly property var pairedDevices: {
        if (!adapter || !adapter.devices)
            return [];

        return adapter.devices.values.filter((dev) => {
            return dev && (dev.paired || dev.trusted);
        });
    }

    readonly property var allDevices: {
        if (!adapter || !adapter.devices)
            return [];

        return adapter.devices.values.filter((dev) => {
            return dev !== null;
        });
    }

    readonly property var devicesWithBattery: {
        if (!adapter || !adapter.devices)
            return [];

        return adapter.devices.values.filter((dev) => {
            return dev && dev.batteryAvailable && dev.battery > 0;
        });
    }

    // ===== معلومات الجهاز المتصل =====
    readonly property string deviceName: {
        if (!enabled)
            return "Off";

        if (connected && connectedDevice)
            return connectedDevice.name || "Unknown";

        return "On";
    }

    readonly property string icon: {
        if (!enabled)
            return "󰂲";

        if (connected)
            return "󰂱";

        return "󰂯";
    }

    // ===== البطارية =====
    readonly property bool batteryAvailable: {
        return connected && connectedDevice ? (connectedDevice.batteryAvailable ?? false) : false;
    }
    readonly property real batteryLevel: batteryAvailable ? (connectedDevice.battery ?? 0) : 0
    readonly property int batteryPercent: Math.round(batteryLevel * 100)
    readonly property string batteryIcon: {
        if (!batteryAvailable)
            return "";
        if (batteryPercent >= 90)
            return "󰥈";
        if (batteryPercent >= 70)
            return "󰥆";
        if (batteryPercent >= 50)
            return "󰥄";
        if (batteryPercent >= 30)
            return "󰥂";
        return "󰤾";
    }
    readonly property color batteryColor: {
        if (!batteryAvailable)
            return "transparent";
        if (batteryPercent >= 50)
            return "#A3BE8C";
        if (batteryPercent >= 20)
            return "#EBCB8B";
        return "#BF616A";
    }

    // ===== الكودك الصوتي =====
    property var deviceCodecs: ({})

    property var codecProc
    codecProc: Process {
        property string cardName: ""
        property string deviceAddress: ""
        property bool parsingCard: false
        property string detectedCodec: ""
        property var availableCodecs: []

        command: ["pactl", "list", "cards"]
        onExited: (exitCode) => {
            if (exitCode === 0 && detectedCodec && deviceAddress)
                root.updateDeviceCodec(deviceAddress, detectedCodec);

            parsingCard = false;
            detectedCodec = "";
            availableCodecs = [];
            deviceAddress = "";
        }

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                const line = data.trim();
                const proc = codecProc;
                if (line.includes(`Name: ${proc.cardName}`)) {
                    proc.parsingCard = true;
                    return;
                }
                if (proc.parsingCard && line.startsWith("Name: ") && !line.includes(proc.cardName)) {
                    proc.parsingCard = false;
                    return;
                }
                if (!proc.parsingCard)
                    return;

                if (line.startsWith("Active Profile:")) {
                    const profile = line.split(": ")[1] || "";
                    const active = proc.availableCodecs.find((c) => c.profile === profile);
                    if (active)
                        proc.detectedCodec = active.name;
                    return;
                }
                if (line.includes("codec") && line.includes("available: yes")) {
                    const parts = line.split(": ");
                    if (parts.length < 2)
                        return;

                    const profile = parts[0].trim();
                    const desc = parts[1];
                    const match = desc.match(/codec ([^\)\s]+)/i);
                    const codecName = match ? match[1].toUpperCase() : "UNKNOWN";
                    const info = root.getCodecInfo(codecName);
                    if (!proc.availableCodecs.some((c) => c.profile === profile)) {
                        const arr = proc.availableCodecs.slice();
                        arr.push({
                            "name": info.name,
                            "profile": profile,
                            "description": info.description,
                            "color": info.color
                        });
                        proc.availableCodecs = arr;
                    }
                }
            }
        }
    }

    property var codecSwitchProc
    codecSwitchProc: Process {
        property string cardName: ""
        property string profile: ""
        property var callback: null

        command: ["pactl", "set-card-profile", cardName, profile]
        onExited: (exitCode) => {
            if (callback)
                callback(exitCode === 0);
            callback = null;
            if (exitCode === 0 && root.adapter && root.adapter.devices)
                root.adapter.devices.values.forEach((dev) => {
                    if (dev && root.getCardName(dev) === cardName)
                        Qt.callLater(() => root.refreshCodec(dev));
                });
        }
    }

    // ===== أيقونة نوع الجهاز =====
    function getDeviceIcon(device) {
        if (!device)
            return "󰂯";

        const name = (device.name || "").toLowerCase();
        const icon = (device.icon || "").toLowerCase();
        const audioKeywords = ["headset", "audio", "headphone", "airpod", "earphone", "buds"];
        if (audioKeywords.some((k) => icon.includes(k) || name.includes(k)))
            return "󰋋";
        if (icon.includes("mouse") || name.includes("mouse"))
            return "󰍽";
        if (icon.includes("keyboard") || name.includes("keyboard"))
            return "󰌌";
        const phoneKeywords = ["phone", "iphone", "android", "samsung", "pixel"];
        if (phoneKeywords.some((k) => icon.includes(k) || name.includes(k)))
            return "󰄜";
        if (icon.includes("watch") || name.includes("watch"))
            return "󰽰";
        if (icon.includes("speaker") || name.includes("speaker"))
            return "󰓃";
        if (icon.includes("display") || name.includes("tv"))
            return "󰟾";
        if (icon.includes("joystick") || name.includes("controller") || name.includes("gamepad"))
            return "󰊖";
        return "󰂯";
    }

    // ===== ترتيب الأجهزة =====
    function sortDevices(devices) {
        return devices.slice().sort((a, b) => {
            if (a.connected && !b.connected)
                return -1;
            if (!a.connected && b.connected)
                return 1;
            if (a.paired && !b.paired)
                return -1;
            if (!a.paired && b.paired)
                return 1;
            return (a.name || "").localeCompare(b.name || "");
        });
    }

    // ===== قوة الإشارة =====
    function getSignalStrength(device) {
        if (!device || !device.signalStrength || device.signalStrength <= 0)
            return "";
        const s = device.signalStrength;
        if (s >= 80) return "ممتازة";
        if (s >= 60) return "جيدة";
        if (s >= 40) return "متوسطة";
        if (s >= 20) return "ضعيفة";
        return "ضعيفة جداً";
    }

    function getSignalIcon(device) {
        if (!device || !device.signalStrength || device.signalStrength <= 0)
            return "󰤫";
        const s = device.signalStrength;
        if (s >= 80) return "󰤨";
        if (s >= 60) return "󰤥";
        if (s >= 40) return "󰤢";
        if (s >= 20) return "󰤟";
        return "󰤫";
    }

    // ===== حالة الجهاز =====
    function isDeviceBusy(device) {
        if (!device)
            return false;
        return device.pairing || device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting;
    }

    function getDeviceStatus(device) {
        if (!device)
            return "";
        if (device.connected)
            return "متصل";
        if (device.pairing)
            return "جارٍ الاقتران...";
        if (device.state === BluetoothDeviceState.Connecting)
            return "جارٍ الاتصال...";
        if (device.state === BluetoothDeviceState.Disconnecting)
            return "جارٍ القطع...";
        if (device.paired)
            return "مقترن";
        return "غير متصل";
    }

    // ===== الاتصال والاقتران =====
    function connectDevice(device) {
        if (!device)
            return;

        device.trusted = true;
        if (!device.paired) {
            device.pair();
        }
        device.connect();
    }

    function disconnectDevice(device) {
        if (!device)
            return;
        device.disconnect();
    }

    function toggleDevice(device) {
        if (!device)
            return;
        device.connected ? disconnectDevice(device) : connectDevice(device);
    }

    function toggleBluetooth() {
        if (!adapter)
            return;
        adapter.enabled = !adapter.enabled;
    }

    function startDiscovery() {
        if (!adapter || !adapter.enabled)
            return;
        adapter.discovering = true;
    }

    function stopDiscovery() {
        if (!adapter)
            return;
        adapter.discovering = false;
    }

    // ===== البطارية لأي جهاز =====
    function getDeviceBatteryIcon(device) {
        if (!device || !device.batteryAvailable)
            return "";
        const p = Math.round((device.battery ?? 0) * 100);
        if (p >= 90) return "󰥈";
        if (p >= 70) return "󰥆";
        if (p >= 50) return "󰥄";
        if (p >= 30) return "󰥂";
        return "󰤾";
    }

    function getDeviceBatteryColor(device) {
        if (!device || !device.batteryAvailable)
            return "transparent";
        const p = Math.round((device.battery ?? 0) * 100);
        if (p >= 50) return "#A3BE8C";
        if (p >= 20) return "#EBCB8B";
        return "#BF616A";
    }

    function getDeviceBatteryPercent(device) {
        if (!device || !device.batteryAvailable)
            return 0;
        return Math.round((device.battery ?? 0) * 100);
    }

    // ===== معرّف البطاقة الصوتية =====
    function getCardName(device) {
        if (!device || !device.address)
            return "";
        return `bluez_card.${device.address.replace(/:/g, "_")}`;
    }

    function updateDeviceCodec(address, codec) {
        deviceCodecs[address] = codec;
        deviceCodecsChanged();
    }

    function getCurrentCodec(device) {
        if (!device || !device.address)
            return "";
        return deviceCodecs[device.address] || "";
    }

    function getCodecInfo(codecName) {
        const key = codecName.replace(/-/g, "_").toUpperCase();
        const map = {
            "LDAC":    { "name": "LDAC",    "description": "أعلى جودة",               "color": "#A3BE8C" },
            "APTX_HD": { "name": "aptX HD", "description": "جودة عالية",              "color": "#88C0D0" },
            "APTX":    { "name": "aptX",    "description": "جودة جيدة • تأخير منخفض", "color": "#88C0D0" },
            "AAC":     { "name": "AAC",     "description": "جودة متوازنة",            "color": "#81A1C1" },
            "SBC_XQ":  { "name": "SBC-XQ",  "description": "SBC محسّن",               "color": "#81A1C1" },
            "SBC":     { "name": "SBC",     "description": "جودة أساسية",             "color": "#9E9E9E" },
            "MSBC":    { "name": "mSBC",    "description": "مُحسَّن للصوت",           "color": "#9E9E9E" },
            "CVSD":    { "name": "CVSD",    "description": "كودك كلام أساسي",         "color": "#9E9E9E" }
        };
        return map[key] || { "name": codecName, "description": "", "color": "#9E9E9E" };
    }

    function refreshCodec(device) {
        if (!device || !device.connected)
            return;
        const card = getCardName(device);
        codecProc.cardName = card;
        codecProc.deviceAddress = device.address;
        codecProc.detectedCodec = "";
        codecProc.parsingCard = false;
        codecProc.running = true;
    }

    function switchCodec(device, profileName, callback) {
        if (!device) {
            if (callback)
                callback(false);
            return;
        }
        codecSwitchProc.cardName = getCardName(device);
        codecSwitchProc.profile = profileName;
        codecSwitchProc.callback = callback;
        codecSwitchProc.running = true;
    }
}