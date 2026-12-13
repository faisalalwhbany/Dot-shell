// StyleSlider.qml
import QtQuick
import QtQuick.Controls
import qs.themes 1.0

Slider {
    id: root

    // ==========================================
    // ---- خصائص التحكم ----
    // ==========================================
    implicitWidth: parent ? parent.width : 0 
    implicitHeight: 50
    property real trackThickness: 35  
    property real handleWidth: 6      
    property real handleHeight: 50 
       
    // 🔥 الخصائص الجديدة
    property bool isVertical: false 
    property bool showToolTip: true 
    property bool scrollEnabled: true
    
    property string toolTipText: "" 


    // ---- الألوان ----
    property color colPrimary: Theme.m3_primary
    property color colOnPrimary: Theme.m3_onPrimary 
    property color colSecondaryContainer: Theme.m3_secondaryContainer
    property color colOnSecondaryContainer: Theme.m3_onSecondaryContainer 
    property color handleBorderColor: Theme.m3_outlineVariant
    property int handleBorderWidth: 1

    property real handleGap: 6
    property real trackNearHandleRadius: 2
    property bool useAnim: true
    
    // ---- خصائص الأيقونة النصية ----
    property string iconText: "" 
    property string iconFontFamily: "" 
    property int iconSize: 24    
    
    from: 0
    to: 100
    value: 50 

    signal userMoved(real value)
    signal userReleased(real value)
    signal iconClicked() 
    
    padding: 0 

    MouseArea {
        id: sliderMouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        
        onPressed: (mouse) => mouse.accepted = false
        
        // 🔥 تم ربط التمرير بالخاصية scrollEnabled
        onWheel: (wheel) => {
            if (!root.scrollEnabled) {
                wheel.accepted = false; // تجاهل الحدث ليسمح للشريط الأم بالتمرير
                return;
            }
            
            let step = 5; 
            if (wheel.angleDelta.y > 0) {
                root.value = Math.min(root.to, root.value + step);
            } else if (wheel.angleDelta.y < 0) {
                root.value = Math.max(root.from, root.value - step);
            }
            root.userMoved(root.value);
            wheel.accepted = true; 
        }
    }

    onMoved: userMoved(value)
    onPressedChanged: if (!pressed) userReleased(value)

    background: Item {
        anchors.fill: parent

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            width: root.handleGap + (root.visualPosition * (parent.width - root.handleGap * 2))
                   - ((root.pressed ? 1.5 : 3) / 2 + root.handleGap)
            height: root.trackThickness 
            color: root.colPrimary
            radius: 10
            topRightRadius: root.trackNearHandleRadius
            bottomRightRadius: root.trackNearHandleRadius

            Behavior on width {
                NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutCubic }
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            width: root.handleGap + ((1 - root.visualPosition) * (parent.width - root.handleGap * 2))
                   - ((root.pressed ? 1.5 : 3) / 2 + root.handleGap)
            height: root.trackThickness 
            color: root.colSecondaryContainer
            radius: 10
            topLeftRadius: root.trackNearHandleRadius
            bottomLeftRadius: root.trackNearHandleRadius

            Behavior on width {
                NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutCubic }
            }
        }
    }

    Text {
        id: sliderIconText
        text: root.iconText
        font.family: root.iconFontFamily 
        font.pixelSize: root.iconSize
        color: (root.visualPosition * root.width) > x ? root.colOnPrimary : root.colPrimary 
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 15 
        z: 2 
        visible: root.iconText !== ""
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    handle: Rectangle {
        width: root.handleWidth 
        height: root.handleHeight 
        radius: width / 2
        x: root.handleGap + (root.visualPosition * (root.width - root.handleGap * 2)) - width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.colPrimary
        border.color: root.handleBorderColor
        border.width: root.handleBorderWidth
        z: 3 

        Behavior on x {
            NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutCubic }
        }

        ToolTip {
            id: sliderTip 
            parent: root.handle
            
            visible: root.showToolTip && (root.pressed || sliderMouseArea.containsMouse)
            
            //text: Math.round(root.value) + "%"
            // عدّل في ToolTip
            text: root.toolTipText !== "" ? root.toolTipText : Math.round(root.value) + "%"  // ✅

            
            x: root.isVertical ? 15 : (parent.width - width) / 2
            y: root.isVertical ? 45 : -height - 10 
            
            contentItem: Text {
                text: sliderTip.text 
                color: root.isVertical ? "black" : root.colOnSecondaryContainer 
                font.pixelSize: root.isVertical ? 10 : 12
                font.bold: true
                rotation: root.isVertical ? 90 : 0 
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            
            background: Rectangle {
                implicitWidth: root.isVertical ? 25 : sliderTip.contentItem.implicitWidth + 16
                implicitHeight: root.isVertical ? 25 : sliderTip.contentItem.implicitHeight + 10
                color: root.isVertical ? root.colPrimary : root.colSecondaryContainer 
                radius: 8
                rotation: root.isVertical ? -90 : 0 

                Rectangle {
                    width: 10; height: 10
                    color: parent.color
                    rotation: 45
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: root.isVertical ? parent.top : undefined
                    anchors.topMargin: root.isVertical ? -4 : 0
                    anchors.bottom: !root.isVertical ? parent.bottom : undefined
                    anchors.bottomMargin: !root.isVertical ? -4 : 0
                    z: -1
                }
            }
        }
    }
}