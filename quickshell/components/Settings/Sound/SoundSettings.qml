// components/Settings/SoundSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    property int activeNavIndex: 0
    property bool isAutoScrolling: false

    readonly property var navCategories: [
        { ar: "المكبرات",    en: "Output",   icon: "volume_up", targetItem: speakerSec },
        { ar: "الميكروفون",  en: "Input",    icon: "mic",       targetItem: micSec },
        { ar: "التطبيقات",   en: "Apps",     icon: "apps",      targetItem: streamsSec },
        { ar: "متقدمة",      en: "Advanced", icon: "tune",      targetItem: advSec }
    ]

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: 380
        easing.type: Easing.OutCubic
        onStopped: root.isAutoScrolling = false
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // =====================================================================
        // شريط التنقل السريع العائم (Expressive Pill Navigation Bar)
        // =====================================================================
        Item {
            Layout.fillWidth: true
            height: 62
            z: 5

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 60
                anchors.rightMargin: 60
                anchors.topMargin: 8
                anchors.bottomMargin: 6
                radius: 24
                color: Qt.alpha(Theme.m3_surfaceContainer, 0.92)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 4

                    Repeater {
                        model: root.navCategories
                        delegate: Rectangle {
                            id: navChip
                            required property var modelData
                            required property int index
                            readonly property bool active: root.activeNavIndex === index

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            radius: navMouse.containsPress ? 12 : 19
                            scale: navMouse.containsPress ? 0.95 : 1.0
                            color: active
                                   ? Theme.m3_primaryContainer
                                   : (navMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75) : "transparent")
                            border.color: active ? Qt.alpha(Theme.m3_primary, 0.4) : "transparent"
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                MaterialSymbol {
                                    icon: navChip.modelData.icon
                                    size: 16
                                    filled: navChip.active
                                    iconWeight: navChip.active ? 600 : 400
                                    color: navChip.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }

                                Text {
                                    text: root.isRtl ? navChip.modelData.ar : navChip.modelData.en
                                    font.pixelSize: 11
                                    font.weight: navChip.active ? Font.Black : Font.DemiBold
                                    color: navChip.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                }

                                // شارة عدد التطبيقات النشطة
                                Rectangle {
                                    visible: navChip.index === 2 && AudioManager.appStreams.length > 0
                                    height: 16
                                    implicitWidth: stCntTxt.implicitWidth + 8
                                    radius: 8
                                    color: navChip.active ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.18)
                                    Text {
                                        id: stCntTxt
                                        anchors.centerIn: parent
                                        text: String(AudioManager.appStreams.length)
                                        font.pixelSize: 9
                                        font.weight: Font.Black
                                        color: navChip.active ? Theme.m3_onPrimary : Theme.m3_primary
                                    }
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.activeNavIndex = navChip.index
                                    root.isAutoScrolling = true
                                    const maxScroll = Math.max(0, scrollArea.contentHeight - scrollArea.height)
                                    const targetPos = navChip.modelData.targetItem ? Math.max(0, navChip.modelData.targetItem.y - 10) : 0
                                    scrollAnim.to = Math.min(maxScroll, targetPos)
                                    scrollAnim.restart()
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // منطقة التمرير الرئيسية
        // =====================================================================
        Flickable {
            id: scrollArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: mainCol.implicitHeight + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            onContentYChanged: {
                if (root.isAutoScrolling) return
                const currentY = contentY + 80
                let foundIdx = 0
                for (let i = root.navCategories.length - 1; i >= 0; i--) {
                    const item = root.navCategories[i].targetItem
                    if (item && currentY >= item.y) {
                        foundIdx = i
                        break
                    }
                }
                if (root.activeNavIndex !== foundIdx) {
                    root.activeNavIndex = foundIdx
                }
            }

            ScrollBar.vertical: ScrollBar {
                id: vBar
                policy: ScrollBar.AsNeeded
                width: 6
                contentItem: Rectangle {
                    radius: 3
                    color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                background: Rectangle { color: "transparent" }
            }

            ColumnLayout {
                id: mainCol
                width: scrollArea.width
                spacing: 12

                Item { height: 2 }

                SpeakerCard { id: speakerSec }

                MicrophoneCard { id: micSec }

                AppStreamsCard { id: streamsSec }

                AdvancedAudioCard { id: advSec }

                Item { height: 20 }
            }
        }
    }
}