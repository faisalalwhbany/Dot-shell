// Overview.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "./common"
import qs.services
import qs.themes 1.0
import "."

Scope {
    id: overviewScope
    
    Variants {
        id: overviewVariants
        model: Quickshell.screens
        
        PanelWindow {
            id: root
            required property var modelData
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.screen)
            property bool monitorIsFocused: (Hyprland.focusedMonitor?.id == monitor?.id)
            screen: modelData
            
            // ✅ ربط ظهور النافذة بحالة الفتح أو أثناء عمل أنيميشن التلاشي
            visible: GlobalStates.overviewOpen || fadeAnim.running

            WlrLayershell.namespace: "quickshell:overview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"
            

            mask: Region {
                item: GlobalStates.overviewOpen ? keyHandler : null
            }

            anchors {
                top: true
                bottom: true
                left: !(Config?.options.overview.enable ?? true) 
                right: !(Config?.options.overview.enable ?? true) 
            }

            HyprlandFocusGrab {
                id: grab
                windows: [root]
                property bool canBeActive: root.monitorIsFocused
                active: false
                onCleared: () => {
                    if (!active) GlobalStates.overviewOpen = false;
                }
            }

            Connections {
                target: GlobalStates
                function onOverviewOpenChanged() {
                    if (GlobalStates.overviewOpen) {
                        delayedGrabTimer.start();
                        keyHandler.forceActiveFocus();
                    }
                }
            }

            Timer {
                id: delayedGrabTimer
                interval: Config.options.hacks.arbitraryRaceConditionDelay
                repeat: false
                onTriggered: {
                    if (!grab.canBeActive) return;
                    grab.active = GlobalStates.overviewOpen;
                }
            }

            // ✅ الحل هنا: إعادة توجيه الحجم إلى columnLayout ليأخذ مساحته الصحيحة
            //implicitWidth:  columnLayout.implicitWidth
            //implicitHeight: columnLayout.implicitHeight
            implicitWidth: screen.width
            implicitHeight: screen.height

            // ==================== الحاوية الرئيسية الشاملة ====================
            Item {
                id: mainContent
                anchors.fill: parent
                
                opacity: GlobalStates.overviewOpen ? 1.0 : 0.0
                Behavior on opacity { 
                    NumberAnimation { 
                        id: fadeAnim
                        duration: 250
                        easing.type: Easing.OutCubic 
                    } 
                }

                // ==================== الخلفية (Scrim) ====================
                Rectangle {
                    id: scrimBg
                    anchors.fill: parent
                    color: Qt.alpha(Theme.m3_scrim, 0.45)

                    MouseArea {
                        anchors.fill: parent
                        onClicked: GlobalStates.overviewOpen = false
                    }
                }

                // ==================== التقاط الكيبورد ====================
                Item {
                    id: keyHandler
                    anchors.fill: parent
                    visible: GlobalStates.overviewOpen
                    focus: GlobalStates.overviewOpen

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Return) {
                            GlobalStates.overviewOpen = false;
                            event.accepted = true;
                            return;
                        }

                        const workspacesPerGroup = Config.options.overview.rows * Config.options.overview.columns;
                        const currentId = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1;
                        const currentGroup = Math.floor((currentId - 1) / workspacesPerGroup);
                        const minWorkspaceId = currentGroup * workspacesPerGroup + 1;
                        const maxWorkspaceId = minWorkspaceId + workspacesPerGroup - 1;
                        
                        const currentRow = Math.floor((currentId - minWorkspaceId) / Config.options.overview.columns);
                        const rowMinId = minWorkspaceId + currentRow * Config.options.overview.columns;
                        const rowMaxId = rowMinId + Config.options.overview.columns - 1;

                        let targetId = null;

                        if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                            targetId = currentId - 1;
                            if (Config.options.overview.hideEmptyRows) {
                                if (targetId < rowMinId) targetId = rowMaxId;
                            } else {
                                if (targetId < minWorkspaceId) targetId = maxWorkspaceId;
                            }
                        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                            targetId = currentId + 1;
                            if (Config.options.overview.hideEmptyRows) {
                                if (targetId > rowMaxId) targetId = rowMinId;
                            } else {
                                if (targetId > maxWorkspaceId) targetId = minWorkspaceId;
                            }
                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) {
                            targetId = currentId - Config.options.overview.columns;
                            if (targetId < minWorkspaceId) targetId += workspacesPerGroup;
                        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) {
                            targetId = currentId + Config.options.overview.columns;
                            if (targetId > maxWorkspaceId) targetId -= workspacesPerGroup;
                        }
                        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                            const position = event.key - Qt.Key_0;
                            if (position <= workspacesPerGroup) {
                                targetId = minWorkspaceId + position - 1;
                            }
                        } else if (event.key === Qt.Key_0) {
                            if (workspacesPerGroup >= 10) {
                                targetId = minWorkspaceId + 9;
                            }
                        }

                        if (targetId !== null) {
                            //Hyprland.dispatch("workspace " + targetId);
                         
                            Hyprland.dispatch(`hl.dsp.focus({ workspace = ${targetId} })`)
                            event.accepted = true;
                        }
                    }
                }

                // ==================== المحتوى الداخلي ====================
                ColumnLayout {
                    id: columnLayout
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        top: parent.top
                        topMargin: 100
                    }

                    // حركات M3 Expressive للمحتوى (انزلاق مرن وتمدد)
                    scale: GlobalStates.overviewOpen ? 1.0 : 0.95
                    Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

                    transform: Translate { 
                        y: GlobalStates.overviewOpen ? 0 : -30 
                        Behavior on y { NumberAnimation { duration: 450; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    }

                    Loader {
                        id: overviewLoader
                        active: Config?.options.overview.enable ?? true
                        sourceComponent: OverviewWidget {
                            panelWindow: root
                            visible: true
                        }
                    }
                }
            }
        }
    }
    
    // ==================== الروابط الخارجية (IPC) ====================
    IpcHandler {
        target: "overview"

        function toggle() { GlobalStates.overviewOpen = !GlobalStates.overviewOpen; }
        function close()  { GlobalStates.overviewOpen = false; }
        function open()   { GlobalStates.overviewOpen = true; }
    }
}