import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Rectangle {
    id: btn
    property string icon: ""
    property int iconSize: 15
    property bool isPrimary: false // زر التشغيل الرئيسي
    property bool isActive: false  // حالة تفعيل (للعشوائي والتكرار)
    property bool isEnabled: true  // حالة التفعيل بناءً على الخدمة
    property real normalRadius: 17
    property real pressedRadius: 11
    property real pressedScale: 0.88
    property real springRadius: 6
    
    // خصائص لربط الحالة من الملف الأب
    property bool editMode: false
    property color btnBase: Theme.m3_onSurface
    
    signal clicked()

    radius: btnMouse.pressed ? pressedRadius : normalRadius
    color: isPrimary ? Theme.m3_primary 
           : (isActive ? Qt.alpha(Theme.m3_primary, 0.28) 
                       : Qt.alpha(btnBase, btnMouse.containsMouse ? 0.20 : 0.12))
    opacity: (!editMode && isEnabled) ? 1 : 0.35
    scale: btnMouse.pressed ? pressedScale : 1.0

    Behavior on radius { SpringAnimation { spring: btn.springRadius; damping: 0.4 } }
    Behavior on scale { SpringAnimation { spring: 6.5; damping: 0.28 } }
    Behavior on color { ColorAnimation { duration: 150 } }

    Text {
        anchors.centerIn: parent
        text: btn.icon
        font.pixelSize: btn.iconSize
        color: btn.isPrimary ? Theme.m3_onPrimary 
                             : (btn.isActive ? Theme.m3_primary : Theme.m3_onSurface)
    }

    MouseArea {
        id: btnMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: !btn.editMode && btn.isEnabled
        onClicked: btn.clicked()
    }
}