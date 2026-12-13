// InfoRow.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.modules

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string value: "—"
    property color valueColor: Theme.m3_onSurface
    property color accentColor: Theme.m3_primary
    property bool copyable: false
    property bool monospaceValue: false
    property bool copied: false

    readonly property bool isMaterialSymbol: icon !== "" && /^[a-z0-9_]+$/.test(icon)

    Layout.fillWidth: true
    visible: value !== "—" && value !== ""
    implicitHeight: 38
    radius: 12
    color: (rowMouse.containsMouse && copyable)
           ? Qt.alpha(accentColor, 0.08)
           : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    Timer {
        id: copyTimer
        interval: 1500
        onTriggered: root.copied = false
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        spacing: 10

        // حاوية Squircle للأيقونة
        Rectangle {
            visible: root.icon !== ""
            width: 26
            height: 26
            radius: 8
            color: Qt.alpha(root.accentColor, 0.12)
            Layout.alignment: Qt.AlignVCenter

            MaterialSymbol {
                visible: root.isMaterialSymbol
                anchors.centerIn: parent
                icon: root.icon
                size: 15
                filled: true
                color: root.accentColor
            }

            Text {
                visible: !root.isMaterialSymbol
                anchors.centerIn: parent
                text: root.icon
                font.pixelSize: 13
                color: root.accentColor
            }
        }

        Text {
            text: root.label
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Theme.m3_onSurfaceVariant
            Layout.preferredWidth: 82
            Layout.alignment: Qt.AlignVCenter
            elide: Text.ElideRight
        }

        Text {
            text: root.value
            font.pixelSize: 12
            font.weight: Font.Bold
            font.family: root.monospaceValue ? "monospace" : Appearance.fontchang
            color: root.valueColor
            Layout.fillWidth: true
            elide: Text.ElideRight
            Layout.alignment: Qt.AlignVCenter
        }

        // زر النسخ السريع عند تفعيل copyable
        Rectangle {
            visible: root.copyable
            width: 26
            height: 26
            radius: 9
            color: root.copied
                   ? Theme.m3_primary
                   : (copyMouse.containsMouse ? Qt.alpha(root.accentColor, 0.16) : "transparent")
            Behavior on color { ColorAnimation { duration: 150 } }

            MaterialSymbol {
                anchors.centerIn: parent
                icon: root.copied ? "check" : "content_copy"
                size: 14
                iconWeight: 600
                color: root.copied ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
            }

            MouseArea {
                id: copyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Quickshell.execDetached(["wl-copy", root.value])
                    root.copied = true
                    copyTimer.restart()
                }
            }
        }
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        z: -1
        hoverEnabled: root.copyable
        enabled: root.copyable
        cursorShape: root.copyable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            Quickshell.execDetached(["wl-copy", root.value])
            root.copied = true
            copyTimer.restart()
        }
    }
}