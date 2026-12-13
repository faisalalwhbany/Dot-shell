// components/Dashboard/MusicTab/MusicControls.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules
import qs.services


RowLayout {
    id: root
    Layout.fillWidth: true
    spacing: 25
    Layout.bottomMargin: 15


    property var musicService
    //readonly property bool hasPlayer: musicService.activePlayer !== null
    // audioService لم يعد ضرورياً لكن نبقيه للتوافق مع الكود القديم
    property var audioService: AudioManager


    // --- زر اختيار مخرج الصوت ---
    /*Item {
        id: sinksWrapper; Layout.preferredWidth: 48; Layout.preferredHeight: 48
        property bool isOpen: false
        AudioSinkPopup {
            id: sinkPopup
            anchors.bottom: parent.top; anchors.bottomMargin: 20; anchors.left: parent.left
            show: parent.isOpen; z: 100
        }
        ControlButton {
            anchors.fill: parent; icon: "speaker"; size: 48
            isToggled: sinksWrapper.isOpen
            onClicked: sinksWrapper.isOpen = !sinksWrapper.isOpen
        }
    }*/
    // --- زر اختيار مخرج الصوت ---
    Item {
        id: sinksWrapper; Layout.preferredWidth: 48; Layout.preferredHeight: 48
        
        // ❌ قمنا بحذف: property bool isOpen: false 


        AudioSinkPopup {
            id: sinkPopup
            anchors.bottom: parent.top; anchors.bottomMargin: 20; anchors.left: parent.left
            // ❌ قمنا بحذف: show: parent.isOpen
            // القائمة الآن تحتفظ بحالتها الافتراضية بنفسها
            z: 100
        }
        ControlButton {
            anchors.fill: parent; icon: "speaker"; size: 48
            
            // ✅ الزر يقرأ حالة القائمة مباشرة
            isToggled: sinkPopup.show 
            
            // ✅ الزر يتحكم في حالة القائمة مباشرة
            onClicked: sinkPopup.show = !sinkPopup.show 
        }
    }


    Item { Layout.fillWidth: true }


    


    // --- زر السابق ---
    ControlButton {
        icon: "skip_previous"; iconFilled: true; size: 56; useSecondaryStyle: true
        enabled: musicService.canPrev
        onClicked: root.musicService.previous()
        //enabled: hasPlayer
    }


    // --- زر التشغيل الرئيسي ---
    Rectangle {
        id: playButton
        width: 84; height: 84
        radius: root.musicService.isPlaying ? 24 : 42
        color: Theme.m3_primaryContainer
        clip: true


        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: playMouse.containsMouse ? 1.0 : 0.6
            shadowVerticalOffset: playMouse.containsMouse ? 5 : 3
            shadowColor: Qt.alpha(Theme.m3_primary, playMouse.containsMouse ? 0.35 : 0.20)
        }


        Behavior on radius { NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }


        scale: playMouse.pressed ? 0.85 : (playMouse.containsMouse ? 1.08 : 1.0)
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }


        Rectangle {
            anchors.fill: parent; radius: parent.radius
            color: Qt.alpha(Theme.m3_onPrimaryContainer, playMouse.pressed ? 0.12 : (playMouse.containsMouse ? 0.08 : 0.0))
            Behavior on color { ColorAnimation { duration: 150 } }
        }


        MaterialSymbol {
            id: playIcon
            anchors.centerIn: parent
            icon: root.musicService.isPlaying ? "pause" : "play_arrow"
            size: 44
            filled: true
            color: Theme.m3_onPrimaryContainer
            anchors.horizontalCenterOffset: icon === "play_arrow" ? 2 : 0
            Behavior on icon {
                SequentialAnimation {
                    NumberAnimation { target: playIcon; property: "scale"; to: 0.3; duration: 120; easing.type: Easing.InBack }
                    PropertyAction { }
                    NumberAnimation { target: playIcon; property: "scale"; to: 1.0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
                }
            }
        }


        MouseArea {
            id: playMouse; anchors.fill: parent
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: root.musicService.togglePlay()
            enabled: musicService.canToggle
        }
        enabled: hasPlayer
    }


    // --- زر التالي ---
    ControlButton {
        icon: "skip_next"; iconFilled: true; size: 56; useSecondaryStyle: true
        enabled: musicService.canNext
        onClicked: root.musicService.next()
        //enabled: hasPlayer
        
    }


    Item { Layout.fillWidth: true }


    // --- زر التحكم بالصوت ---
        // --- زر التحكم بالصوت ---
    Item {
        id: volumeWrapper; Layout.preferredWidth: 48; Layout.preferredHeight: 48

        // الشرط: الماوس فوق الزر أو فوق اللوحة نفسها
        readonly property bool wantShow: btnHover.hovered || popupHover.hovered

        onWantShowChanged: {
            if (wantShow) {
                hideTimer.stop()
                volPopup.show = true
            } else {
                hideTimer.restart()
            }
        }

        // مهلة قصيرة لعبور الفراغ (bottomMargin) بين الزر واللوحة دون أن تختفي
        Timer {
            id: hideTimer
            interval: 200
            onTriggered: volPopup.show = false
        }

        // يغطي حدود الزر فقط (48×48)
        HoverHandler { id: btnHover }

        VolumePopup {
            id: volPopup
            anchors.bottom: parent.top; anchors.bottomMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter

            // يغطي حدود اللوحة فقط
            HoverHandler { id: popupHover }
            // ── لا نمرر volumeValue/isMuted — VolumePopup يقرأ AudioManager مباشرة ──
        }

        ControlButton {
            anchors.fill: parent
            icon: AudioManager.outputMuted ? "volume_off" : "volume_up"
            size: 48
            onClicked: AudioManager.toggleOutputMute()
        }
    }
    


    // --- مكون الزر ---
    component ControlButton: Rectangle {
        id: btn
        property string icon; property int size; property bool isToggled: false
        property bool iconFilled: false
        property bool useSecondaryStyle: false; signal clicked


        width: size; height: size; radius: size / 2; clip: true
        color: isToggled
            ? Theme.m3_secondaryContainer
            : (useSecondaryStyle ? "transparent" : Qt.rgba(255,255,255,0.05))
        border.width: useSecondaryStyle ? 1 : 0
        border.color: Qt.rgba(255,255,255,0.1)


        scale: btnMouse.pressed ? 0.85 : (btnMouse.containsMouse ? 1.05 : 1.0)
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }


        Rectangle {
            anchors.fill: parent; radius: parent.radius
            color: Qt.alpha(Theme.m3_onSurfaceVariant, btnMouse.pressed ? 0.12 : (btnMouse.containsMouse ? 0.08 : 0.0))
            Behavior on color { ColorAnimation { duration: 150 } }
        }


        MaterialSymbol {
            anchors.centerIn: parent
            icon: btn.icon
            size: Math.round(btn.size * 0.5)
            filled: btn.iconFilled || btn.isToggled
            animateChange: true
            color: btn.isToggled ? Theme.m3_onSecondaryContainer : "white"
        }


        MouseArea {
            id: btnMouse; anchors.fill: parent
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
            enabled: btn.enabled
        }
        
        
    }
}