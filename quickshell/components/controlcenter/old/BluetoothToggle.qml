//BluetoothToggle.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes

ToggleBtn {
    id: btBtn

    label: "Bluetooth"
    subLabel: "Off"
    icon: "󰂯"
    activeColor: "#2ecc71"
    onClicked: toggleBluetooth.running = true

    // 1. فحص الحالة (Power) واسم الجهاز معاً في أمر واحد مستقر
    Process {
        id: checkBluetooth

        // نستخدم -p لتجنب أكواد الألوان ونبحث عن حالة الطاقة واسم الجهاز المتصل
        command: ["bash", "-c", "bluetoothctl show | grep -q 'Powered: yes' && (bluetoothctl info | grep 'Name:' || echo 'Powered: yes') || echo 'Powered: no'"]
        running: controlCenter.isOpen

        stdout: SplitParser {
            onRead: (data) => {
                let output = data.toString().trim();
                if (output.includes("Powered: no") || output === "") {
                    btBtn.isActive = false;
                    btBtn.subLabel = "Off";
                } else {
                    // استخراج الاسم بعد كلمة Name:

                    btBtn.isActive = true;
                    if (output.includes("Name:"))
                        btBtn.subLabel = output.split("Name:")[1].trim();
                    else
                        btBtn.subLabel = "On";
                }
            }
        }

    }

    // 2. أمر التبديل (Power Toggle)
    Process {
        id: toggleBluetooth

        command: ["bluetoothctl", "power", btBtn.isActive ? "off" : "on"]
        onExited: {
            // تحديث الحالة فوراً بعد انتهاء العملية
            checkBluetooth.running = true;
        }
    }

    // التحديث الدوري كل 5 ثوانٍ
    Timer {
        interval: 5000
        running: controlCenter.isOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: checkBluetooth.running = true
    }

}
