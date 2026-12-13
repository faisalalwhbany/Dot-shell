// components/HyprlandData.qml
import QuickshellIO

Scope {
    property int activeWorkspace: 1
    
    // مراقبة أحداث Hyprland عبر hyprctl
    Process {
        id: workspaceWatcher
        command: ["hyprctl", "monitors", "-j"]
        running: true
        stdout: BinaryReader {
            onData: {
                let data = JSON.parse(fileContent);
                activeWorkspace = data[0].activeWorkspace.id;
            }
        }
    }
}