// RightSection.qml
import QtQuick
import QtQuick.Layouts
import qs.themes
import qs.services
import qs.components.Notifi
import "."
import qs.components.Bar.modules
import qs.components.Clipboard

RowLayout {
    spacing: 8
    Layout.fillHeight: true

    UpdatesModule {
        visible: SettingsManager.showUpdates
    }
    Network {
        id:      networkWidget
        visible: SettingsManager.showNetwork
    }
    Ethernet {}
    Bluetooth {
        visible: SettingsManager.showBluetooth
    }
    KeyboardLayoutButton {
        visible: SettingsManager.showKeyboard
    }
    Brightness {
        visible: SettingsManager.showBrightness
    }
    Volume {
        visible: SettingsManager.showVolume
    }
    Battery {
        id:      batteryModule
        visible: SettingsManager.showBattery
    }
    NotificationButton {
        visible: SettingsManager.showNotifications
    }
    ClipboardButton {
        visible:      SettingsManager.showClipboard
        //targetWindow: globalClipWindow
    }
    ControlCenterButton {
        visible: SettingsManager.showControlCenter
        icon: ""
        //active:  controlCenterView.isOpen
        //onClicked: { controlCenterView.isOpen = !controlCenterView.isOpen }
    }
}
