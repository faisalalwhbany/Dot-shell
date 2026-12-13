// VinylMusicWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.themes 1.0
import qs.modules
import qs.services

M3WidgetSurface {
    id: root

    implicitWidth: layoutMode === "expanded" ? 640 : 360
    implicitHeight: layoutMode === "expanded" ? 360 : 500
    width: implicitWidth
    height: implicitHeight
    radius: metrics.radius
    clip: true

    // ── وضع التخطيط ─────────────────────────────────────────────────────
    readonly property string layoutMode: width >= 520 ? "expanded" : (width < 340 ? "compact" : "medium")
    readonly property bool isCompact: layoutMode === "compact"
    readonly property bool isExpanded: layoutMode === "expanded"

    // ── مقاييس الواجهة ───────────────────────────────────────────────────
    readonly property QtObject metrics: QtObject {
        readonly property int radius:        root.isCompact ? 26 : 34
        readonly property int hPadding:      root.isCompact ? 16 : 24
        readonly property int vPadding:      root.isCompact ? 16 : 20
        readonly property int outerSpacing:  root.isCompact ? 12 : 18
        readonly property int innerSpacing:  root.isCompact ? 4  : 6

        readonly property int discSize:         root.isCompact ? 176 : (root.isExpanded ? 210 : 228)
        readonly property int centerArtSize:    root.isCompact ? 92  : (root.isExpanded ? 96  : 112)
        readonly property int discSceneWidth:   discSize + (root.isCompact ? 70 : 90)
        readonly property int discSceneHeight:  discSize + (root.isCompact ? 10 : 20)

        readonly property int titleSize:    root.isCompact ? 19 : (root.isExpanded ? 22 : 23)
        readonly property int subtitleSize: root.isCompact ? 12 : 13
        readonly property int timeSize:     root.isCompact ? 10 : 11
        readonly property int pillTextSize: root.isCompact ? 9  : 10

        readonly property int sliderHeight:       root.isCompact ? 40 : 42
        readonly property int sliderTrack:        root.isCompact ? 6  : 7
        readonly property int sliderHandleHeight: root.isCompact ? 18 : 22

        readonly property int controlsSpacing: root.isCompact ? 14 : 22
        readonly property int mainButtonSize:  root.isCompact ? 54 : 62
        readonly property int sideButtonSize:  root.isCompact ? 40 : 46

        readonly property int  toneArmWidth:       root.isCompact ? 108 : 130
        readonly property int  toneArmHeight:      root.isCompact ? 150 : 170
        readonly property int  toneArmLeftMargin:  root.isCompact ? 52  : 68
        readonly property int  toneArmTopMargin:   root.isCompact ? -12 : -8
        readonly property int  toneArmPivotX:      root.isCompact ? 18  : 20
        readonly property int  toneArmPivotY:      root.isCompact ? 20  : 22
        readonly property real toneArmRestAngle:   root.isCompact ? -15 : (root.isExpanded ? -18 : -22)
        readonly property real toneArmTravelAngle: root.isCompact ? 20  : 30

        readonly property int topSectionHeight:     root.isCompact ? 210 : 260
        readonly property int expandedLeftPaneWidth: discSize + 36
    }

    // ── بيانات المشغّل ───────────────────────────────────────────────────
    readonly property bool   hasPlayer:    MusicService.activePlayer !== null
    readonly property bool   isPlaying:    MusicService.isPlaying
    readonly property string title:        MusicService.title.length  > 0 ? MusicService.title  : "لا يوجد مسار"
    readonly property string artist:       MusicService.artist.length > 0 ? MusicService.artist : "فنان غير معروف"
    readonly property string album:        MusicService.album
    readonly property string artUrl:       MusicService.artUrl
    readonly property string identity:     MusicService.identity
    readonly property real   position:     MusicService.position
    readonly property real   length:       MusicService.duration
    readonly property bool   canPrev:      MusicService.canPrev
    readonly property bool   canNext:      MusicService.canNext
    readonly property bool   canPlayToggle: MusicService.canToggle
    readonly property bool   canSeek:      MusicService.canSeek

    // ── طاقة Cava ────────────────────────────────────────────────────────
    readonly property real bass: CavaService.bassEnergy
    readonly property real mid:  CavaService.midEnergy
    readonly property real avg:  CavaService.avgEnergy

    // ── حالة البحث والتشغيل ──────────────────────────────────────────────
    property real discRotation: 0
    property bool scrubbing:    false
    property bool seekHold:     false
    property real scrubValue:   0

    readonly property real playbackProgress: {
        var pos = scrubbing ? scrubValue : position
        return length > 0 ? Math.max(0, Math.min(1, pos / length)) : 0.0
    }

    // ── حالة ذراع البيك-آب ───────────────────────────────────────────────
    readonly property real armProgressTarget: {
        if (!hasPlayer) return 0.0
        var base   = isPlaying ? 0.23 : -0.80
        var travel = playbackProgress * 0.82
        return Math.max(0.0, Math.min(1.0, base + travel))
    }
    property real armProgress: armProgressTarget

    readonly property real stylusDriftTarget: {
        var t = armProgressTarget
        var e = t * t * (3 - 2 * t)
        return -1.8 + e * 3.4
    }
    property real stylusDrift: stylusDriftTarget

    readonly property real stylusTwistTarget: {
        var t = armProgressTarget
        var e = t * t * (3 - 2 * t)
        return -4.5 + e * 8.0
    }
    property real stylusTwist: stylusTwistTarget

    readonly property real armLiftTarget: isPlaying ? 0 : 6
    property real armLift: armLiftTarget

    Binding { target: root; property: "armProgress";  value: root.armProgressTarget }
    Binding { target: root; property: "stylusDrift";  value: root.stylusDriftTarget }
    Binding { target: root; property: "stylusTwist";  value: root.stylusTwistTarget }
    Binding { target: root; property: "armLift";      value: root.armLiftTarget     }

    Binding {
        target: CavaService
        property: "running"
        value: root.isPlaying
    }

    // ── مؤقتات ───────────────────────────────────────────────────────────
    Timer {
        interval: 1000
        running: root.hasPlayer
        repeat: true
        onTriggered: {
            if (!root.scrubbing && !root.seekHold)
                MusicService.syncPosition()
        }
    }

    Timer {
        id: seekReleaseTimer
        interval: 350
        repeat: false
        onTriggered: {
            root.seekHold  = false
            root.scrubbing = false
            MusicService.syncPosition()
        }
    }

    Timer {
        interval: 16
        running: root.isPlaying && root.hasPlayer
        repeat: true
        onTriggered: root.discRotation += 0.28 + root.avg * 0.65
    }

    // ── أنيميشن الذراع والإبرة ───────────────────────────────────────────
    Behavior on armProgress {
        NumberAnimation { duration: root.scrubbing ? 80 : 280; easing.type: root.scrubbing ? Easing.OutCubic : Easing.InOutCubic }
    }
    Behavior on stylusDrift {
        NumberAnimation { duration: root.scrubbing ? 90 : 260; easing.type: Easing.InOutCubic }
    }
    Behavior on stylusTwist {
        NumberAnimation { duration: root.scrubbing ? 90 : 260; easing.type: Easing.InOutCubic }
    }
    Behavior on armLift {
        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    // ════════════════════════════════════════════════════════════════════
    // الخلفية
    // ════════════════════════════════════════════════════════════════════
    Image {
        id: bgArt
        anchors.fill: parent
        source: root.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        visible: root.artUrl.length > 0
        opacity: 0.26
    }

    MultiEffect {
        anchors.fill: bgArt
        source: bgArt
        visible: bgArt.visible
        blurEnabled: true
        blurMax: 64
        blur: 1.0
        saturation: -0.05
        brightness: -0.03
        colorization: 0.14
        colorizationColor: Theme.m3_primary
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.m3_scrim, 0.22)
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0;  color: Qt.alpha(Theme.m3_primaryContainer,     0.12) }
            GradientStop { position: 0.38; color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.54) }
            GradientStop { position: 1.0;  color: Qt.alpha(Theme.m3_surface,              0.84) }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.72)
        radius: root.radius
    }

    // توهج باس علوي
    Rectangle {
        width: metrics.discSize - 8 + root.bass * (root.isCompact ? 12 : 18)
        height: width
        radius: width / 2
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: -width * 0.45
        color: Qt.alpha(Theme.m3_tertiary, 0.10 + root.avg * 0.08)

        Behavior on width {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }

    // ════════════════════════════════════════════════════════════════════
    // شارة التطبيق + حالة التشغيل — الزاوية اليسرى العلوية
    // ════════════════════════════════════════════════════════════════════
    Row {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin:  root.isCompact ? 10 : 13
        anchors.leftMargin: root.isCompact ? 12 : 16
        spacing: 5
        z: 10
        opacity: root.hasPlayer ? 0.82 : 0.0
        visible: root.hasPlayer

        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰎆"
            font.pixelSize: root.isCompact ? 11 : 13
            color: Theme.m3_onSurfaceVariant
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.identity
            font.pixelSize: root.isCompact ? 10 : 11
            font.weight: Font.Medium
            color: Theme.m3_onSurfaceVariant
            visible: root.identity.length > 0
        }

        /*TinyPill {
            anchors.verticalCenter: parent.verticalCenter
            text: "يُشغَّل الآن"
            highlighted: true
            compact: root.isCompact
            opacity: root.isPlaying ? 1.0 : 0.0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
        }*/
    }

    // ════════════════════════════════════════════════════════════════════
    // شاشة غياب المشغّل
    // ════════════════════════════════════════════════════════════════════
    Item {
        anchors.fill: parent
        visible: !root.hasPlayer
        opacity: root.hasPlayer ? 0.0 : 1.0

        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }

        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - metrics.hPadding * 2
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: root.isCompact ? 78 : 92
                height: width
                radius: width / 2
                color: Theme.m3_primaryContainer

                Text {
                    anchors.centerIn: parent
                    text: "󰎆"
                    font.pixelSize: root.isCompact ? 34 : 40
                    color: Theme.m3_onPrimaryContainer
                }
            }

            Text {
                Layout.fillWidth: true
                text: "مشغّل الأسطوانة"
                font.pixelSize: root.isCompact ? 20 : 24
                font.weight: Font.Black
                horizontalAlignment: Text.AlignHCenter
                color: Theme.m3_onSurface
            }

            Text {
                Layout.fillWidth: true
                text: "ابدأ تشغيل موسيقى ليظهر القرص والغلاف والتحكم السفلي"
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: root.isCompact ? 12 : 13
                font.weight: Font.Medium
                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.92)
            }
        }
    }

    // ════════════════════════════════════════════════════════════════════
    // المحتوى الرئيسي
    // ════════════════════════════════════════════════════════════════════
    Loader {
        anchors.fill: parent
        active: root.hasPlayer
        sourceComponent: root.isExpanded ? expandedLayout : stackedLayout
    }

    Component {
        id: stackedLayout

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin:   metrics.hPadding
            anchors.rightMargin:  metrics.hPadding
            anchors.topMargin:    metrics.vPadding
            anchors.bottomMargin: metrics.vPadding
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: metrics.topSectionHeight

                DiscScene {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: root.isCompact ? 6 : 8
                    compact: root.isCompact
                }
            }

            Item { Layout.preferredHeight: root.isCompact ? 4 : 8 }

            MetaBlock {
                Layout.fillWidth: true
                centerAligned: true
            }

            Item { Layout.preferredHeight: metrics.outerSpacing }

            SeekBlock {
                Layout.fillWidth: true
                Layout.preferredHeight: metrics.sliderHeight
            }

            Item { Layout.fillHeight: true }

            ControlsBlock {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
            }

            Item { Layout.preferredHeight: root.isCompact ? 8 : 12 }
        }
    }

    Component {
        id: expandedLayout

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin:   metrics.hPadding
            anchors.rightMargin:  metrics.hPadding
            anchors.topMargin:    metrics.vPadding
            anchors.bottomMargin: metrics.vPadding
            spacing: 24

            Item {
                Layout.preferredWidth: metrics.expandedLeftPaneWidth
                Layout.fillHeight: true

                DiscScene {
                    anchors.centerIn: parent
                    compact: false
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Item { Layout.preferredHeight: 10 }

                MetaBlock {
                    Layout.fillWidth: true
                    centerAligned: false
                }

                Item { Layout.preferredHeight: 18 }

                SeekBlock {
                    Layout.fillWidth: true
                    Layout.preferredHeight: metrics.sliderHeight
                }

                Item { Layout.fillHeight: true }

                ControlsBlock {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }

    // ════════════════════════════════════════════════════════════════════
    // المكوّنات الداخلية
    // ════════════════════════════════════════════════════════════════════

    component DiscScene: Item {
        property bool compact: false

        implicitWidth:  metrics.discSceneWidth
        implicitHeight: metrics.discSceneHeight
        width:  implicitWidth
        height: implicitHeight

        Item {
            id: discWrap
            width:  metrics.discSize
            height: metrics.discSize
            anchors.centerIn: parent

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowVerticalOffset: compact ? 8 : 12
                shadowColor: Qt.alpha(Theme.m3_shadow, 0.34)
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.darker(Theme.m3_surfaceDim, 2.1)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.34)
                rotation: root.discRotation

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"

                    Canvas {
                        anchors.fill: parent
                        onPaint: {
                            var ctx  = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            var cx  = width / 2
                            var cy  = height / 2
                            var maxR = width / 2 - 6
                            var rings = compact ? 14 : 18
                            var gap   = compact ? 6.0 : 7.0
                            var col   = Theme.m3_inverseOnSurface
                            for (var i = 0; i < rings; ++i) {
                                var r = maxR - i * gap
                                ctx.beginPath()
                                ctx.arc(cx, cy, r, 0, Math.PI * 2)
                                ctx.strokeStyle = i % 2 === 0
                                    ? Qt.rgba(col.r, col.g, col.b, 0.034)
                                    : Qt.rgba(col.r, col.g, col.b, 0.014)
                                ctx.lineWidth = 1.0
                                ctx.stroke()
                            }
                        }
                    }
                }

                Rectangle {
                    width: compact ? 92 : metrics.centerArtSize
                    height: width
                    radius: width / 2
                    anchors.centerIn: parent
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.92)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: width / 2
                        color: "transparent"
                        visible: root.artUrl.length > 0

                        Image {
                            anchors.fill: parent
                            source: root.artUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            visible: status === Image.Ready
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        visible: root.artUrl.length === 0
                        color: Theme.m3_primaryContainer

                        Text {
                            anchors.centerIn: parent
                            text: root.isPlaying ? "󰐊" : "󰓛"
                            font.pixelSize: compact ? 24 : 30
                            color: Theme.m3_onPrimaryContainer
                            opacity: 0.90
                        }
                    }

                    Rectangle {
                        width: compact ? 14 : 16
                        height: width
                        radius: width / 2
                        anchors.centerIn: parent
                        color: Theme.m3_surfaceBright
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_shadow, 0.18)
                    }
                }

                Rectangle {
                    width: compact ? 6 : 8
                    height: width
                    radius: width / 2
                    anchors.centerIn: parent
                    color: Qt.alpha(Theme.m3_primary, 0.24)
                }
            }

            // بريق الأسطوانة
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                rotation: -20
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0;  color: Qt.alpha(Theme.m3_onPrimary, 0.00) }
                    GradientStop { position: 0.48; color: Qt.alpha(Theme.m3_onPrimary, 0.00) }
                    GradientStop { position: 0.62; color: Qt.alpha(Theme.m3_primaryContainer, 0.10) }
                    GradientStop { position: 0.78; color: Qt.alpha(Theme.m3_onPrimary, 0.00) }
                    GradientStop { position: 1.0;  color: Qt.alpha(Theme.m3_onPrimary, 0.00) }
                }
                opacity: 0.88
            }

            // ── ذراع البيك-آب ─────────────────────────────────────────
            Item {
                width:  metrics.toneArmWidth
                height: metrics.toneArmHeight
                anchors.left:       discWrap.horizontalCenter
                anchors.leftMargin: metrics.toneArmLeftMargin
                anchors.top:        discWrap.top
                anchors.topMargin:  metrics.toneArmTopMargin - root.armLift

                transform: Rotation {
                    origin.x: metrics.toneArmPivotX
                    origin.y: metrics.toneArmPivotY
                    angle: metrics.toneArmRestAngle + root.armProgress * metrics.toneArmTravelAngle
                }

                Rectangle {
                    x: 0; y: 0
                    width: compact ? 36 : 42
                    height: width
                    radius: width / 2
                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.96)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outline, 0.26)

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.7
                        shadowVerticalOffset: 3
                        shadowColor: Qt.alpha(Theme.m3_shadow, 0.24)
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: compact ? 18 : 22
                        height: width
                        radius: width / 2
                        color: Theme.m3_onTertiaryContainer
                    }
                }

                Rectangle {
                    x: compact ? 15 : 18
                    y: compact ? 16 : 18
                    width:  compact ? 7 : 8
                    height: compact ? 100 : 116
                    radius: width / 2
                    color: Theme.m3_secondaryContainer
                    antialiasing: true
                }

                Rectangle {
                    x: compact ? 10 : 12
                    y: compact ? 98 : 114
                    width:  compact ? 18 : 22
                    height: compact ? 42 : 48
                    radius: compact ? 9 : 11
                    color: Theme.m3_secondaryContainer
                    rotation: 22
                    transformOrigin: Item.Top
                }

                Item {
                    x: (compact ? 3 : 4) + root.stylusDrift
                    y: compact ? 114 : 132
                    width:  compact ? 26 : 30
                    height: compact ? 30 : 34

                    transform: Rotation {
                        origin.x: compact ? 10 : 12
                        origin.y: 6
                        angle: 22 + root.stylusTwist
                    }

                    Rectangle {
                        x: 2; y: 0
                        width:  compact ? 17 : 20
                        height: compact ? 24 : 28
                        radius: 7
                        color: Theme.m3_surfaceContainerHighest
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.20)
                    }

                    Rectangle {
                        x: compact ? 7 : 8
                        y: compact ? 17 : 20
                        width: 3
                        height: compact ? 10 : 12
                        radius: 1.5
                        color: Theme.m3_outlineVariant
                    }

                    Rectangle {
                        x: compact ? 6 : 7
                        y: compact ? 24 : 28
                        width: 5; height: 4
                        radius: 2
                        color: Qt.alpha(Theme.m3_onSurface, root.isPlaying ? 0.95 : 0.45)
                    }
                }
            }
        }
    }

    component MetaBlock: ColumnLayout {
        property bool centerAligned: true
        spacing: metrics.innerSpacing

        Text {
            Layout.fillWidth: true
            text: root.title
            horizontalAlignment: centerAligned ? Text.AlignHCenter : Text.AlignLeft
            font.pixelSize: metrics.titleSize
            font.weight: Font.Black
            color: Theme.m3_onSurface
            elide: Text.ElideRight
            maximumLineCount: root.isExpanded ? 2 : 1
            wrapMode: root.isExpanded ? Text.Wrap : Text.NoWrap
        }

        Text {
            Layout.fillWidth: true
            text: root.album.length > 0
                ? root.artist + " · " + root.album
                : root.artist
            horizontalAlignment: centerAligned ? Text.AlignHCenter : Text.AlignLeft
            font.pixelSize: metrics.subtitleSize
            font.weight: Font.Medium
            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.92)
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    component SeekBlock: Rectangle {
        color: "transparent"
        radius: 14

        ColumnLayout {
            anchors.fill: parent
            spacing: metrics.innerSpacing

            StyleSlider {
                Layout.fillWidth: true
                size: "s"
                from: 0
                to: Math.max(1, root.length)
                value: root.scrubbing
                    ? root.scrubValue
                    : Math.max(0, Math.min(root.length, root.position))

                colPrimary:               Theme.m3_primary
                colOnPrimary:             Theme.m3_onPrimary
                colSecondaryContainer:    Qt.alpha(Theme.m3_primaryContainer, 0.42)
                colOnSecondaryContainer:  Theme.m3_onPrimaryContainer
                handleBorderWidth: 0
                showToolTip:       false
                baseVisualGap:     root.isCompact ? 6 : 7
                trackThickness:    metrics.sliderTrack
                handleWidth:       4
                handleHeight:      metrics.sliderHandleHeight
                trackRadius:       8
                enabled: root.length > 0 && root.canSeek

                onPressedChanged: {
                    if (pressed) { root.scrubbing = true; root.scrubValue = value }
                }
                onMoved: {
                    if (pressed) { root.scrubbing = true; root.scrubValue = value }
                }
                onUserMoved: function(v) {
                    root.scrubbing = true
                    root.scrubValue = v
                }
                onUserReleased: function(v) {
                    root.scrubValue = v
                    root.seekHold  = true
                    root.scrubbing = false
                    MusicService.seekTo(v)
                    seekReleaseTimer.restart()
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: MusicService.formatTime(root.scrubbing ? root.scrubValue : root.position)
                    font.pixelSize: metrics.timeSize
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: MusicService.formatTime(root.length)
                    font.pixelSize: metrics.timeSize
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }
            }
        }
    }

    component ControlsBlock: RowLayout {
        spacing: metrics.controlsSpacing

        TransportButton {
            icon: "󰒮"
            buttonSize: metrics.sideButtonSize
            enabled: root.canPrev
            onClicked: MusicService.previous()
        }

        TransportButton {
            icon: root.isPlaying ? "󰏤" : "󰐊"
            main: true
            buttonSize: metrics.mainButtonSize
            enabled: root.canPlayToggle
            onClicked: MusicService.togglePlay()
        }

        TransportButton {
            icon: "󰒭"
            buttonSize: metrics.sideButtonSize
            enabled: root.canNext
            onClicked: MusicService.next()
        }
    }

    /*component TinyPill: Rectangle {
        property string text: ""
        property bool highlighted: false
        property bool compact: false

        implicitHeight: compact ? 22 : 24
        implicitWidth:  pillLabel.implicitWidth + (compact ? 12 : 16)
        radius: height / 2

        color: highlighted
            ? Theme.m3_secondaryContainer
            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
        border.width: 1
        border.color: Qt.alpha(
            highlighted ? Theme.m3_secondaryContainer : Theme.m3_outlineVariant,
            0.65)

        Text {
            id: pillLabel
            anchors.centerIn: parent
            text: parent.text
            font.pixelSize: metrics.pillTextSize
            font.weight: Font.DemiBold
            color: highlighted
                ? Theme.m3_onSecondaryContainer
                : Theme.m3_onSurfaceVariant
            opacity: 0.96
        }
    }*/

    component TransportButton: Item {
        id: transportRoot

        property string icon: ""
        property bool   main:       false
        property bool   enabled:    true
        property int    buttonSize: main ? metrics.mainButtonSize : metrics.sideButtonSize

        signal clicked()

        implicitWidth:  buttonSize
        implicitHeight: buttonSize
        width:  implicitWidth
        height: implicitHeight

        opacity: enabled ? 1.0 : 0.34
        scale: area.pressed ? 0.90 : (area.containsMouse ? 1.04 : 1.0)

        Behavior on scale {
            NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
        }

        Rectangle {
            anchors.fill: parent
            radius: main ? (root.isCompact ? 17 : 20) : (root.isCompact ? 13 : 15)
            color: main ? Theme.m3_primary : Theme.m3_secondaryContainer
            border.width: main ? 0 : 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.72)

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: main ? 1.0 : 0.55
                shadowVerticalOffset: main ? 7 : 3
                shadowColor: Qt.alpha(Theme.m3_shadow, main ? 0.22 : 0.10)
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: main ? (root.isCompact ? 17 : 20) : (root.isCompact ? 13 : 15)
            color: Qt.alpha(
                main ? Theme.m3_onPrimary : Theme.m3_onSurface,
                area.pressed ? 0.12 : (area.containsMouse ? 0.06 : 0.0))
        }

        Text {
            anchors.centerIn: parent
            text: transportRoot.icon
            font.pixelSize: main ? (root.isCompact ? 22 : 26) : (root.isCompact ? 17 : 20)
            color: main ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
            anchors.horizontalCenterOffset: icon === "󰐊" && main ? 2 : 0
        }

        MouseArea {
            id: area
            anchors.fill: parent
            enabled: transportRoot.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: transportRoot.clicked()
        }
    }
}