import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.services
import qs.components.desktop.widgets.Clock

// ── ClockWidget.qml ── الملف الرئيسي
// لا يحتوي على أي منطق وقت — كل شيء في ClockTime Singleton

M3WidgetSurface {
    id: root

    

    width: 530
    height: 270

    // ── خلفية متدرجة ──
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.08) }
            GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.02) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.06) }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 18

        // ── يسار: الساعة الرقمية ──
        DigitalClock {
            Layout.preferredWidth: 182
            Layout.fillHeight: true
        }

        // ── يمين: الساعة التناظرية ──
        AnalogClock {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}