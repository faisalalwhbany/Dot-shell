// SinkSelector.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Pipewire
import qs.themes 1.0
import qs.modules



Item {
    id: sinkRoot
    property bool show: false


    width:   300
    height:  480
    visible: opacity > 0
    opacity: show ? 1.0 : 0.0


    scale: show ? 1.0 : 0.92
    transformOrigin: Item.Center


    transform: Translate {
        y: show ? 0 : 15
        Behavior on y {
            NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
    }


    Behavior on scale {
        NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }


    Behavior on opacity {
        NumberAnimation { duration: 250; easing.type: Easing.OutQuad }
    }


    // 🌟 ميزة الإغلاق عند النقر خارج النافذة أو فقدان التركيز 🌟


    // 1. التقاط فقدان تركيز النافذة (عند النقر على سطح المكتب أو نافذة أخرى)
    Connections {
        target: sinkRoot.Window.window
        ignoreUnknownSignals: true
        function onActiveChanged() {
            if (sinkRoot.Window.window && !sinkRoot.Window.window.active && sinkRoot.show) {
                sinkRoot.show = false
            }
        }
    }


    // 2. مساحة شفافة عملاقة في الخلفية لالتقاط النقرات المحيطة (للنوافذ الشفافة)
    MouseArea {
        x: -9999; y: -9999
        width: 19998; height: 19998
        visible: sinkRoot.show
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: sinkRoot.show = false
        z: -1 // نضعها في الخلفية تماماً تحت القائمة
    }


    PwObjectTracker {
        id: allNodesTracker
        objects: Pipewire.nodes.values
    }


    readonly property var appStreamList: Pipewire.nodes.values.filter(n =>
        n.isSink && n.audio !== null && n.isStream
    )


    // ===== الحاوية =====
    Rectangle {
        anchors.fill: parent
        radius:       24
        color:        Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_outline, 0.12)
        border.width: 1
        clip:         true


        // 🌟 منع النقرات العشوائية داخل الحاوية من التسرب للخلفية وإغلاقها بالخطأ 🌟
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
        }


        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowBlur:           0.85
            shadowVerticalOffset: 6
            shadowColor:          Qt.rgba(0, 0, 0, 0.3)
        }


        ColumnLayout {
            anchors.fill:    parent
            anchors.margins: 14
            spacing:         10


            // ==================== رأس الخرج الرئيسي ====================
            Rectangle {
                Layout.fillWidth: true
                height: 46; radius: 16
                color: Qt.alpha(Theme.m3_primary, 0.08)
                clip: true


                RowLayout {
                    anchors.fill:        parent
                    anchors.leftMargin:  14
                    anchors.rightMargin: 14
                    spacing:             10
                    clip: true


                    Rectangle {
                        width: 30; height: 30; radius: 10
                        color: Qt.alpha(Theme.m3_primary, 0.12)
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon:   "speaker"
                            size:   18
                            filled: true
                            color:  Theme.m3_primary
                        }
                    }


                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text:           "الخرج الرئيسي"
                            font.pixelSize: 13; font.weight: Font.DemiBold
                            color:          Theme.m3_onSurface
                        }
                        Text {
                            text:           Pipewire.defaultAudioSink?.description ?? "لا يوجد جهاز"
                            font.pixelSize: 10
                            color:          Qt.alpha(Theme.m3_onSurface, 0.5)
                            elide:          Text.ElideRight
                        }
                    }
                }
            }


            // ==================== قسم الخرج الرئيسي ====================
            Rectangle {
                Layout.fillWidth: true
                radius:           18
                color:            Qt.alpha(Theme.m3_primary, 0.05)
                border.color:     Qt.alpha(Theme.m3_primary, 0.12)
                border.width:     1
                implicitHeight:   mainSinkInner.implicitHeight + 24


                Behavior on implicitHeight {
                    NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                }


                ColumnLayout {
                    id: mainSinkInner
                    anchors {
                        left: parent.left; right: parent.right; top: parent.top
                        margins: 12
                    }
                    spacing: 8


                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10


                        Rectangle {
                            width: 32; height: 32; radius: 11
                            color: Qt.alpha(Theme.m3_primaryContainer, 0.7)


                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: {
                                    const dc = (Pipewire.defaultAudioSink?.description ?? "").toLowerCase()
                                    const nm = (Pipewire.defaultAudioSink?.name ?? "").toLowerCase()
                                    if (nm.includes("bluez") || dc.includes("bluetooth")) return "bluetooth_audio"
                                    if (dc.includes("hdmi")  || dc.includes("displayport")) return "settings_input_hdmi"
                                    if (dc.includes("headphone") || dc.includes("headset")) return "headphones"
                                    if (nm.includes("usb")   || dc.includes("usb")) return "usb"
                                    return "speaker"
                                }
                                size:           20
                                filled:         true
                                animateChange:  true
                                color:          Theme.m3_primary
                            }
                        }


                        Text {
                            Layout.fillWidth: true
                            text: Pipewire.defaultAudioSink?.description
                                ?? Pipewire.defaultAudioSink?.name
                                ?? "لا يوجد جهاز"
                            font.pixelSize: 13; font.weight: Font.Medium
                            color:          Theme.m3_onSurface
                            elide:          Text.ElideRight
                        }


                        Text {
                            text: `${Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100)}%`
                            font.pixelSize: 11; font.weight: Font.DemiBold
                            color: Pipewire.defaultAudioSink?.audio?.muted
                                ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                : Theme.m3_primary
                            Layout.preferredWidth: 36
                            horizontalAlignment:   Text.AlignRight
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }


                        Rectangle {
                            width: 28; height: 28; radius: 9
                            color: mainMuteBtn.containsMouse
                                ? (Pipewire.defaultAudioSink?.audio?.muted
                                    ? Qt.alpha(Theme.m3_primary, 0.15)
                                    : Qt.alpha(Theme.m3_error, 0.15))
                                : Qt.alpha(Theme.m3_onSurface, 0.06)
                            Behavior on color { ColorAnimation { duration: 150 } }
                            scale: mainMuteBtn.pressed ? 0.88 : 1.0
                            Behavior on scale {
                                NumberAnimation { duration: 120; easing.type: Easing.OutBack }
                            }


                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: Pipewire.defaultAudioSink?.audio?.muted ? "volume_off" : "volume_up"
                                size: 18
                                animateChange: true
                                color: Pipewire.defaultAudioSink?.audio?.muted
                                    ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                    : (mainMuteBtn.containsMouse ? Theme.m3_error : Theme.m3_primary)
                            }


                            MouseArea {
                                id:           mainMuteBtn
                                anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (Pipewire.defaultAudioSink?.audio)
                                        Pipewire.defaultAudioSink.audio.muted = !Pipewire.defaultAudioSink.audio.muted
                                }
                            }
                        }
                    }


                    // ── شريط الصوت الرئيسي ──
                    StyleSlider {
                        id:               mainVolSlider
                        Layout.fillWidth: true
                        Layout.preferredHeight: 35
                        trackThickness:   15
                        handleHeight:     35
                        iconText: "" 
                        showToolTip: false


                        value: Pipewire.defaultAudioSink?.audio?.muted
                            ? 0
                            : (Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100


                        colPrimary: Pipewire.defaultAudioSink?.audio?.muted
                            ? Qt.alpha(Theme.m3_onSurface, 0.2)
                            : Theme.m3_primary
                        colSecondaryContainer: Qt.alpha(Theme.m3_onSurface, 0.10)
                        handleBorderColor:     Qt.alpha(Theme.m3_outline, 0.3)


                        opacity: Pipewire.defaultAudioSink?.audio?.muted ? 0.6 : 1.0
                        Behavior on opacity { NumberAnimation { duration: 200 } }


                        onUserMoved: (val) => {
                            const sink = Pipewire.defaultAudioSink
                            if (sink?.audio) {
                                if (sink.audio.muted && val > 0) sink.audio.muted = false
                                sink.audio.volume = val / 100
                            }
                        }
                        onIconClicked: {
                            if (Pipewire.defaultAudioSink?.audio)
                                Pipewire.defaultAudioSink.audio.muted = !Pipewire.defaultAudioSink.audio.muted
                        }


                        Connections {
                            target: Pipewire.defaultAudioSink?.audio ?? null
                            function onVolumeChanged() {
                                if (!mainVolSlider.pressed)
                                    mainVolSlider.value = Pipewire.defaultAudioSink.audio.volume * 100
                            }
                            function onMutedChanged() {
                                if (!mainVolSlider.pressed)
                                    mainVolSlider.value = Pipewire.defaultAudioSink.audio.muted
                                        ? 0 : Pipewire.defaultAudioSink.audio.volume * 100
                            }
                        }
                    }


                    // ── اختيار جهاز الخرج الرئيسي ──
                    OutputDeviceSelector {
                        Layout.fillWidth: true
                        targetNode:       Pipewire.defaultAudioSink
                    }
                }
            }


            // ==================== رأس التطبيقات ====================
            RowLayout {
                Layout.fillWidth: true
                visible:          sinkRoot.appStreamList.length > 0
                spacing:          8


                Rectangle {
                    width: 26; height: 26; radius: 9
                    color: Qt.alpha(Theme.m3_secondary, 0.10)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "graphic_eq"; size: 16
                        color: Theme.m3_secondary
                    }
                }


                Text {
                    text:             "التطبيقات المشغلة"
                    font.pixelSize:   12; font.weight: Font.DemiBold
                    color:            Theme.m3_onSurface
                    Layout.fillWidth: true
                }


                Rectangle {
                    height: 16; width: appsCount.implicitWidth + 8
                    radius: 8
                    color:  Qt.alpha(Theme.m3_secondaryContainer, 0.7)
                    Text {
                        id:               appsCount
                        anchors.centerIn: parent
                        text:             sinkRoot.appStreamList.length
                        font.pixelSize:   9; font.weight: Font.Bold
                        color:            Theme.m3_onSecondaryContainer
                    }
                }
            }


            // ==================== التطبيقات ====================
            ScrollView {
                id:                scrollView
                Layout.fillWidth:  true
                Layout.fillHeight: true
                clip:              true
                visible:           sinkRoot.appStreamList.length > 0


                ScrollBar.vertical: ScrollBar {
                    id:     vBar
                    policy: ScrollBar.AsNeeded


                    contentItem: Rectangle {
                        implicitWidth: 3; radius: 2
                        color: vBar.pressed
                            ? Theme.m3_secondary
                            : Qt.alpha(Theme.m3_onSurface, 0.25)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        opacity: vBar.active ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 300 } }
                    }
                    background: Item {}
                }
                ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AlwaysOff }


                ColumnLayout {
                    width:   scrollView.width - (vBar.active ? 10 : 0)
                    spacing: 6


                    Repeater {
                        model: sinkRoot.appStreamList


                        delegate: Item {
                            id: appDelegate
                            Layout.fillWidth: true
                            implicitHeight:   appCard.implicitHeight


                            required property PwNode modelData
                            required property int    index


                            PwObjectTracker { objects: [ modelData ] }


                            opacity: 0.0
                            transform: Translate { id: appSlide; y: 8 }


                            SequentialAnimation {
                                running: true
                                PauseAnimation { duration: 30 + appDelegate.index * 40 }
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: appDelegate; property: "opacity"
                                        from: 0.0; to: 1.0; duration: 240
                                        easing.type: Easing.OutCubic
                                    }
                                    NumberAnimation {
                                        target: appSlide; property: "y"
                                        from: 8; to: 0; duration: 280
                                        easing.type: Easing.OutBack; easing.overshoot: 0.4
                                    }
                                }
                            }


                            Rectangle {
                                id:     appCard
                                width:  parent.width
                                implicitHeight: appCardInner.implicitHeight + 20


                                Behavior on implicitHeight {
                                    NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                                }


                                radius: 16
                                color:  Qt.alpha(Theme.m3_secondaryContainer, 0.18)
                                border.color: Qt.alpha(Theme.m3_secondary, 0.12)
                                border.width: 1


                                ColumnLayout {
                                    id: appCardInner
                                    anchors {
                                        left: parent.left; right: parent.right; top: parent.top
                                        margins: 10
                                    }
                                    spacing: 8


                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10


                                        Rectangle {
                                            width: 32; height: 32; radius: 11
                                            color: Qt.alpha(Theme.m3_secondaryContainer, 0.7)


                                            Image {
                                                anchors.centerIn: parent
                                                visible: source != ""
                                                source: {
                                                    const icon = modelData.properties["application.icon-name"]
                                                        ?? "audio-volume-high-symbolic"
                                                    return `image://icon/${icon}`
                                                }
                                                sourceSize.width: 18; sourceSize.height: 18
                                            }
                                        }


                                        Text {
                                            Layout.fillWidth: true
                                            text: {
                                                const app = modelData.properties["application.name"]
                                                    ?? (modelData.description !== ""
                                                        ? modelData.description : modelData.name)
                                                const media = modelData.properties["media.name"]
                                                return media !== undefined ? `${app} — ${media}` : app
                                            }
                                            font.pixelSize: 13; font.weight: Font.Medium
                                            color: Theme.m3_onSurface
                                            elide: Text.ElideRight
                                        }


                                        Text {
                                            text: `${Math.round((modelData.audio?.volume ?? 0) * 100)}%`
                                            font.pixelSize: 11; font.weight: Font.DemiBold
                                            color: modelData.audio?.muted
                                                ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                                : Theme.m3_secondary
                                            Layout.preferredWidth: 36
                                            horizontalAlignment:   Text.AlignRight
                                            Behavior on color { ColorAnimation { duration: 200 } }
                                        }


                                        Rectangle {
                                            width: 28; height: 28; radius: 9
                                            color: appMuteBtn.containsMouse
                                                ? (modelData.audio.muted
                                                    ? Qt.alpha(Theme.m3_secondary, 0.18)
                                                    : Qt.alpha(Theme.m3_error, 0.15))
                                                : Qt.alpha(Theme.m3_onSurface, 0.06)
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                            scale: appMuteBtn.pressed ? 0.88 : 1.0
                                            Behavior on scale {
                                                NumberAnimation { duration: 120; easing.type: Easing.OutBack }
                                            }


                                            MaterialSymbol {
                                                anchors.centerIn: parent
                                                icon:  modelData.audio.muted ? "volume_off" : "volume_up"
                                                size: 18
                                                animateChange: true
                                                color: modelData.audio.muted
                                                    ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                                    : (appMuteBtn.containsMouse
                                                        ? Theme.m3_error : Theme.m3_secondary)
                                            }


                                            MouseArea {
                                                id:           appMuteBtn
                                                anchors.fill: parent; hoverEnabled: true
                                                cursorShape:  Qt.PointingHandCursor
                                                onClicked:    modelData.audio.muted = !modelData.audio.muted
                                            }
                                        }
                                    }


                                    // ── شريط الصوت ──
                                    StyleSlider {
                                        id:               appSlider
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 35
                                        trackThickness:   15
                                        handleHeight:     35
                                        iconText: "" 
                                        showToolTip: false


                                        value: modelData.audio?.muted
                                            ? 0
                                            : (modelData.audio?.volume ?? 0) * 100


                                        opacity: modelData.audio?.muted ? 0.6 : 1.0
                                        Behavior on opacity { NumberAnimation { duration: 200 } }


                                        colPrimary: modelData.audio?.muted
                                            ? Qt.alpha(Theme.m3_onSurface, 0.2)
                                            : Theme.m3_secondary
                                        colSecondaryContainer: Qt.alpha(Theme.m3_onSurface, 0.09)
                                        handleBorderColor:     Qt.alpha(Theme.m3_outline, 0.25)


                                        onUserMoved: (val) => {
                                            if (modelData.audio) {
                                                if (modelData.audio.muted && val > 0)
                                                    modelData.audio.muted = false
                                                modelData.audio.volume = val / 100
                                            }
                                        }
                                        onIconClicked: {
                                            if (modelData.audio)
                                                modelData.audio.muted = !modelData.audio.muted
                                        }


                                        Connections {
                                            target: modelData.audio
                                            function onVolumeChanged() {
                                                if (!appSlider.pressed)
                                                    appSlider.value = modelData.audio.volume * 100
                                            }
                                            function onMutedChanged() {
                                                if (!appSlider.pressed)
                                                    appSlider.value = modelData.audio.muted
                                                        ? 0 : modelData.audio.volume * 100
                                            }
                                        }
                                    }


                                    // ── اختيار جهاز الخرج للتطبيق ──
                                    OutputDeviceSelector {
                                        Layout.fillWidth: true
                                        targetNode:       modelData
                                    }
                                }
                            }
                        }
                    }


                    Item { height: 4; Layout.fillWidth: true }
                }
            }


            // ==================== حالة فارغة ====================
            Item {
                Layout.fillWidth:  true
                Layout.fillHeight: true
                visible: sinkRoot.appStreamList.length === 0


                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8


                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        icon:           "volume_off"
                        size:           40
                        color:          Qt.alpha(Theme.m3_onSurface, 0.2)
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text:           "لا يوجد تطبيق نشط"
                        font.pixelSize: 12
                        color:          Qt.alpha(Theme.m3_onSurface, 0.35)
                    }
                }
            }
        }
    }


    // ==========================================
    // ===== OutputDeviceSelector Component =====
    // ==========================================
    component OutputDeviceSelector: Rectangle {
        id: selectorRoot


        required property var targetNode
        property bool         expanded: false


        PwObjectTracker {
            id: selectorTracker
            objects: Pipewire.nodes.values
        }


        readonly property var sinkList: Pipewire.nodes.values.filter(n =>
            n.isSink && n.audio !== null && !n.isStream
        )


        Layout.fillWidth: true
        Layout.preferredHeight: expanded
            ? 32 + devicesList.implicitHeight + 16
            : 32


        Behavior on Layout.preferredHeight {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
        }


        radius: 12
        clip:   true   
        color: expanded
            ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
            : Qt.alpha(Theme.m3_onSurface, 0.04)
        border.color: expanded
            ? Qt.alpha(Theme.m3_primary, 0.20)
            : Qt.alpha(Theme.m3_outline, 0.08)
        border.width: 1


        Behavior on color        { ColorAnimation { duration: 200 } }
        Behavior on border.color { ColorAnimation { duration: 200 } }


        // ── الرأس ──
        RowLayout {
            id:                  headerRow
            anchors.left:        parent.left
            anchors.right:       parent.right
            anchors.top:         parent.top
            anchors.leftMargin:  10
            anchors.rightMargin: 8
            height:              32
            spacing:             6


            MaterialSymbol {
                icon: "speaker"; size: 16
                filled: selectorRoot.expanded
                color: selectorRoot.expanded ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.45)
            }


            Text {
                Layout.fillWidth: true
                text:           Pipewire.defaultAudioSink?.description ?? "جهاز الخرج"
                font.pixelSize: 11; font.weight: Font.Medium
                color: expanded ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.55)
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: 200 } }
            }


            Rectangle {
                height: 16; width: countLabel.implicitWidth + 10
                radius: 8
                color:   Qt.alpha(Theme.m3_secondaryContainer, 0.7)
                visible: selectorRoot.sinkList.length > 1
                Text {
                    id:               countLabel
                    anchors.centerIn: parent
                    text:             selectorRoot.sinkList.length
                    font.pixelSize:   9; font.weight: Font.Bold
                    color:            Theme.m3_onSecondaryContainer
                }
            }


            MaterialSymbol {
                icon:     "expand_more"; size: 20
                color:    Qt.alpha(Theme.m3_onSurface, 0.40)
                rotation: selectorRoot.expanded ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            }


            MouseArea {
                anchors.fill: parent
                cursorShape:  Qt.PointingHandCursor
                onClicked:    selectorRoot.expanded = !selectorRoot.expanded
            }
        }


        // ── قائمة الأجهزة ──
        ColumnLayout {
            id:                  devicesList
            anchors.left:        parent.left
            anchors.right:       parent.right
            anchors.top:         headerRow.bottom
            anchors.leftMargin:  6
            anchors.rightMargin: 6
            anchors.topMargin:   4
            spacing:             2
            opacity:             expanded ? 1.0 : 0.0
            Behavior on opacity  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }


            Rectangle {
                Layout.fillWidth:    true
                height:              1
                color:               Qt.alpha(Theme.m3_outline, 0.10)
                Layout.bottomMargin: 2
            }


            Repeater {
                model: selectorRoot.sinkList


                delegate: Rectangle {
                    id: deviceItem
                    Layout.fillWidth: true
                    height: 32; radius: 9


                    required property PwNode modelData


                    readonly property bool isDefault:
                        Pipewire.preferredDefaultAudioSink?.id === modelData.id ||
                        Pipewire.defaultAudioSink?.id === modelData.id


                    readonly property string deviceIcon: {
                        const nm = modelData.name.toLowerCase()
                        const dc = modelData.description.toLowerCase()
                        if (nm.includes("bluez") || dc.includes("bluetooth")) return "bluetooth_audio"
                        if (dc.includes("hdmi")  || dc.includes("displayport")) return "settings_input_hdmi"
                        if (dc.includes("headphone") || dc.includes("headset")) return "headphones"
                        if (nm.includes("usb")   || dc.includes("usb")) return "usb"
                        return "speaker"
                    }


                    color: isDefault
                        ? Qt.alpha(Theme.m3_primaryContainer, 0.55)
                        : (deviceHover.containsMouse
                            ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent")
                    Behavior on color { ColorAnimation { duration: 150 } }


                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8


                        MaterialSymbol {
                            icon: deviceItem.deviceIcon
                            size: 18
                            filled: deviceItem.isDefault
                            color: deviceItem.isDefault ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.70)
                        }


                        Text {
                            Layout.fillWidth: true
                            text: modelData.description !== "" ? modelData.description : modelData.name
                            font.pixelSize: 12
                            font.weight: isDefault ? Font.Bold : Font.Medium
                            color: isDefault ? Theme.m3_primary : Theme.m3_onSurface
                            elide: Text.ElideRight
                        }


                        MaterialSymbol {
                            visible: deviceItem.isDefault
                            icon: "check"
                            size: 18
                            iconWeight: 500
                            color: Theme.m3_primary
                        }
                    }


                    MouseArea {
                        id: deviceHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (selectorRoot.targetNode && selectorRoot.targetNode.isStream) {
                                selectorRoot.targetNode.target = modelData
                            } else {
                                Pipewire.preferredDefaultAudioSink = modelData
                            }
                            selectorRoot.expanded = false
                        }
                    }
                } // deviceItem Rectangle
            } // Repeater
        } // devicesList ColumnLayout
    } // OutputDeviceSelector Component
} // sinkRoot Item