// DockContextMenu.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.themes 1.0
import qs.services
import qs.modules

BasePopup {
    id: root

    property string appId:          ""
    property string appName:        ""
    property string appIcon:        ""
    property string runningAddress: ""
    property bool   pinned:         false
    property bool   isRunning:      false
    property bool   isMinimized:    false
    property int    windowCount:    0
    property bool   supportsMultiInstance: false

    signal requestLaunch()
    signal requestClose()
    signal requestTogglePin()
    signal requestCopyName()
    signal requestNewWindow()
    signal requestMinimize()
    signal requestForceKill()

    popupWidth:  232
    popupHeight: _menuCol.implicitHeight + 16

    anchor.item:    callerItem
    anchor.edges:   Edges.Top
    anchor.gravity: Edges.Top
    marginTop:      0

    Item {
        anchors.fill: parent
        focus: root.isOpen
        Keys.onEscapePressed: root.isOpen = false
    }

    Column {
        id: _menuCol
        anchors {
            top:     parent.top
            left:    parent.left
            right:   parent.right
            margins: 8
        }
        spacing: 2

        Item {
            width:  parent.width
            height: 46

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 10
                    rightMargin: 10
                }
                spacing: 10

                IconImage {
                    Layout.preferredWidth:  22
                    Layout.preferredHeight: 22
                    source: Quickshell.iconPath(root.appIcon, "application-x-executable")
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        width:          parent.width
                        text:           root.appName
                        font.pixelSize: 13
                        font.weight:    Font.Bold
                        color:          Theme.m3_onSurface
                        elide:          Text.ElideRight
                    }

                    Text {
                        width:          parent.width
                        text: root.isRunning
                              ? (root.windowCount > 1
                                 ? root.windowCount + " نوافذ مفتوحة"
                                 : (root.isMinimized ? "النافذة مصغّرة" : "التطبيق قيد التشغيل"))
                              : "التطبيق غير مشغّل"
                        font.pixelSize: 10
                        color: root.isRunning
                               ? Qt.alpha(Theme.m3_primary, 0.90)
                               : Qt.alpha(Theme.m3_onSurface, 0.45)
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    width:  8
                    height: 8
                    radius: 4
                    color:  root.isRunning ? Theme.m3_primary : "transparent"
                    border.width: root.isRunning ? 0 : 1
                    border.color: Qt.alpha(Theme.m3_outline, 0.40)
                }
            }
        }

        Rectangle {
            width:  parent.width
            height: 1
            color:  Qt.alpha(Theme.m3_outlineVariant, 0.35)
        }

        DockMenuItem {
            icon:  root.isRunning ? "󰅖" : "󰐊"
            label: root.isRunning ? "إغلاق" : "فتح"
            subLabel: root.isRunning
                      ? "إغلاق النافذة الحالية"
                      : "تشغيل التطبيق"
            onAct: {
                if (root.isRunning)
                    root.requestClose()
                else
                    root.requestLaunch()
                root.isOpen = false
            }
        }

        DockMenuItem {
            icon:      "󰐿"
            label:     "نافذة جديدة"
            subLabel:  "تشغيل نسخة جديدة من التطبيق"
            visible:   root.isRunning && root.supportsMultiInstance
            enabled:   root.isRunning && root.supportsMultiInstance
            iconColor: Theme.m3_primary
            textColor: Theme.m3_primary
            onAct: {
                root.requestNewWindow()
                root.isOpen = false
            }
        }

        DockMenuItem {
            icon:     root.isMinimized ? "󱂬" : "󰘕"
            label:    root.isMinimized ? "استرجاع" : "تصغير"
            subLabel: root.isMinimized
                      ? "إعادة النافذة إلى مساحة العمل"
                      : "نقل النافذة إلى minimized"
            visible:  root.isRunning
            enabled:  root.isRunning
            onAct: {
                root.requestMinimize()
                root.isOpen = false
            }
        }

        Rectangle {
            width:  parent.width
            height: 1
            color:  Qt.alpha(Theme.m3_outlineVariant, 0.35)
        }

        DockMenuItem {
            icon:  root.pinned ? "󰐄" : "󰐃"
            label: root.pinned ? "إلغاء التثبيت" : "تثبيت في الـ Dock"
            subLabel: root.pinned
                      ? "إزالة التطبيق من التطبيقات المثبتة"
                      : "إبقاء التطبيق ظاهرًا في الـ Dock"
            onAct: {
                root.requestTogglePin()
                root.isOpen = false
            }
        }

        DockMenuItem {
            icon:     "󰆏"
            label:    "نسخ الاسم"
            subLabel: root.appName
            onAct: {
                root.requestCopyName()
                root.isOpen = false
            }
        }

        Rectangle {
            visible: root.isRunning
            width:   parent.width
            height:  1
            color:   Qt.alpha(Theme.m3_outlineVariant, 0.35)
        }

        DockMenuItem {
            visible:  root.isRunning
            enabled:  root.isRunning
            icon:     "󰚌"
            label:    "إنهاء قسري"
            subLabel: "إنهاء التطبيق مباشرة"
            isDanger: true
            onAct: {
                root.requestForceKill()
                root.isOpen = false
            }
        }
    }
}