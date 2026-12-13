// MusicTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell
import Quickshell.Services.Mpris
import qs.themes 1.0
import qs.modules
import qs.services
import qs.components.Dashboard.MusicTab

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    // ───────── State & Properties ─────────
    readonly property bool hasPlayer: MusicService.activePlayer !== null
    readonly property bool hasArt: MusicService.artUrl !== ""
    property int currentTab: 0

    // ميزات إضافية للمشغل
    property bool isLiked: false
    property bool showTotalDuration: false
    property int sleepTimerMinutes: 0 // 0 = Off, 15, 30, 60
    property int sleepRemainingSeconds: 0
    property real wavePhase: 0.0

    // التوقيت القياسي لـ M3 Expressive
    readonly property int durFast: 200
    readonly property int durMed: 380
    readonly property int durSlow: 550

    // الوقت (بالثواني) من MusicService
    readonly property bool hasLength: hasPlayer && MusicService.activePlayer.length > 0
    readonly property real pos: hasPlayer ? Math.max(0, Math.min(MusicService.position, MusicService.duration)) : 0
    readonly property real remaining: hasLength ? Math.max(0, MusicService.duration - pos) : 0

    // إعادة ضبط الإعجاب عند تغير الأغنية
    Connections {
        target: MusicService
        function onTitleChanged() {
            root.isLiked = false
        }
    }

    // مؤقت مزامنة الوقت الأساسي
    Timer {
        id: progressTimer
        interval: 500
        running: root.visible && MusicService.isPlaying && !progressBar.isDragging
        repeat: true
        onTriggered: MusicService.syncPosition()
    }

    // مؤقت النوم الذكي (Sleep Timer)
    Timer {
        id: sleepCountdown
        interval: 1000
        running: root.sleepRemainingSeconds > 0
        repeat: true
        onTriggered: {
            root.sleepRemainingSeconds--
            if (root.sleepRemainingSeconds <= 0) {
                root.sleepTimerMinutes = 0
                if (root.hasPlayer && MusicService.isPlaying) {
                    MusicService.pause()
                }
            }
        }
    }

    function cycleSleepTimer() {
        if (sleepTimerMinutes === 0) sleepTimerMinutes = 15
        else if (sleepTimerMinutes === 15) sleepTimerMinutes = 30
        else if (sleepTimerMinutes === 30) sleepTimerMinutes = 60
        else sleepTimerMinutes = 0

        sleepRemainingSeconds = sleepTimerMinutes * 60
    }

    function triggerSeekFeedback(forward) {
        if (!root.hasPlayer) return
        let offset = forward ? 10 : -10
        let targetPos = Math.max(0, Math.min(MusicService.duration, root.pos + offset))
        if (typeof MusicService.seek === "function") {
            MusicService.seek(targetPos)
        } else if (MusicService.activePlayer) {
            MusicService.activePlayer.position = targetPos
        }
        seekRipple.isForward = forward
        seekRippleAnim.restart()
    }

    // ───────── M3 Expressive Ambient Background ─────────
    ClippingRectangle {
        //anchors.fill: parent
        color: Theme.m3_surfaceContainerHigh
        clip: true
        height: parent.height - 15
        width: parent.width
        radius: 16
        

        // طبقة الغلاف المضببة مع تأثير تنفس (Breathing Effect)
        Image {
            id: bgArt
            anchors.fill: parent
            source: root.hasArt ? MusicService.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: 400
            sourceSize.height: 400
            visible: root.hasArt
            opacity: root.currentTab === 0 ? (MusicService.isPlaying ? 0.48 : 0.28) : 0.16
            scale: MusicService.isPlaying ? 1.08 : 1.0

            Behavior on opacity { NumberAnimation { duration: root.durSlow; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 1200; easing.type: Easing.InOutQuad } }

            layer.enabled: root.hasArt
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                saturation: 0.45
                brightness: -0.05
            }
        }

        // هالة لونية إضافية (Expressive Accent Glow)
        Rectangle {
            width: parent.width * 0.9
            height: width
            radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: -height * 0.35
            color: Theme.m3_primary
            opacity: MusicService.isPlaying ? 0.14 : 0.05
            Behavior on opacity { NumberAnimation { duration: root.durSlow } }
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 64
            }
        }

        // تدرج لوني ناعم لضمان وضوح النصوص (Scrim)
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.25) }
                GradientStop { position: 0.50; color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.95) }
            }
        }
    }

    // ───────── Main Layout ─────────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        anchors.topMargin: 14
        spacing: 12

        

        // ───────── 2. M3 Expressive Morphing Segmented Tab Bar ─────────
        Rectangle {
            id: tabBarContainer
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            radius: 25
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
            border.width: 1

            readonly property var tabsModel: [
                { label: "المشغل", icon: "music_note" },
                { label: "المعادل", icon: "equalizer" },
                { label: "التفاصيل", icon: "lyrics" }
            ]

            // المؤشر المنزلق الخلفي (Sliding Expressive Pill)
            Rectangle {
                id: activeIndicator
                width: (tabBarContainer.width - 10) / tabBarContainer.tabsModel.length
                height: tabBarContainer.height - 10
                y: 5
                x: 5 + (root.currentTab * width)
                radius: height / 2
                color: Theme.m3_primaryContainer

                Behavior on x {
                    NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
                }
            }

            RowLayout {
                anchors { fill: parent; margins: 5 }
                spacing: 0

                Repeater {
                    model: tabBarContainer.tabsModel

                    delegate: Item {
                        id: tabItem
                        readonly property bool active: root.currentTab === index
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        scale: tabMouse.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: tabItem.active ? height / 2 : 14
                            color: tabItem.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            opacity: tabMouse.pressed ? 0.12 : (tabMouse.containsMouse ? 0.06 : 0.0)
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                icon: modelData.icon
                                size: 20
                                filled: tabItem.active
                                color: tabItem.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                Behavior on color { ColorAnimation { duration: 220 } }
                            }

                            Text {
                                text: modelData.label
                                font.pixelSize: 13
                                font.weight: tabItem.active ? Font.Bold : Font.Medium
                                color: tabItem.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                Behavior on color { ColorAnimation { duration: 220 } }
                            }
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.currentTab = index
                        }
                    }
                }
            }
        }

        // ───────── 1. Top Header: Source Pill & Sleep Timer ─────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            // كبسولة مصدر المشغل (MPRIS Source Selector)
            // ───── Split Button: مصدر التشغيل ─────
            Item {
                id: sourceSplit
                readonly property bool multi: Mpris.players.values.length > 1
                property bool menuOpen: false

                Layout.preferredHeight: 32
                Layout.preferredWidth: Math.min(leadSeg.implicitWidth + (multi ? trailSeg.width + 2 : 0),
                                                parent.width * 0.65)

                onMultiChanged: if (!multi) menuOpen = false

                Behavior on Layout.preferredWidth { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

                // ── الجزء الأمامي: اسم المصدر ──
                Rectangle {
                    id: leadSeg
                    readonly property real implicitWidth: leadRow.implicitWidth + 24
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    width: sourceSplit.multi ? parent.width - trailSeg.width - 2 : parent.width

                    topLeftRadius: 16; bottomLeftRadius: 16
                    topRightRadius: sourceSplit.multi ? 4 : 16
                    bottomRightRadius: sourceSplit.multi ? 4 : 16
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
                    border.width: 1
                    scale: leadMouse.pressed ? 0.96 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                    RowLayout {
                        id: leadRow
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            width: 8; height: 8; radius: 4
                            color: MusicService.isPlaying ? Theme.m3_primary : Theme.m3_outline
                            SequentialAnimation on scale {
                                running: root.visible && MusicService.isPlaying
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.45; duration: 750; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0;  duration: 750; easing.type: Easing.InOutSine }
                            }
                        }
                        Text {
                            text: root.hasPlayer
                                ? (MusicService.activePlayer.identity || "مشغل الوسائط")
                                : "لا يوجد مشغل نشط"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                            Layout.maximumWidth: 150
                        }
                    }

                    MouseArea {
                        id: leadMouse
                        anchors.fill: parent
                        cursorShape: sourceSplit.multi ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (MusicService.hasMultiplePlayers) MusicService.nextPlayer()
                    }
                }

                // ── الجزء الخلفي: السهم ──
                Rectangle {
                    id: trailSeg
                    visible: sourceSplit.multi
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: 34

                    topRightRadius: 16; bottomRightRadius: 16
                    topLeftRadius: sourceSplit.menuOpen ? 16 : 4
                    bottomLeftRadius: sourceSplit.menuOpen ? 16 : 4
                    Behavior on topLeftRadius { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                    Behavior on bottomLeftRadius { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }

                    color: sourceSplit.menuOpen ? Theme.m3_primaryContainer
                                                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                    Behavior on color { ColorAnimation { duration: 200 } }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
                    border.width: 1

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "keyboard_arrow_down"
                        size: 20
                        color: sourceSplit.menuOpen ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                        rotation: sourceSplit.menuOpen ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sourceSplit.menuOpen = !sourceSplit.menuOpen
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // شارة مؤقت النوم النشط (تظهر عند تفعيل المؤقت)
            Rectangle {
                visible: root.sleepTimerMinutes > 0
                Layout.preferredHeight: 32
                Layout.preferredWidth: timerBadgeRow.implicitWidth + 20
                radius: 12
                color: Theme.m3_tertiaryContainer

                RowLayout {
                    id: timerBadgeRow
                    anchors.centerIn: parent
                    spacing: 5

                    MaterialSymbol {
                        icon: "bedtime"
                        size: 15
                        filled: true
                        color: Theme.m3_onTertiaryContainer
                    }

                    Text {
                        text: Math.ceil(root.sleepRemainingSeconds / 60) + " د"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onTertiaryContainer
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cycleSleepTimer()
                }
            }
        }

        // ───────── 3. Content Pages ─────────
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // ══════════════════════════════════════════
            // PAGE 0: PLAYER PAGE
            // ══════════════════════════════════════════
            Item {
                id: playerPage
                anchors.fill: parent
                opacity: root.currentTab === 0 ? 1.0 : 0.0
                scale: root.currentTab === 0 ? 1.0 : 0.94
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: root.durMed; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    // ── Visualizer + Double-Tap Seek Area ──
                    // ── Visualizer ──
                    MusicVisualizer {
                        id: visualizer
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillHeight: true
                        musicService: MusicService
                        opacity: root.hasPlayer ? 1.0 : 0.35
                        Behavior on opacity { NumberAnimation { duration: root.durMed } }

                        Timer {
                            interval: 80
                            running: root.visible && MusicService.isPlaying && root.currentTab === 0
                            repeat: true
                            onTriggered: {
                                root.wavePhase += 0.35
                                let temp = new Array(64)
                                for (let i = 0; i < 64; i++) {
                                    let centerDist = Math.abs(i - 32) / 32.0
                                    let envelope = Math.max(0.25, 1.0 - centerDist * 0.7)
                                    let wave = Math.sin(i * 0.28 + root.wavePhase) * 10
                                    temp[i] = Math.max(5, (12 + wave + Math.random() * 22) * envelope)
                                }
                                visualizer.barHeights = temp
                            }
                        }

                        // دعم النقر المزدوج للتقديم والتأخير دون تعطيل أبعاد أو نقرات المكون
                        TapHandler {
                            acceptedButtons: Qt.LeftButton
                            onDoubleTapped: (eventPoint) => {
                                let isRightSide = eventPoint.position.x > (visualizer.width / 2)
                                root.triggerSeekFeedback(isRightSide)
                            }
                        }

                        // مؤثر التقديم والتأخير البصري
                        Rectangle {
                            id: seekRipple
                            property bool isForward: true
                            anchors.verticalCenter: parent.verticalCenter
                            x: isForward ? parent.width * 0.65 : parent.width * 0.10
                            width: 64
                            height: 40
                            radius: 20
                            color: Qt.alpha(Theme.m3_primaryContainer, 0.92)
                            opacity: 0.0
                            scale: 0.7

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: seekRipple.isForward ? "forward_10" : "replay_10"
                                size: 22
                                color: Theme.m3_onPrimaryContainer
                            }

                            SequentialAnimation {
                                id: seekRippleAnim
                                ParallelAnimation {
                                    NumberAnimation { target: seekRipple; property: "opacity"; to: 1.0; duration: 150 }
                                    NumberAnimation { target: seekRipple; property: "scale"; to: 1.05; duration: 220; easing.type: Easing.OutBack }
                                }
                                PauseAnimation { duration: 350 }
                                ParallelAnimation {
                                    NumberAnimation { target: seekRipple; property: "opacity"; to: 0.0; duration: 200 }
                                    NumberAnimation { target: seekRipple; property: "scale"; to: 0.8; duration: 200 }
                                }
                            }
                        }
                    }

                    // ── Song Info + Expressive Quick Actions ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: root.hasPlayer ? MusicService.title : "لا يوجد تشغيل حالياً"
                            font.pixelSize: 22
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onSurface
                            Layout.fillWidth: true
                            Layout.leftMargin: 12
                            Layout.rightMargin: 12
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        // كبسولة الفنان + أزرار الإجراءات السريعة (M3 Expressive Pills)
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 8

                            // زر الإعجاب (Morphing Heart Button)
                            Rectangle {
                                visible: root.hasPlayer
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: root.isLiked ? 10 : 16 // يتغير شكله عند التفعيل
                                color: root.isLiked ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                                Behavior on radius { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
                                Behavior on color { ColorAnimation { duration: 200 } }

                                scale: likeMouse.pressed ? 0.82 : 1.0
                                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "favorite"
                                    size: 17
                                    filled: root.isLiked
                                    color: root.isLiked ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                                }

                                MouseArea {
                                    id: likeMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.isLiked = !root.isLiked
                                }
                            }

                            // شارة الفنان والألبوم
                            Rectangle {
                                visible: root.hasPlayer && MusicService.artist !== ""
                                Layout.preferredWidth: Math.min(artistText.implicitWidth + 28, playerPage.width - 110)
                                Layout.preferredHeight: 32
                                radius: 16
                                color: Qt.alpha(Theme.m3_secondaryContainer, 0.85)

                                Text {
                                    id: artistText
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    text: MusicService.artist
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: Theme.m3_onSecondaryContainer
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }
                            }

                            // زر مؤقت النوم السريع
                            Rectangle {
                                visible: root.hasPlayer
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: root.sleepTimerMinutes > 0 ? 10 : 16
                                color: root.sleepTimerMinutes > 0 ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                                Behavior on radius { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
                                Behavior on color { ColorAnimation { duration: 200 } }

                                scale: sleepMouse.pressed ? 0.85 : 1.0
                                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "timer"
                                    size: 17
                                    filled: root.sleepTimerMinutes > 0
                                    color: root.sleepTimerMinutes > 0 ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }

                                MouseArea {
                                    id: sleepMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.cycleSleepTimer()
                                }
                            }
                        }
                    }

                    // ── Wave Progress Bar + Interactive Time Badges ──
                    Item {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        implicitHeight: progressCol.implicitHeight

                        Column {
                            id: progressCol
                            width: Math.min(parent.width, 440)
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 4

                            WaveProgressBar {
                                id: progressBar
                                width: parent.width
                                height: 34
                                music: MusicService
                                lineThickness: progressBar.isDragging ? 6.0 : 4.5
                                handleThickness: progressBar.isDragging ? 6.5 : 4.5
                                handleHeight: progressBar.isDragging ? 34 : 28
                                handleRadius: progressBar.isDragging ? 6 : 3
                                waveAmplitude: MusicService.isPlaying ? 4.5 : 0.0
                                waveDensity: 5
                                enabled: root.hasPlayer
                                opacity: enabled ? 1.0 : 0.38

                                Behavior on waveAmplitude { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                                Behavior on opacity { NumberAnimation { duration: root.durFast } }
                            }

                            Item {
                                width: parent.width
                                height: 24
                                opacity: root.hasPlayer ? 1.0 : 0.38

                                // الوقت المنقضي (يسار)
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: elapsedText.implicitWidth + 20
                                    height: 22
                                    radius: progressBar.isDragging ? 6 : 11
                                    color: progressBar.isDragging
                                           ? Theme.m3_primaryContainer
                                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                                    Behavior on radius { NumberAnimation { duration: 200 } }
                                    Behavior on color { ColorAnimation { duration: 200 } }

                                    Text {
                                        id: elapsedText
                                        anchors.centerIn: parent
                                        text: MusicService.formatTime(root.pos)
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        font.features: { "tnum": 1 }
                                        color: progressBar.isDragging ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                // الوقت المتبقي / الكلي (يمين - قابل للنقر للتبديل)
                                Rectangle {
                                    visible: root.hasLength
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: remainingText.implicitWidth + 20
                                    height: 22
                                    radius: timeModeMouse.pressed ? 6 : 11
                                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                                    Behavior on radius { NumberAnimation { duration: 200 } }

                                    Text {
                                        id: remainingText
                                        anchors.centerIn: parent
                                        text: root.showTotalDuration
                                              ? MusicService.formatTime(MusicService.duration)
                                              : "-" + MusicService.formatTime(root.remaining)
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        font.features: { "tnum": 1 }
                                        color: Theme.m3_onSurfaceVariant
                                    }

                                    MouseArea {
                                        id: timeModeMouse
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.showTotalDuration = !root.showTotalDuration
                                    }
                                }
                            }
                        }
                    }

                    // ── Main Transport Controls ──
                    MusicControls {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        musicService: MusicService
                        audioService: AudioManager
                        enabled: root.hasPlayer
                        opacity: enabled ? 1.0 : 0.38
                        Behavior on opacity { NumberAnimation { duration: root.durFast } }
                    }
                }
            }

            // ══════════════════════════════════════════
            // PAGE 1: EQUALIZER PAGE
            // ══════════════════════════════════════════
            MusicEqualizer {
                anchors.fill: parent
                opacity: root.currentTab === 1 ? 1.0 : 0.0
                scale: root.currentTab === 1 ? 1.0 : 0.94
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: root.durMed; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
            }

            // ══════════════════════════════════════════
            // PAGE 2: TRACK DETAILS & METADATA CARD
            // ══════════════════════════════════════════
            Item {
                id: detailsPage
                anchors.fill: parent
                opacity: root.currentTab === 2 ? 1.0 : 0.0
                scale: root.currentTab === 2 ? 1.0 : 0.94
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: root.durMed; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    // بطاقة معلومات المسار الصوتية (M3 Expressive Bento Grid)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 28
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                // صورة الغلاف المصغرة بحواف M3 Expressive
                                Rectangle {
                                    width: 64
                                    height: 64
                                    radius: 20
                                    color: Theme.m3_primaryContainer
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        source: root.hasArt ? MusicService.artUrl : ""
                                        fillMode: Image.PreserveAspectCrop
                                        visible: root.hasArt
                                    }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        visible: !root.hasArt
                                        icon: "album"
                                        size: 32
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        text: root.hasPlayer ? MusicService.title : "لا يوجد عنوان"
                                        font.pixelSize: 17
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: root.hasPlayer && MusicService.artist !== "" ? MusicService.artist : "فنان غير معروف"
                                        font.pixelSize: 13
                                        color: Theme.m3_primary
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            }

                            // شبكة بيانات المسار (Bento Pills)
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                rowSpacing: 10
                                columnSpacing: 10

                                Repeater {
                                    model: [
                                        {
                                            title: "المشغل النشط",
                                            value: root.hasPlayer ? (MusicService.activePlayer.identity || "MPRIS") : "—",
                                            icon: "speaker_group"
                                        },
                                        {
                                            title: "حالة البث",
                                            value: root.hasPlayer ? (MusicService.isPlaying ? "قيد التشغيل" : "متوقف مؤقتاً") : "غير متصل",
                                            icon: "graphic_eq"
                                        },
                                        {
                                            title: "المدة الكلية",
                                            value: root.hasLength ? MusicService.formatTime(MusicService.duration) : "--:--",
                                            icon: "schedule"
                                        },
                                        {
                                            title: "مؤقت النوم",
                                            value: root.sleepTimerMinutes > 0 ? (root.sleepTimerMinutes + " دقيقة") : "غير مفعل",
                                            icon: "bedtime"
                                        }
                                    ]

                                    delegate: Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 62
                                        radius: 18
                                        color: Qt.alpha(Theme.m3_surfaceContainer, 0.7)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 10

                                            Rectangle {
                                                width: 36
                                                height: 36
                                                radius: 12
                                                color: Theme.m3_secondaryContainer

                                                MaterialSymbol {
                                                    anchors.centerIn: parent
                                                    icon: modelData.icon
                                                    size: 19
                                                    color: Theme.m3_onSecondaryContainer
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2

                                                Text {
                                                    text: modelData.title
                                                    font.pixelSize: 11
                                                    color: Theme.m3_onSurfaceVariant
                                                }
                                                Text {
                                                    text: modelData.value
                                                    font.pixelSize: 13
                                                    font.weight: Font.Bold
                                                    color: Theme.m3_onSurface
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            // تلميح استخدام سريع
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                radius: 14
                                color: Qt.alpha(Theme.m3_primaryContainer, 0.45)

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 8

                                    MaterialSymbol {
                                        icon: "touch_app"
                                        size: 17
                                        color: Theme.m3_onPrimaryContainer
                                    }

                                    Text {
                                        text: "انقر مرتين يمين أو يسار الموجات للتقديم/التأخير 10 ثوانٍ"
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ───── قائمة اختيار المصدر ─────
    MouseArea {   // إغلاق عند النقر خارج القائمة
        anchors.fill: parent
        z: 99
        visible: sourceSplit.menuOpen
        onClicked: sourceSplit.menuOpen = false
    }

    Rectangle {
        id: sourceMenu
        z: 100
        readonly property point origin: sourceSplit.mapToItem(root, 0, sourceSplit.height + 6)
        x: origin.x
        y: origin.y
        width: Math.max(sourceSplit.width, 200)
        height: menuCol.implicitHeight + 12
        radius: 20
        color: Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
        border.width: 1

        visible: opacity > 0.01
        opacity: sourceSplit.menuOpen ? 1 : 0
        scale: sourceSplit.menuOpen ? 1 : 0.9
        transformOrigin: Item.TopLeft
        Behavior on opacity { NumberAnimation { duration: root.durFast; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

        Column {
            id: menuCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 2

            Repeater {
                model: Mpris.players.values

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool current: modelData === MusicService.activePlayer

                    width: menuCol.width
                    height: 44
                    radius: current ? 14 : 10
                    color: current ? Theme.m3_secondaryContainer
                                : (itemMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
                    Behavior on color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10

                        MaterialSymbol {
                            icon: modelData.isPlaying ? "graphic_eq" : "music_note"
                            size: 20
                            color: current ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: modelData.identity || "MPRIS"
                                font.pixelSize: 13
                                font.weight: current ? Font.Bold : Font.Medium
                                color: current ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData.trackTitle || (modelData.isPlaying ? "قيد التشغيل" : "متوقف")
                                font.pixelSize: 11
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                        MaterialSymbol {
                            visible: current
                            icon: "check"
                            size: 18
                            color: Theme.m3_onSecondaryContainer
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MusicService.selectPlayer(modelData)
                            sourceSplit.menuOpen = false
                        }
                    }
                }
            }
        }
    }
}