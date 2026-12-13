// QuickSettingsMediaCard.qml
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.controlcenter

Item {
    id: mediaRoot

    required property var qsRoot

    // ── الشكل (Material 3 Expressive) ──
    property real cardRadius: 28
    property color cardColor: Theme.m3_surfaceContainerHigh ?? Theme.m3_surface
    property real artBlur: 0.8
    property real padH: 20
    property real padV: 16

    // ── الحالة ──
    readonly property var player: MusicService.activePlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool full: height >= 160
    readonly property bool roomy: height >= 96
    readonly property bool hasArt: hasPlayer && bgImage.status === Image.Ready
    readonly property bool editMode: qsRoot.editMode

    readonly property string albumName: player?.trackAlbum ?? ""
    readonly property string playerName: player?.identity ?? ""
    readonly property bool canShuffle: player?.shuffleSupported ?? false
    readonly property bool canLoop: player?.loopSupported ?? false
    readonly property bool shuffleOn: player?.shuffle ?? false
    readonly property int loopState: player?.loopState ?? MprisLoopState.None

    readonly property color contentColor: hasArt ? "#FFFFFF" : Theme.m3_onSurface
    readonly property color contentColorMuted: Qt.alpha(contentColor, 0.75)
    readonly property color btnBase: contentColor

    


    function toggleShuffle() {
        if (player && canShuffle) player.shuffle = !player.shuffle
    }
    function cycleLoop() {
        if (!player || !canLoop) return
        if (loopState === MprisLoopState.None) player.loopState = MprisLoopState.Playlist
        else if (loopState === MprisLoopState.Playlist) player.loopState = MprisLoopState.Track
        else player.loopState = MprisLoopState.None
    }

    // ══════════ خلفية صورة الألبوم (Expressive Background) ══════════
    Item {
        id: bgLayer
        anchors.fill: parent
        opacity: mediaRoot.hasArt ? 1 : 0
        Behavior on opacity { 
            NumberAnimation { duration: 400; easing.type: Easing.InOutQuart } 
        }

        // قناع الحواف المنحنية (تم إصلاحه بتفعيل layer.enabled)
        Rectangle {
            id: bgMask
            anchors.fill: parent
            radius: mediaRoot.cardRadius
            visible: false
            layer.enabled: true
        }

        // العنصر المجمع للصورة والتدرج (تم إصلاحه بتفعيل layer.enabled)
        Item {
            id: bgComposite
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Image {
                id: bgImage
                anchors.fill: parent
                source: MusicService.artUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize.width: 320
                sourceSize.height: 320
                visible: false
                layer.enabled: true
            }

            MultiEffect {
                anchors.fill: parent
                source: bgImage
                blurEnabled: true
                blurMax: 64
                blur: mediaRoot.artBlur
                saturation: 0.4 
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.4) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.7) }
                }
            }
        }

        // دمج الخلفية المجمعة مع القناع
        MultiEffect {
            anchors.fill: parent
            source: bgComposite
            maskEnabled: true
            maskSource: bgMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
    }

    // ══════════ المحتوى ══════════
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: mediaRoot.padH
        anchors.rightMargin: mediaRoot.padH
        anchors.topMargin: mediaRoot.padV
        anchors.bottomMargin: mediaRoot.padV
        spacing: mediaRoot.full ? 16 : 8

        // ── الرأس ──
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: !mediaRoot.roomy
            spacing: 16

            // صورة الألبوم المصغرة (تم إصلاح الحركة وحسابات التخطيط)
            Rectangle {
                id: artBox
                Layout.preferredWidth: mediaRoot.full ? 72 : mediaRoot.roomy ? 56 : 42
                Layout.preferredHeight: mediaRoot.full ? 72 : mediaRoot.roomy ? 56 : 42
                Layout.alignment: Qt.AlignVCenter
                
                // M3 Expressive Morphing: Squarcle وقت التشغيل، دائرة وقت التوقف
                radius: MusicService.isPlaying ? width * 0.25 : width * 0.5
                color: Qt.alpha(Theme.m3_primary, 0.2)
                clip: true
                
                // تم إرجاع إعدادات الحركة الأصلية السلسة
                Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.38 } }

                Image {
                    id: artImage
                    anchors.fill: parent
                    visible: status === Image.Ready
                    fillMode: Image.PreserveAspectCrop
                    source: MusicService.artUrl ?? ""
                    asynchronous: true
                    sourceSize.width: 200
                    sourceSize.height: 200
                }
                
                Text {
                    anchors.centerIn: parent
                    visible: artImage.status !== Image.Ready
                    text: "🎵"
                    font.pixelSize: parent.width * 0.4
                }
            }

            // ── النصوص والبيانات ──
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Rectangle {
                    visible: mediaRoot.full && mediaRoot.hasPlayer && mediaRoot.playerName !== ""
                    implicitHeight: 20
                    implicitWidth: chipText.implicitWidth + 16
                    radius: 10
                    color: Theme.m3_primary
                    opacity: 0.9
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: mediaRoot.playerName
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.m3_onPrimary
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: mediaRoot.hasPlayer ? MusicService.title : "لا يوجد تشغيل"
                    color: mediaRoot.contentColor
                    font.pixelSize: mediaRoot.full ? 18 : mediaRoot.roomy ? 15 : 14
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                    Behavior on font.pixelSize { NumberAnimation { duration: 200 } }
                }
                Text {
                    Layout.fillWidth: true
                    visible: mediaRoot.hasPlayer && MusicService.artist !== ""
                    text: MusicService.artist ?? ""
                    color: mediaRoot.contentColorMuted
                    font.pixelSize: mediaRoot.roomy ? 13 : 12
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            // مؤشر موجات
            Row {
                visible: mediaRoot.roomy && mediaRoot.hasPlayer
                Layout.alignment: Qt.AlignVCenter
                spacing: 3
                Repeater {
                    model: 3
                    Rectangle {
                        id: eqBar
                        required property int index
                        width: 4
                        height: 4
                        radius: 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.m3_primary

                        SequentialAnimation {
                            running: MusicService.isPlaying && mediaRoot.roomy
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

            // ── أزرار التحكم (الوضع المضغوط) ──
            RowLayout {
                visible: !mediaRoot.full && mediaRoot.hasPlayer
                spacing: 4

                MediaButton {
                    visible: mediaRoot.roomy
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    icon: "󰒮"
                    editMode: mediaRoot.editMode
                    btnBase: mediaRoot.btnBase
                    isEnabled: MusicService.canPrev
                    onClicked: MusicService.previous()
                }

                MediaButton {
                    Layout.preferredWidth: mediaRoot.roomy ? 52 : 40
                    Layout.preferredHeight: mediaRoot.roomy ? 52 : 40
                    icon: MusicService.isPlaying ? "󰏤" : "󰐊"
                    iconSize: mediaRoot.roomy ? 24 : 18
                    isPrimary: true
                    pressedScale: 0.85 
                    springRadius: 4.0
                    normalRadius: MusicService.isPlaying ? height * 0.28 : height * 0.5
                    pressedRadius: height * 0.2
                    editMode: mediaRoot.editMode
                    btnBase: mediaRoot.btnBase
                    onClicked: mediaRoot.qsRoot.controls.toggleMediaPlay?.()
                }

                MediaButton {
                    visible: mediaRoot.roomy
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    icon: "󰒭"
                    editMode: mediaRoot.editMode
                    btnBase: mediaRoot.btnBase
                    isEnabled: MusicService.canNext
                    onClicked: MusicService.next()
                }
            }
        }

        // ── شريط التقدّم ──
        RowLayout {
            Layout.fillWidth: true
            visible: mediaRoot.roomy && mediaRoot.hasPlayer
            spacing: 12

            Text {
                text: MusicService.formatTime(MusicService.position)
                color: mediaRoot.contentColorMuted
                font.pixelSize: 11
                font.weight: Font.Medium
            }
            WaveProgressBar {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                music: MusicService
            }
            Text {
                text: MusicService.formatTime(MusicService.duration)
                color: mediaRoot.contentColorMuted
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        // ── صف التحكم الكامل (Expanded Mode) ──
        RowLayout {
            Layout.fillWidth: true
            visible: mediaRoot.full && mediaRoot.hasPlayer
            spacing: 16

            Item { Layout.fillWidth: true }

            MediaButton {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                icon: "󰒝"
                isActive: mediaRoot.shuffleOn
                isEnabled: mediaRoot.canShuffle
                editMode: mediaRoot.editMode
                btnBase: mediaRoot.btnBase
                onClicked: mediaRoot.toggleShuffle()
            }

            MediaButton {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                icon: "󰒮"
                iconSize: 22
                normalRadius: 24
                pressedRadius: 16
                isEnabled: MusicService.canPrev
                editMode: mediaRoot.editMode
                btnBase: mediaRoot.btnBase
                onClicked: MusicService.previous()
            }

            MediaButton {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                icon: MusicService.isPlaying ? "󰏤" : "󰐊"
                iconSize: 28
                isPrimary: true
                pressedScale: 0.85
                springRadius: 3.5
                normalRadius: MusicService.isPlaying ? height * 0.25 : height * 0.5
                pressedRadius: height * 0.2
                editMode: mediaRoot.editMode
                btnBase: mediaRoot.btnBase
                onClicked: mediaRoot.qsRoot.controls.toggleMediaPlay?.()
            }

            MediaButton {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                icon: "󰒭"
                iconSize: 22
                normalRadius: 24
                pressedRadius: 16
                isEnabled: MusicService.canNext
                editMode: mediaRoot.editMode
                btnBase: mediaRoot.btnBase
                onClicked: MusicService.next()
            }

            MediaButton {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                icon: mediaRoot.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
                isActive: mediaRoot.loopState !== MprisLoopState.None
                isEnabled: mediaRoot.canLoop
                editMode: mediaRoot.editMode
                btnBase: mediaRoot.btnBase
                onClicked: mediaRoot.cycleLoop()
            }

            Item { Layout.fillWidth: true }
        }
    }
}