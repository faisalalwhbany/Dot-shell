// OptionsPopup.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import qs.themes 1.0

Popup {
    id: optionsPopup

    // ── Properties ────────────────────────────────────────────
    property bool   showHiddenApps: false
    property bool   compactMode:    false
    property bool   showStats:      true

    // ── Signals ───────────────────────────────────────────────
    signal toggleHidden()
    signal toggleCompact()
    signal toggleStats()
    signal clearRecents()
    signal clearFavorites()
    signal clearPins()

    // ── Popup config ──────────────────────────────────────────
    width:  280
    height: optInner.implicitHeight + 32
    modal:  false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    background: Rectangle {
        radius: 28
        color:  Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:  true
            shadowColor:    Qt.alpha(Theme.m3_shadow, 0.18)
            shadowBlur:     0.6
            shadowVerticalOffset: 8
        }
    }

    // ── Enter / Exit animations ────────────────────────────────
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale";   from: 0.88; to: 1; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 180; easing.type: Easing.InCubic }
            NumberAnimation { property: "scale";   from: 1; to: 0.92; duration: 180; easing.type: Easing.InCubic }
        }
    }

    // ── Content ───────────────────────────────────────────────
    ColumnLayout {
        id: optInner
        anchors.top:   parent.top
        anchors.left:  parent.left
        anchors.right: parent.right
        anchors.margins: 14
        spacing: 4

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            Text {
                text: "󰢓"
                font.pixelSize: 18
                color: Theme.m3_primary
            }
            Text {
                text: "خيارات متقدمة"
                font.pixelSize: 14; font.weight: Font.Bold
                color: Theme.m3_onSurface
                Layout.fillWidth: true
            }
            // زر الإغلاق
            Rectangle {
                width: 28; height: 28; radius: 14
                color: closeM.containsMouse
                    ? Qt.alpha(Theme.m3_onSurface, 0.1)
                    : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }
                Text {
                    anchors.centerIn: parent
                    text: "󰅖"; font.pixelSize: 13
                    color: Theme.m3_onSurfaceVariant
                }
                MouseArea {
                    id: closeM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: optionsPopup.close()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true; height: 1
            color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
            Layout.bottomMargin: 4
        }

        // Toggle rows
        ToggleRow {
            trLabel:   "عرض التطبيقات المخفية"
            trIcon:    "󰜌"
            trChecked: optionsPopup.showHiddenApps
            onTrToggled: optionsPopup.toggleHidden()
        }
        ToggleRow {
            trLabel:   "وضع الكثافة"
            trIcon:    "󰙖"
            trChecked: optionsPopup.compactMode
            onTrToggled: optionsPopup.toggleCompact()
        }
        ToggleRow {
            trLabel:   "عرض الإحصائيات"
            trIcon:    "󰄺"
            trChecked: optionsPopup.showStats
            onTrToggled: optionsPopup.toggleStats()
        }

        Rectangle {
            Layout.fillWidth: true; height: 1
            color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
            Layout.topMargin: 4; Layout.bottomMargin: 4
        }

        Text {
            text: "إعادة ضبط"
            font.pixelSize: 11; font.weight: Font.DemiBold
            color: Qt.alpha(Theme.m3_error, 0.7)
            Layout.leftMargin: 4
        }

        // Reset rows
        Repeater {
            model: [
                { icon:"󰎟", label:"مسح سجل المؤخراً", sig:"recents"   },
                { icon:"󰄰", label:"مسح جميع المفضلة", sig:"favorites" },
                { icon:"󰐄", label:"إلغاء تثبيت الكل", sig:"pins"      },
            ]
            delegate: Rectangle {
                Layout.fillWidth: true
                height: 40; radius: 12
                color: rM.containsMouse
                    ? Qt.alpha(Theme.m3_errorContainer, 0.5)
                    : "transparent"
                Behavior on color { ColorAnimation { duration: 130 } }
                scale: rM.pressed ? 0.95 : 1.0
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    spacing: 10
                    Rectangle {
                        width: 30; height: 30; radius: 10
                        color: Qt.alpha(Theme.m3_errorContainer, 0.6)
                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            font.pixelSize: 14
                            color: Theme.m3_error
                        }
                    }
                    Text {
                        text: modelData.label
                        font.pixelSize: 12
                        color: Theme.m3_onSurface
                        Layout.fillWidth: true
                    }
                }
                MouseArea {
                    id: rM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.sig === "recents")   optionsPopup.clearRecents()
                        if (modelData.sig === "favorites") optionsPopup.clearFavorites()
                        if (modelData.sig === "pins")      optionsPopup.clearPins()
                        optionsPopup.close()
                    }
                }
            }
        }
    }
}