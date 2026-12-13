// SettingsPopup.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.modules
import qs.services

FloatingWindow {
    id: settingsPopup

    IpcHandler {
        target: "settings"
        function open(): void { settingsPopup.open() }
        function openSection(index: int): void { settingsPopup.open(index) }
        function toggle(): void {
            if (settingsPopup.isOpened) settingsPopup.close()
            else settingsPopup.open()
        }
        function close(): void { settingsPopup.close() }
        function reload(): void { SettingsManager.reloadFromDisk() }
        function save(): void { SettingsManager.forceSaveNow() }
    }

    // خاصية تسمح بفتح اللوحة مباشرة على تبويب محدد من الخارج
    property int requestedSection: 0

    title: "الإعدادات"
    visible: false
    minimumSize: Qt.size(980, 740)
    color: "transparent"

    property bool isOpened: false
    property var settingsWindowRef: null

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0

    // ثوابت فيزياء الحركة (M3 Expressive Spring Tokens)
    readonly property int springFast: 210
    readonly property int springMedium: 360
    readonly property real cardRadius: 32

    function open(sectionIndex) {
        if (sectionIndex !== undefined) {
            requestedSection = sectionIndex
        }
        settingsPopup.visible = true
        isOpened = true
        focusScope.forceActiveFocus()

        if (!settingsLoader.active) {
            settingsLoader.active = true
        } else if (settingsWindowRef) {
            settingsWindowRef.activeSection = requestedSection
        }
    }

    function close() {
        SettingsManager.forceSaveNow()
        isOpened = false
    }

    Item {
        id: focusScope
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: settingsPopup.close()
        Keys.onPressed: event => {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_W) {
                settingsPopup.close()
                event.accepted = true
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                if (settingsPopup.settingsWindowRef) {
                    settingsPopup.settingsWindowRef.focusSearch()
                    event.accepted = true
                }
            } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Down) {
                if (settingsPopup.settingsWindowRef) {
                    settingsPopup.settingsWindowRef.nextSection()
                    event.accepted = true
                }
            } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Up) {
                if (settingsPopup.settingsWindowRef) {
                    settingsPopup.settingsWindowRef.prevSection()
                    event.accepted = true
                }
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_S) {
                SettingsManager.forceSaveNow()
                if (settingsPopup.settingsWindowRef) {
                    settingsPopup.settingsWindowRef.showToast(
                        settingsPopup.isRtl ? "تم حفظ الإعدادات في settings.json" : "Settings saved to settings.json",
                        "cloud_done",
                        "primary"
                    )
                }
                event.accepted = true
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_R) {
                SettingsManager.reloadFromDisk()
                event.accepted = true
            }
        }

        // خلفية معتمة خفيفة (Scrim) لتركيز الانتباه
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: settingsPopup.isOpened ? 0.48 : 0.0
            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }

            MouseArea {
                anchors.fill: parent
                onClicked: settingsPopup.close()
            }
        }

        // حاوية النافذة المتحركة
        Item {
            id: popupWrapper
            anchors.centerIn: parent
            width: parent.width
            height: parent.height

            scale: settingsPopup.isOpened ? 1.0 : 0.94
            opacity: settingsPopup.isOpened ? 1.0 : 0.0
            transform: Translate {
                y: settingsPopup.isOpened ? 0 : 18
                Behavior on y {
                    NumberAnimation {
                        duration: settingsPopup.isOpened ? settingsPopup.springMedium : 200
                        easing.type: settingsPopup.isOpened ? Easing.OutBack : Easing.InCubic
                        easing.overshoot: 1.08
                    }
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: settingsPopup.isOpened ? settingsPopup.springMedium : 200
                    easing.type: settingsPopup.isOpened ? Easing.OutBack : Easing.InCubic
                    easing.overshoot: 1.06
                }
            }
            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
            }

            onOpacityChanged: {
                if (opacity === 0.0 && !settingsPopup.isOpened) {
                    settingsPopup.visible = false
                    // تفريغ الواجهة من الذاكرة عند الإغلاق لتوفير الرام
                    settingsLoader.active = false
                    settingsPopup.settingsWindowRef = null
                }
            }

            // 1) طبقة الظل الخارجية المنفصلة للأداء العالي
            Rectangle {
                id: shadowRect
                anchors.fill: parent
                radius: settingsPopup.cardRadius
                color: Theme.m3_surfaceContainer
                visible: false
            }

            MultiEffect {
                source: shadowRect
                anchors.fill: shadowRect
                shadowEnabled: true
                shadowBlur: 1.0
                shadowVerticalOffset: 16
                shadowColor: Qt.rgba(0, 0, 0, 0.52)
            }

            // 2) مصدر قناع الحواف الدائرية الناعمة (Anti-Aliased Rounded Mask)
            Item {
                id: cardMaskSource
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Rectangle {
                    anchors.fill: parent
                    radius: settingsPopup.cardRadius
                    color: "white"
                }
            }

            // 3) هيكل البطاقة المقصوص بالقناع الدائري
            Item {
                id: maskedContainer
                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: cardMaskSource
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }

                Rectangle {
                    id: popupCard
                    anchors.fill: parent
                    color: Theme.m3_surfaceContainer

                    // إضاءة محيطية علوية ناعمة (Expressive Ambient Top Glow)
                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 180
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.24) }
                            GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.10) }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }

                    // هالة لونية جانبية خفيفة لإبراز العمق الزجاجي
                    Rectangle {
                        width: 260
                        height: 260
                        radius: 130
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        anchors.bottomMargin: -90
                        anchors.rightMargin: -60
                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.14)
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: mouse => mouse.accepted = true
                        onPressed: mouse => mouse.accepted = true
                    }

                    // واجهة الإعدادات المحمّلة عند الطلب
                    Loader {
                        id: settingsLoader
                        anchors.fill: parent
                        active: false
                        sourceComponent: Component {
                            SettingsWindow {
                                id: settingsWindowInner
                                anchors.fill: parent
                                Component.onCompleted: {
                                    settingsPopup.settingsWindowRef = settingsWindowInner
                                    settingsWindowInner.activeSection = settingsPopup.requestedSection
                                }
                            }
                        }
                    }

                    // زر الإغلاق: ثابت في أقصى اليمين دائماً (M3Button)
                    M3Button {
                        id: closePill
                        z: 20
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 24
                        anchors.rightMargin: 28

                        icon: "close"
                        iconSize: 19
                        iconRotation: hovered ? 90 : 0
                        variant: "subtleDanger"
                        size: "s"
                        tooltip: settingsPopup.isRtl ? "إغلاق (Esc)" : "Close (Esc)"
                        tooltipBelow: true
                        onClicked: settingsPopup.close()
                    }
                }
            }

            // 4) إطار خارجي وداخلي زجاجي رفيع لإبراز الحواف (Glass Rim Highlight)
            Rectangle {
                anchors.fill: parent
                radius: settingsPopup.cardRadius
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.40)
                border.width: 1

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: settingsPopup.cardRadius - 1
                    color: "transparent"
                    border.color: Qt.alpha(Theme.m3_onSurface, 0.08)
                    border.width: 1
                }
            }
        }
    }
}