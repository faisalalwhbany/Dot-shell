import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes

ToggleBtn {
    id: wifiBtn
    label: "Wi-Fi"
    subLabel: "Scanning..."
    icon: "󰖩"
    activeColor: "#3498db"

    // منطق القراءة
    Process {
        id: checkWifiEnabled
        command: ["nmcli", "radio", "wifi"]
        running: controlCenter.isOpen
        stdout: SplitParser {
            onRead: (data) => {
                let status = data.toString().trim();
                wifiBtn.isActive = (status === "enabled");
            }
        }
    }

    Process {
        id: checkSSID
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi"]
        running: controlCenter.isOpen
        stdout: SplitParser {
            onRead: (data) => {
                let lines = data.toString().split("\n");
                for (let line of lines) {
                    if (line.startsWith("yes:")) {
                        wifiBtn.subLabel = line.split(":")[1];
                        return;
                    }
                }
                wifiBtn.subLabel = "Disconnected";
            }
        }
    }

    // منطق التبديل
    Process {
        id: toggleWifi
        command: ["nmcli", "radio", "wifi", wifiBtn.isActive ? "off" : "on"]
        onExited: {
            checkWifiEnabled.running = true;
            checkSSID.running = true;
        }
    }

    onClicked: toggleWifi.running = true

    // تحديث دوري
    Timer {
        interval: 5000
        running: controlCenter.isOpen
        repeat: true
        onTriggered: { checkWifiEnabled.running = true; checkSSID.running = true; }
    }
}