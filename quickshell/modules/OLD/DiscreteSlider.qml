// StyleSlider.qml
import QtQuick
import QtQuick.Controls
import qs.themes 1.0

Slider {
    id: root

    // ==========================================
    // ---- الخصائص الأساسية ----
    // ==========================================
    implicitWidth: parent ? parent.width : 0 
    implicitHeight: 50
    property real trackThickness: 35  
    property real handleWidth: 6      
    property real handleHeight: 50 
    property bool isVertical: false 
    property bool showToolTip: true 
    property bool scrollEnabled: true
    property string toolTipText: "" 

    property color colPrimary: Theme.m3_primary
    property color colOnPrimary: Theme.m3_onPrimary 
    property color colSecondaryContainer: Theme.m3_secondaryContainer
    property color colOnSecondaryContainer: Theme.m3_onSecondaryContainer 
    property color handleBorderColor: Theme.m3_outlineVariant
    property int handleBorderWidth: 1

    property real handleGap: 6
    property real trackNearHandleRadius: 2
    property bool useAnim: true
    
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

    // ==========================================
    // ---- وضع الخطوات (Step Mode) ----
    // ==========================================
    property bool stepMode: false
    property var steps: []
    property int stepCount: 5
    property var stepLabels: []
    property bool showStepDots: stepMode
    property real stepDotSize: 8
    property color stepDotActiveColor: colOnPrimary
    property color stepDotInactiveColor: Qt.alpha(colOnSecondaryContainer, 0.5)

    // القيمة المستخدمة في وضع الخطوات (يتم ربطها بقيمة الشريط عبر Binding)
    property real stepModeValue: value

    // مؤشر الخطوة الحالية (محسوب من قيمة الشريط)
    readonly property int stepIndex: {
        if (!stepMode) return -1
        if (steps.length > 0) {
            for (var i = 0; i < steps.length; ++i) {
                if (Math.abs(steps[i] - value) < 0.001) return i
            }
            return 0
        } else {
            var stepSize = (to - from) / (stepCount - 1)
            return Math.round((value - from) / stepSize)
        }
    }

    readonly property var currentStepValue: {
        if (!stepMode) return value
        if (steps.length > 0 && stepIndex >= 0 && stepIndex < steps.length)
            return steps[stepIndex]
        else {
            var stepSize = (to - from) / (stepCount - 1)
            return from + stepIndex * stepSize
        }
    }

    property bool isDragging: false   // حالة السحب في وضع الخطوات

    // Binding شرطي: في وضع الخطوات، نربط value بـ stepModeValue
    Binding {
        target: root
        property: "value"
        value: root.stepModeValue
        when: root.stepMode
    }

    // ==========================================
    // ---- دوال مساعدة ----
    // ==========================================
    function _calcValueFromX(mouseX) {
        var percent = (mouseX - handleGap) / (width - handleGap * 2)
        percent = Math.max(0, Math.min(1, percent))
        var newVal = from + percent * (to - from)

        if (stepMode) {
            if (steps.length > 0) {
                var closest = steps[0]
                var minDiff = Math.abs(newVal - steps[0])
                for (var i = 1; i < steps.length; ++i) {
                    var diff = Math.abs(newVal - steps[i])
                    if (diff < minDiff) {
                        minDiff = diff
                        closest = steps[i]
                    }
                }
                return closest
            } else {
                var stepSize = (to - from) / (stepCount - 1)
                var stepIndexSnap = Math.round((newVal - from) / stepSize)
                stepIndexSnap = Math.max(0, Math.min(stepCount - 1, stepIndexSnap))
                return from + stepIndexSnap * stepSize
            }
        } else {
            return newVal
        }
    }

    function _updateValue(newVal, isUserAction = false) {
        if (stepMode) {
            if (stepModeValue !== newVal) {
                stepModeValue = newVal
                if (isUserAction) {
                    userMoved(stepModeValue)
                    if (!isDragging) userReleased(stepModeValue)
                }
            }
        } else {
            if (isUserAction) {
                value = newVal
                userMoved(value)
                if (!pressed) userReleased(value)
            } else {
                value = newVal
            }
        }
    }

    function adjustToStepMode() {
        if (!stepMode) return
        if (steps.length > 0) {
            var closest = steps[0]
            var minDiff = Math.abs(stepModeValue - steps[0])
            for (var i = 1; i < steps.length; ++i) {
                var diff = Math.abs(stepModeValue - steps[i])
                if (diff < minDiff) {
                    minDiff = diff
                    closest = steps[i]
                }
            }
            stepModeValue = closest
        } else {
            var stepSize = (to - from) / (stepCount - 1)
            var idx = Math.round((stepModeValue - from) / stepSize)
            idx = Math.max(0, Math.min(stepCount - 1, idx))
            stepModeValue = from + idx * stepSize
        }
    }

    // ==========================================
    // ---- MouseArea (يتولى التفاعل في وضع الخطوات) ----
    // ==========================================
    MouseArea {
        id: sliderMouseArea
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true   // منع سرقة الأحداث لضمان استقبال onReleased حتى خارج الحدود
        cursorShape: (root.stepMode && root.isDragging) || (!root.stepMode && root.pressed) ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: (mouse) => {
            if (root.stepMode) {
                root.isDragging = true
                var newVal = _calcValueFromX(mouse.x)
                _updateValue(newVal, true)
                mouse.accepted = true   // نمنع وصول الحدث للـ Slider
            } else {
                mouse.accepted = false   // نمرر الحدث للـ Slider
            }
        }

        onPositionChanged: (mouse) => {
            if (root.stepMode && root.isDragging) {
                var newVal = _calcValueFromX(mouse.x)
                _updateValue(newVal, true)
                mouse.accepted = true
            } else if (!root.stepMode) {
                mouse.accepted = false
            }
        }

        onReleased: {
            if (root.stepMode) {
                root.isDragging = false
                root.userReleased(root.currentStepValue)
            }
        }

        // عند خروج المؤشر خارج الشريط أثناء السحب، نحرر السحب فورًا لتجنب بقاء المقبض ملتصقًا
        onExited: {
            if (root.stepMode && root.isDragging) {
                root.isDragging = false
                root.userReleased(root.currentStepValue)
            }
        }

        onWheel: (wheel) => {
            if (!root.scrollEnabled) {
                wheel.accepted = false
                return
            }

            if (root.stepMode) {
                var delta = wheel.angleDelta.y > 0 ? -1 : 1
                var newIdx = root.stepIndex + delta
                if (root.steps.length > 0) {
                    newIdx = Math.max(0, Math.min(root.steps.length - 1, newIdx))
                    _updateValue(root.steps[newIdx], true)
                } else {
                    newIdx = Math.max(0, Math.min(root.stepCount - 1, newIdx))
                    var stepSize = (root.to - root.from) / (root.stepCount - 1)
                    _updateValue(root.from + newIdx * stepSize, true)
                }
            } else {
                var step = 5
                var newVal = root.value + (wheel.angleDelta.y > 0 ? step : -step)
                newVal = Math.max(root.from, Math.min(root.to, newVal))
                _updateValue(newVal, true)
            }
            wheel.accepted = true
        }
    }

    // ربط الإشارات الأصلية
    onMoved: {
        if (!stepMode) userMoved(value)
    }
    onPressedChanged: {
        if (!pressed && !stepMode) userReleased(value)
    }

    // مراقبة تغييرات الخصائص لإعادة ضبط القيمة
    onStepModeChanged: adjustToStepMode()
    onStepsChanged: if (stepMode) adjustToStepMode()
    onStepCountChanged: if (stepMode && steps.length === 0) adjustToStepMode()
    onFromChanged: if (stepMode) adjustToStepMode()
    onToChanged: if (stepMode) adjustToStepMode()

    // ==========================================
    // ---- الخلفية (Background) ----
    // ==========================================
    background: Item {
        anchors.fill: parent

        // الجزء النشط (يسار المقبض)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            width: {
                if (stepMode) {
                    var stepPos = 0
                    if (steps.length > 0) {
                        var percent = (currentStepValue - from) / (to - from)
                        stepPos = percent * (parent.width - handleGap * 2)
                    } else {
                        var percentIdx = stepIndex / (stepCount - 1)
                        stepPos = percentIdx * (parent.width - handleGap * 2)
                    }
                    return handleGap + stepPos - ((root.pressed ? 1.5 : 3) / 2 + handleGap)
                } else {
                    return handleGap + (root.visualPosition * (parent.width - handleGap * 2))
                           - ((root.pressed ? 1.5 : 3) / 2 + handleGap)
                }
            }
            height: root.trackThickness 
            color: root.colPrimary
            radius: 10
            topRightRadius: root.trackNearHandleRadius
            bottomRightRadius: root.trackNearHandleRadius

            Behavior on width {
                NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutCubic }
            }
        }

        // الجزء غير النشط (يمين المقبض)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            width: {
                if (stepMode) {
                    var remaining = 1
                    if (steps.length > 0) {
                        var percent = (currentStepValue - from) / (to - from)
                        remaining = 1 - percent
                    } else {
                        var percentIdx = stepIndex / (stepCount - 1)
                        remaining = 1 - percentIdx
                    }
                    return handleGap + remaining * (parent.width - handleGap * 2)
                           - ((root.pressed ? 1.5 : 3) / 2 + handleGap)
                } else {
                    return handleGap + ((1 - root.visualPosition) * (parent.width - handleGap * 2))
                           - ((root.pressed ? 1.5 : 3) / 2 + handleGap)
                }
            }
            height: root.trackThickness 
            color: root.colSecondaryContainer
            radius: 10
            topLeftRadius: root.trackNearHandleRadius
            bottomLeftRadius: root.trackNearHandleRadius

            Behavior on width {
                NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutCubic }
            }
        }

        // نقاط الخطوات (تظهر فقط في stepMode)
        Repeater {
            model: stepMode ? (steps.length > 0 ? steps.length : stepCount) : 0
            delegate: Rectangle {
                required property int index
                readonly property real stepValue: steps.length > 0 ? steps[index] : from + index * (to - from) / (stepCount - 1)
                readonly property real stepPosition: {
                    var percent = (stepValue - from) / (to - from)
                    return handleGap + percent * (parent.width - handleGap * 2)
                }
                readonly property bool isActive: index <= stepIndex

                width: stepDotSize
                height: stepDotSize
                radius: width / 2
                x: stepPosition - width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: isActive ? stepDotActiveColor : stepDotInactiveColor
                z: 2
                visible: Math.abs(stepPosition - (handle.x + handle.width/2)) > (handle.width/2 + 4)
                Behavior on color {
                    ColorAnimation { duration: root.useAnim ? 120 : 0 }
                }
            }
        }
    }

    // ==========================================
    // ---- النص الأيقوني ----
    // ==========================================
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

    // ==========================================
    // ---- المقبض (Handle) ----
    // ==========================================
    handle: Rectangle {
        id: handleRect
        width: root.handleWidth 
        height: root.handleHeight 
        radius: width / 2
        x: {
            if (stepMode) {
                var percent = (currentStepValue - from) / (to - from)
                var pos = percent * (root.width - root.handleGap * 2)
                return root.handleGap + pos - width / 2
            } else {
                return root.handleGap + (root.visualPosition * (root.width - root.handleGap * 2)) - width / 2
            }
        }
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
            
            visible: root.showToolTip && (
                (root.stepMode && (root.isDragging || sliderMouseArea.containsMouse)) ||
                (!root.stepMode && (root.pressed || sliderMouseArea.containsMouse))
            )
            
            text: {
                if (stepMode && stepLabels.length > stepIndex && stepIndex >= 0)
                    return stepLabels[stepIndex]
                else if (root.toolTipText !== "")
                    return root.toolTipText
                else if (stepMode && steps.length > 0 && stepIndex >= 0)
                    return steps[stepIndex].toString()
                else
                    return Math.round(root.value) + "%"
            }
            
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