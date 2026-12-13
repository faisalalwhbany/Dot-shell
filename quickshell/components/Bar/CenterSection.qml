// CenterSection.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import "."
import qs.components.Bar.modules

RowLayout {
    id:      centerSectionRoot
    spacing: 12

    // ✅ الساعة والتاريخ
    Clock {
        visible: SettingsManager.showClock || SettingsManager.showDate
    }
}
