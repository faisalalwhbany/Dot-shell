import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Item {
    id: sliderRoot
    property string icon: ""
    property real value: 0.0
    
    // ربط الألوان الافتراضية بالثيم المولد
    property color activeColor: Theme.m3_primary
    property color inactiveColor: Theme.m3_surfaceContainerHighest
    
    property bool isDragging: false
    
    readonly property int iconSpace: 60 
    readonly property int handleGap: 6  
    readonly property int handleWidth: 6 
    property real trackNearHandleRadius: 2

    signal iconClicked()
    signal userMoved(real newValue)

    Layout.fillWidth: true
    height: 50 

    // 1. الأيقونة المنفصلة (دائرة الأيقونة)
    Rectangle {
        id: iconCircle
        width: 40; height: 40; radius: 20 
        // استخدام لون حاوية منخفض البروز للخلفية
        color: Theme.m3_surfaceContainerLow 
        anchors.left: parent.left; anchors.leftMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        z: 5
        border.color: Qt.alpha(sliderRoot.activeColor, 0.3); border.width: 1

        Text {
            anchors.centerIn: parent
            text: sliderRoot.icon
            font.pixelSize: 20
            // التبديل بين OnPrimary عند السحب و Primary عند السكون
            color: sliderRoot.isDragging ? Theme.m3_primary : sliderRoot.activeColor 
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: sliderRoot.iconClicked()
        }
    }

    Item {
        id: trackArea
        anchors.left: parent.left; anchors.leftMargin: iconSpace
        anchors.right: parent.right
        height: 32; anchors.verticalCenter: parent.verticalCenter

        // 2. الجزء الفعال (Left Track)
        Rectangle {
            id: fillPart
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            width: Math.max(0, (sliderRoot.value * parent.width) - (sliderRoot.isDragging ? 6 : sliderRoot.handleGap) - (sliderRoot.handleWidth / 2))
            height: sliderRoot.isDragging ? 34 : 30
            color: sliderRoot.activeColor // لون Primary
            //radius: 12
            radius: 12
            topRightRadius: sliderRoot.trackNearHandleRadius
            bottomRightRadius: sliderRoot.trackNearHandleRadius

            Behavior on width { enabled: !sliderRoot.isDragging; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        }

        // 3. الجزء غير الفعال (Right Track)
        Rectangle {
            id: emptyPart
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            width: Math.max(0, ((1 - sliderRoot.value) * parent.width) - (sliderRoot.isDragging ? 6 : sliderRoot.handleGap) - (sliderRoot.handleWidth / 2))
            height: sliderRoot.isDragging ? 34 : 30
            color: sliderRoot.inactiveColor // لون Surface Container Highest
            //radius: 12
            radius: 12
            topLeftRadius: sliderRoot.trackNearHandleRadius
            bottomLeftRadius: sliderRoot.trackNearHandleRadius

            Text {
                anchors.right: parent.right; anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(sliderRoot.value * 100) + "%"
                font.pixelSize: 11; font.weight: Font.Bold
                // استخدام OnSurfaceVariant للنصوص الجانبية
                color: Theme.m3_onSurfaceVariant
                opacity: sliderRoot.isDragging ? 1.0 : 0.7
            }

            Behavior on width { enabled: !sliderRoot.isDragging; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        }

        // 4. الرأس المنفصل (Handle)
        Rectangle {
            id: handle
            width: sliderRoot.isDragging ? 8 : sliderRoot.handleWidth 
            height: sliderRoot.isDragging ? 56 : 50 
            radius: 4
            // المقبض يأخذ لون الـ Primary ويتحول لـ PrimaryContainer عند السحب لبروز أكبر
            color: sliderRoot.isDragging ? Theme.m3_primaryContainer : sliderRoot.activeColor
            z: 6
            anchors.verticalCenter: parent.verticalCenter
            x: (sliderRoot.value * parent.width) - (width / 2)

            border.color: Theme.m3_outline
            //border.width: sliderRoot.isDragging ? 1 : 0

            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on x { enabled: !sliderRoot.isDragging; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        // 5. منطقة اللمس
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            
            function update(mouse) {
                let next = Math.max(0, Math.min(1, mouse.x / width));
                sliderRoot.value = next;
                sliderRoot.userMoved(next);
            }
            onPressed: (mouse) => { sliderRoot.isDragging = true; update(mouse); }
            onPositionChanged: (mouse) => { if (pressed) update(mouse); }
            onReleased: { sliderRoot.isDragging = false; }
        }
    }
}