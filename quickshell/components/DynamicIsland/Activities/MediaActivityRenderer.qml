// MediaActivityRenderer.qml
// عارض نشاط الوسائط (MPRIS عبر MusicService) — مضغوطة، حبّة دائرية
// عند الانقسام، وموسّعة تعرض الآن MusicTab.qml كاملاً (المشغّل + المعادل الصوتي).

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.DynamicIsland
import qs.components.Dashboard

QtObject {
    id: renderer

    // حجم كافٍ لاستيعاب MusicTab كاملاً (تبويبات + مُصوّر صوتي + شريط تقدّم + أزرار تحكّم / المعادل)
    property size expandedSize: Qt.size(750, 750)
    property real compactWidth: 250

    component MediaCtrlButton: Rectangle {
        id: btn
        property string icon: ""
        property bool primary: false
        property int iconSize: 16
        signal clicked()

        implicitWidth: primary ? 28 : 24
        implicitHeight: primary ? 28 : 24
        radius: width / 2
        color: primary
            ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
            : (btnMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
        opacity: enabled ? 1.0 : 0.35
        Behavior on color { ColorAnimation { duration: 150 } }

        scale: btnMouse.pressed ? 0.85 : 1.0
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

        MaterialSymbol {
            anchors.centerIn: parent
            icon: btn.icon
            size: btn.iconSize
            filled: true
            color: btn.primary
                ? Theme.m3_onPrimaryContainer
                : (btnMouse.containsMouse ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.7))
            animateChange: true
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            enabled: btn.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btn.clicked()
        }
    }

    property Component compact: Component {
        Item {
            id: compactRoot
            property var activity: null
            anchors.fill: parent

            // خلفية: صورة الألبوم بشفافية 0.20 (مقصوصة بشكل الحبّة)
            /*ClippingRectangle {
                anchors.fill: parent
                radius: height / 2
                color: "transparent"

                Image {
                    anchors.fill: parent
                    source: MusicService.artUrl
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.20
                    visible: MusicService.artUrl !== ""
                    asynchronous: false
                }
            }*/

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 10
                spacing: 10

                MediaArtRing {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignVCenter
                    size: 30
                    strokeWidth: 2
                    strokeMargin: 1
                    progress: MusicService.duration > 0 ? MusicService.position / MusicService.duration : 0
                    isPlaying: MusicService.isPlaying
                    artUrl: MusicService.artUrl
                    ringColor: Theme.m3_primary
                    trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: MusicService.title || "لا يوجد مقطع"
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: MusicService.artist || "غير معروف"
                        color: Qt.alpha(Theme.m3_onSurface, 0.6)
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                // المعادل الصوتي (EQ) بأسلوب مدمج
                /*Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3
                    visible: MusicService.isPlaying
                    Repeater {
                        model: 3
                        Rectangle {
                            width: 3; radius: 1.5
                            color: Theme.m3_primary
                            height: 6
                            SequentialAnimation on height {
                                loops: Animation.Infinite
                                running: MusicService.isPlaying
                                NumberAnimation { to: 14 + index * 4; duration: 300 + index * 50; easing.type: Easing.InOutQuad }
                                NumberAnimation { to: 4;              duration: 300 + index * 50; easing.type: Easing.InOutQuad }
                            }
                        }
                    }
                }*/

                Row {
                    visible: MusicService.isPlaying
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3
                    Repeater {
                        model: 3
                        Rectangle {
                            id: eqBar
                            required property int index
                            width: 2
                            height: 6
                            radius: 1.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.m3_primary

                            SequentialAnimation {
                                running: MusicService.isPlaying
                                loops: Animation.Infinite
                                PauseAnimation { duration: eqBar.index * 150 }
                                NumberAnimation { target: eqBar; property: "height"; to: 16 + (Math.random() * 4); duration: 350; easing.type: Easing.InOutQuad }
                                NumberAnimation { target: eqBar; property: "height"; to: 4; duration: 350; easing.type: Easing.InOutQuad }
                                onStopped: eqBar.height = 4
                            }
                            Behavior on height { NumberAnimation { duration: 150 } }
                        }
                    }
                }

                // أزرار التحكم
                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    MediaCtrlButton {
                        icon: "skip_previous"
                        enabled: MusicService.canPrev
                        onClicked: MusicService.previous()
                    }
                    MediaCtrlButton {
                        icon: MusicService.isPlaying ? "pause" : "play_arrow"
                        primary: true
                        iconSize: 18
                        enabled: MusicService.canToggle
                        onClicked: MusicService.togglePlay()
                    }
                    MediaCtrlButton {
                        icon: "skip_next"
                        enabled: MusicService.canNext
                        onClicked: MusicService.next()
                    }
                }

                
            }
        }
    }

    // الحالة المضغوطة عند الانقسام (نشاط ثانٍ بجانب الوسائط)
    property Component bead: Component {
        Item {
            property var activity: null
            anchors.fill: parent
            MediaArtRing {
                anchors.centerIn: parent
                size: Math.min(parent.width, parent.height) - 4
                strokeWidth: 2
                strokeMargin: 1
                gapMultiplier: 1.5
                progress: MusicService.duration > 0 ? MusicService.position / MusicService.duration : 0
                isPlaying: MusicService.isPlaying
                artUrl: MusicService.artUrl
                ringColor: Theme.m3_primary
                trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
            }
        }
    }

    // ── الحالة الموسّعة (Expanded State) ── تعرض MusicTab كاملاً
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent
            
            

            MusicTab {
                anchors.fill: parent
                
                
            }
        }
    }
}