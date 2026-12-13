// MixerAudio.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell.Services.Pipewire
import qs.themes 1.0
import qs.modules
import qs.services

ColumnLayout {
    required property PwNode node

    spacing: 8

    PwObjectTracker { objects: [ node ] }

    // ✅ خاصية آمنة — تتحدّث تلقائياً عند تغيّر node.audio
    readonly property var nodeAudio: node?.audio ?? null

    // ===== الصف العلوي =====
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            width: 32; height: 32
            radius: 11
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.7)

            Image {
                anchors.centerIn: parent
                visible: source !== ""
                source: {
                    if (!node?.properties) return ""
                    const icon = node.properties["application.icon-name"]
                        ?? "audio-volume-high-symbolic"
                    return `image://icon/${icon}`
                }
                sourceSize.width: 18
                sourceSize.height: 18
            }
        }

        Text {
            Layout.fillWidth: true
            // ✅ استخدام AudioManager.streamAppName للحصول على الاسم
            text: AudioManager.streamAppName(node)
            font.pixelSize: 13
            font.weight: Font.Medium
            color: Theme.m3_onSurface
            elide: Text.ElideRight
        }

        Text {
            // ✅ استخدام AudioManager.volumePercent
            text: `${AudioManager.volumePercent(node)}%`
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: nodeAudio?.muted
                ? Qt.alpha(Theme.m3_onSurface, 0.35)
                : Theme.m3_primary
            Layout.preferredWidth: 36
            horizontalAlignment: Text.AlignRight
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Rectangle {
            width: 28; height: 28
            radius: 9
            color: muteBtn.containsMouse
                ? (nodeAudio?.muted
                    ? Qt.alpha(Theme.m3_primary, 0.15)
                    : Qt.alpha(Theme.m3_error, 0.15))
                : Qt.alpha(Theme.m3_onSurface, 0.06)

            Behavior on color { ColorAnimation { duration: 150 } }
            scale: muteBtn.pressed ? 0.88 : 1.0
            Behavior on scale {
                NumberAnimation { duration: 120; easing.type: Easing.OutBack }
            }

            Text {
                anchors.centerIn: parent
                text: nodeAudio?.muted ? "󰖁" : "󰕾"
                font.pixelSize: 13
                color: nodeAudio?.muted
                    ? Qt.alpha(Theme.m3_onSurface, 0.35)
                    : (muteBtn.containsMouse ? Theme.m3_error : Theme.m3_primary)
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            MouseArea {
                id: muteBtn
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: AudioManager.toggleStreamMute(node)
            }
        }
    }

    // ===== شريط الصوت =====
    StyleSlider {
        id: volSlider
        Layout.fillWidth: true
        Layout.preferredHeight: 35
        size: "s"
        showToolTip: false

        value: nodeAudio?.muted ? 0 : (nodeAudio?.volume ?? 0) * 100

        colPrimary: nodeAudio?.muted
            ? Qt.alpha(Theme.m3_onSurface, 0.2)
            : Theme.m3_primary

        colSecondaryContainer: Qt.alpha(Theme.m3_onSurface, 0.10)
        handleBorderColor: Qt.alpha(Theme.m3_outline, 0.3)

        iconText: nodeAudio?.muted || value <= 0
            ? "󰝟" : (value < 50 ? "󰖀" : "󰕾")

        opacity: nodeAudio?.muted ? 0.6 : 1.0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        onUserMoved: (val) => {
            if (nodeAudio?.muted && val > 0)
                AudioManager.setStreamMute(node, false)
            AudioManager.setStreamVolume(node, val / 100)
        }

        onIconClicked: AudioManager.toggleStreamMute(node)
    }

    // ===== اختيار جهاز الخرج =====
    OutputDeviceSelector {
        Layout.fillWidth: true
        targetNode: node
    }

    // ===== OutputDeviceSelector Component =====
    component OutputDeviceSelector: Rectangle {
        id: selectorRoot

        required property PwNode targetNode
        property bool expanded: false

        PwObjectTracker {
            id: allNodesTracker
            objects: Pipewire.nodes.values
        }

        readonly property var sinkList: AudioManager.sinks

        Layout.fillWidth: true
        implicitHeight: expanded
            ? headerContainer.height + devicesList.implicitHeight + 16
            : 32
        radius: 12
        clip: true
        color: expanded
            ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
            : Qt.alpha(Theme.m3_onSurface, 0.04)
        border.color: expanded
            ? Qt.alpha(Theme.m3_primary, 0.20)
            : Qt.alpha(Theme.m3_outline, 0.08)
        border.width: 1

        Behavior on implicitHeight {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
        }
        Behavior on color        { ColorAnimation { duration: 200 } }
        Behavior on border.color { ColorAnimation { duration: 200 } }

        // ✅ حاوية Item عادية تحمل anchors بأمان (ليست Layout)
        Item {
            id: headerContainer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 32

            RowLayout {
                id: headerRow
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 6

                Text {
                    text: "󰓃"
                    font.pixelSize: 12
                    color: expanded
                        ? Theme.m3_primary
                        : Qt.alpha(Theme.m3_onSurface, 0.45)
                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                Text {
                    Layout.fillWidth: true
                    text: AudioManager.outputName !== ""
                        ? AudioManager.outputName
                        : "جهاز الخرج"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: expanded
                        ? Theme.m3_onSurface
                        : Qt.alpha(Theme.m3_onSurface, 0.55)
                    elide: Text.ElideRight
                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                Rectangle {
                    height: 16
                    width: countLabel.implicitWidth + 10
                    radius: 8
                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.7)
                    visible: selectorRoot.sinkList.length > 1

                    Text {
                        id: countLabel
                        anchors.centerIn: parent
                        text: selectorRoot.sinkList.length
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.m3_onSecondaryContainer
                    }
                }

                Text {
                    text: "󰅀"
                    font.pixelSize: 12
                    color: Qt.alpha(Theme.m3_onSurface, 0.40)
                    rotation: expanded ? 180 : 0
                    Behavior on rotation {
                        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                    }
                }
            }

            // ✅ MouseArea أصبح شقيقًا لـ RowLayout بدل طفل بداخله
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: selectorRoot.expanded = !selectorRoot.expanded
            }
        }

        ColumnLayout {
            id: devicesList
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: headerContainer.bottom
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            anchors.topMargin: 4
            spacing: 2

            opacity: expanded ? 1.0 : 0.0
            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.alpha(Theme.m3_outline, 0.10)
                Layout.bottomMargin: 2
            }

            Repeater {
                model: selectorRoot.sinkList

                delegate: Rectangle {
                    id: deviceItem
                    Layout.fillWidth: true
                    height: 32
                    radius: 9

                    required property PwNode modelData

                    readonly property bool isDefault:
                        Pipewire.preferredDefaultAudioSink?.id === modelData.id ||
                        Pipewire.defaultAudioSink?.id === modelData.id

                    readonly property string deviceIcon: AudioManager.nodeIcon(modelData)

                    color: isDefault
                        ? Qt.alpha(Theme.m3_primaryContainer, 0.55)
                        : (deviceHover.containsMouse
                            ? Qt.alpha(Theme.m3_onSurface, 0.06)
                            : "transparent")
                    Behavior on color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8

                        Rectangle {
                            width: 6; height: 6; radius: 3
                            color: deviceItem.isDefault
                                ? Theme.m3_primary
                                : Qt.alpha(Theme.m3_onSurface, 0.20)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        Text {
                            text: deviceItem.deviceIcon
                            font.pixelSize: 13
                            color: deviceItem.isDefault
                                ? Theme.m3_primary
                                : Qt.alpha(Theme.m3_onSurface, 0.50)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: AudioManager.nodeLabel(modelData)
                            font.pixelSize: 11
                            font.weight: deviceItem.isDefault
                                ? Font.DemiBold : Font.Normal
                            color: deviceItem.isDefault
                                ? Theme.m3_onPrimaryContainer
                                : Theme.m3_onSurface
                            elide: Text.ElideRight
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        Rectangle {
                            visible: deviceItem.isDefault
                            height: 16
                            width: defaultBadge.implicitWidth + 10
                            radius: 8
                            color: Qt.alpha(Theme.m3_primary, 0.15)

                            Text {
                                id: defaultBadge
                                anchors.centerIn: parent
                                text: "افتراضي"
                                font.pixelSize: 8
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }
                        }
                    }

                    MouseArea {
                        id: deviceHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            AudioManager.setDefaultSink(modelData)
                            selectorRoot.expanded = false
                        }
                    }
                }
            }

            Item { height: 4 }
        }
    }
}