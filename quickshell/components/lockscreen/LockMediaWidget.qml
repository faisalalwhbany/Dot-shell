// components/lockscreen/LockMediaWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.services 1.0
import qs.modules

Item {
    id: mediaRoot

    // ===== الخصائص العامة =====
    property bool compact: false   // true عند فتح بطاقة المصادقة (bouncerActive)
    property bool dimmed: false    // true في وضع AOD
    readonly property bool hasMedia: MusicService.activePlayer !== null
    readonly property alias isDragging: waveProgress.isDragging
    readonly property real cardRadius: 32

    // ثوابت فيزياء الحركة (M3 Expressive Spring Tokens)
    readonly property int springFast: 240
    readonly property int springMedium: 400
    readonly property real springOvershoot: 1.35

    signal interacted()

    visible: hasMedia
    implicitHeight: compact ? 88 : (LockSettingsService.mediaWaveProgress ? 148 : 104)
    height: implicitHeight

    Behavior on implicitHeight {
        NumberAnimation {
            duration: mediaRoot.springMedium
            easing.type: Easing.OutBack
            easing.overshoot: 1.12
        }
    }

    // مؤقت مزامنة موضع التشغيل
    Timer {
        running: mediaRoot.hasMedia && MusicService.isPlaying && !mediaRoot.compact && !mediaRoot.dimmed && !waveProgress.isDragging
        repeat: true
        interval: 500
        onTriggered: MusicService.syncPosition()
    }

    // =====================================================================
    // 1) طبقة الخلفية المقصوصة بقناع دائري حقيقي (Anti-Aliased Rounded Mask)
    // =====================================================================
    Item {
        id: cardMaskSource
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: mediaRoot.cardRadius
            color: "white"
        }
    }

    Item {
        id: clippedBackdrop
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cardMaskSource
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.m3_surfaceContainerHigh
        }

        Image {
            id: bgAlbumArt
            anchors.fill: parent
            source: MusicService.artUrl
            fillMode: Image.PreserveAspectCrop
            visible: false
            asynchronous: true
        }

        MultiEffect {
            anchors.fill: parent
            source: bgAlbumArt
            visible: LockSettingsService.mediaBlurBg && bgAlbumArt.status === Image.Ready
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.65
            scale: 1.15
        }

        Rectangle {
            anchors.fill: parent
            visible: LockSettingsService.mediaBlurBg && bgAlbumArt.status === Image.Ready
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.62) }
                GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.78) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.86) }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: mediaRoot.cardRadius
        color: "transparent"
        border.color: Qt.alpha(Theme.m3_primary, 0.30)
        border.width: 1.2
    }

    // =====================================================================
    // 2) المحتوى الداخلي للمشغل
    // =====================================================================
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            // غلاف الألبوم المقصوص بقناع Squircle ديناميكي حقيقي
            Item {
                id: artBox
                Layout.preferredWidth: mediaRoot.compact ? 58 : 70
                Layout.preferredHeight: Layout.preferredWidth
                property real dynRadius: MusicService.isPlaying ? 20 : (Layout.preferredWidth / 2)

                Behavior on Layout.preferredWidth {
                    NumberAnimation { duration: mediaRoot.springMedium; easing.type: Easing.OutBack }
                }
                Behavior on dynRadius {
                    NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                }

                Item {
                    id: artMaskSource
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    Rectangle {
                        anchors.fill: parent
                        radius: artBox.dynRadius
                        color: "white"
                    }
                }

                Item {
                    anchors.fill: parent
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: artMaskSource
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Theme.m3_secondaryContainer
                    }

                    Image {
                        id: fgArt
                        anchors.fill: parent
                        source: MusicService.artUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: status === Image.Ready
                        asynchronous: true
                    }

                    Text {
                        visible: fgArt.status !== Image.Ready
                        anchors.centerIn: parent
                        text: MusicService.isPlaying ? "󰎈" : "󰎆"
                        font.pixelSize: 28
                        color: Theme.m3_onSecondaryContainer
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: artBox.dynRadius
                    color: "transparent"
                    border.color: Qt.alpha(Theme.m3_onSurface, 0.16)
                    border.width: 1
                }
            }

            // معلومات المقطع + كبسولة المشغل مع طيف صوتي متحرك
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    height: 24
                    implicitWidth: badgeRow.implicitWidth + 18
                    radius: 12
                    color: badgeMouse.containsMouse && MusicService.hasMultiplePlayers
                           ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_primary, 0.20)
                    border.color: Qt.alpha(Theme.m3_primary, 0.30)
                    border.width: 1

                    RowLayout {
                        id: badgeRow
                        anchors.centerIn: parent
                        spacing: 6

                        Row {
                            spacing: 2
                            visible: MusicService.isPlaying
                            Layout.alignment: Qt.AlignVCenter
                            Repeater {
                                model: 3
                                Rectangle {
                                    width: 2.5
                                    height: 10
                                    radius: 1.25
                                    color: Theme.m3_primary
                                    anchors.bottom: parent.bottom
                                    SequentialAnimation on height {
                                        running: MusicService.isPlaying && !mediaRoot.dimmed
                                        loops: Animation.Infinite
                                        NumberAnimation { to: index === 1 ? 11 : 8; duration: 260 + index * 90 }
                                        NumberAnimation { to: 3; duration: 240 + index * 70 }
                                    }
                                }
                            }
                        }

                        Text {
                            visible: !MusicService.isPlaying
                            text: "󰓇"
                            font.pixelSize: 12
                            color: Theme.m3_primary
                        }

                        Text {
                            text: MusicService.identity !== "" ? MusicService.identity : "Media"
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: Theme.m3_primary
                        }

                        Text {
                            visible: MusicService.hasMultiplePlayers
                            text: "󰅂"
                            font.pixelSize: 12
                            color: Theme.m3_primary
                        }
                    }

                    MouseArea {
                        id: badgeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: MusicService.hasMultiplePlayers
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            MusicService.nextPlayer()
                            mediaRoot.interacted()
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: MusicService.title
                    font.pixelSize: 16
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: MusicService.artist
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                }
            }

            // مجموعة أزرار التحكم العصرية
            RowLayout {
                spacing: 8
                LayoutMirroring.enabled: false

                Rectangle {
                    width: 40; height: 40
                    radius: prevArea.containsPress ? 12 : 20
                    scale: prevArea.containsPress ? 0.88 : 1.0
                    opacity: MusicService.canPrev ? 1.0 : 0.35
                    color: prevArea.containsMouse && MusicService.canPrev
                           ? Qt.alpha(Theme.m3_onSurface, 0.16)
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)

                    Behavior on radius { NumberAnimation { duration: mediaRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: mediaRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation { duration: 150 } }

                    Text { anchors.centerIn: parent; text: "󰒮"; font.pixelSize: 19; color: Theme.m3_onSurface }
                    MouseArea {
                        id: prevArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: MusicService.canPrev
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            MusicService.previous()
                            mediaRoot.interacted()
                        }
                    }
                }

                Rectangle {
                    width: 54; height: 54
                    opacity: MusicService.canToggle ? 1.0 : 0.45
                    radius: playArea.containsPress ? 13 : (MusicService.isPlaying ? 18 : 27)
                    scale: playArea.containsPress ? 0.90 : 1.0
                    color: Theme.m3_primary

                    Behavior on radius {
                        NumberAnimation {
                            duration: mediaRoot.springFast
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.4
                        }
                    }
                    Behavior on scale { NumberAnimation { duration: mediaRoot.springFast; easing.type: Easing.OutBack } }

                    Text {
                        anchors.centerIn: parent
                        text: MusicService.isPlaying ? "󰏤" : "󰐊"
                        font.pixelSize: 23
                        color: Theme.m3_onPrimary
                    }
                    MouseArea {
                        id: playArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: MusicService.canToggle
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            MusicService.togglePlay()
                            mediaRoot.interacted()
                        }
                    }
                }

                Rectangle {
                    width: 40; height: 40
                    radius: nextArea.containsPress ? 12 : 20
                    scale: nextArea.containsPress ? 0.88 : 1.0
                    opacity: MusicService.canNext ? 1.0 : 0.35
                    color: nextArea.containsMouse && MusicService.canNext
                           ? Qt.alpha(Theme.m3_onSurface, 0.16)
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)

                    Behavior on radius { NumberAnimation { duration: mediaRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: mediaRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation { duration: 150 } }

                    Text { anchors.centerIn: parent; text: "󰒭"; font.pixelSize: 19; color: Theme.m3_onSurface }
                    MouseArea {
                        id: nextArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: MusicService.canNext
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            MusicService.next()
                            mediaRoot.interacted()
                        }
                    }
                }
            }
        }

        // شريط التقدم الموجي (WaveProgressBar)
        RowLayout {
            Layout.fillWidth: true
            visible: LockSettingsService.mediaWaveProgress && !mediaRoot.compact && MusicService.positionSupported
            spacing: 12
            LayoutMirroring.enabled: false

            Text {
                text: MusicService.formatTime(MusicService.position)
                font.pixelSize: 11
                font.weight: Font.Bold
                color: Theme.m3_onSurfaceVariant
            }
            WaveProgressBar {
                id: waveProgress
                Layout.fillWidth: true
                implicitHeight: 24
                music: MusicService
                lineThickness: 4
                handleThickness: 4.5
                handleHeight: 15
                handleRadius: 2.5
                waveAmplitude: 2.8
                waveDensity: 4
            }
            Text {
                text: MusicService.formatTime(MusicService.duration)
                font.pixelSize: 11
                font.weight: Font.Bold
                color: Theme.m3_onSurfaceVariant
            }
        }
    }
}