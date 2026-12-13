// StyleSlider.qml
import QtQuick
import QtQuick.Controls
import qs.themes 1.0
import qs.modules

Slider {
    id: root

    // ==========================================
    // ---- حجم M3 الرسمي (xs | s | m | l | xl) ----
    // ==========================================
    property string size: "m"

    readonly property var _sizeMap: ({
        "xs": { trackHeight: 16, handleHeight: 44, handleWidth: 4, trackRadius: 8,  iconSize: 0  },
        "s":  { trackHeight: 24, handleHeight: 44, handleWidth: 4, trackRadius: 8,  iconSize: 0  },
        "m":  { trackHeight: 40, handleHeight: 52, handleWidth: 4, trackRadius: 12, iconSize: 24 },
        "l":  { trackHeight: 56, handleHeight: 68, handleWidth: 4, trackRadius: 16, iconSize: 24 },
        "xl": { trackHeight: 96, handleHeight: 108,handleWidth: 4, trackRadius: 28, iconSize: 32 },
    })

    readonly property var _sz: _sizeMap[size] ?? _sizeMap["m"]

    // ==========================================
    // ---- الخصائص الأساسية ----
    // ==========================================
    implicitWidth:  parent ? parent.width : 0
    implicitHeight: _sz.handleHeight

    // ── تأخذ قيمها من _sz تلقائياً، قابلة للتجاوز يدوياً ──
    property real trackThickness: _sz.trackHeight
    property real handleWidth:    _sz.handleWidth
    property real handleHeight:   _sz.handleHeight
    property real trackRadius:    _sz.trackRadius
    property int  iconSize:       _sz.iconSize > 0 ? _sz.iconSize : 20

    property bool   isVertical:    false
    property bool   showToolTip:   true
    property bool   scrollEnabled: true
    property string toolTipText:   ""

    property color colPrimary:              Theme.m3_primary
    property color colOnPrimary:            Theme.m3_onPrimary
    property color colSecondaryContainer:   Theme.m3_secondaryContainer
    property color colOnSecondaryContainer: Theme.m3_onSecondaryContainer
    property color handleBorderColor:       Theme.m3_outlineVariant
    property int   handleBorderWidth:       1

    property real   handleGap:             6
    property real   trackNearHandleRadius: 2
    property bool   useAnim:               true

    property string iconText:       ""
    property string iconFontFamily: ""

    from:    0
    to:      100
    value:   50
    padding: 0

    signal userMoved(real value)
    signal userReleased(real value)
    signal iconClicked()

    // ==========================================
    // ---- وضع الخطوات (Step Mode) ----
    // ==========================================
    property bool   stepMode:  false
    property var    steps:     []
    property int    stepCount: 5
    property var    stepLabels: []
    property bool   showStepDots:        stepMode
    property real   stepDotSize:         _sz.trackHeight * 0.22
    property color  stepDotActiveColor:  colOnPrimary
    property color  stepDotInactiveColor: Qt.alpha(colOnSecondaryContainer, 0.5)

    property real stepModeValue: value

    readonly property int stepIndex: {
        if (!stepMode) return -1
        if (steps.length > 0) {
            for (var i = 0; i < steps.length; ++i)
                if (Math.abs(steps[i] - value) < 0.001) return i
            return 0
        } else {
            var ss = (to - from) / (stepCount - 1)
            return Math.round((value - from) / ss)
        }
    }

    readonly property var currentStepValue: {
        if (!stepMode) return value
        if (steps.length > 0 && stepIndex >= 0 && stepIndex < steps.length)
            return steps[stepIndex]
        var ss = (to - from) / (stepCount - 1)
        return from + stepIndex * ss
    }

    property bool isDragging: false

    Binding {
        target: root
        property: "value"
        value: root.stepModeValue
        when: root.stepMode
    }

    // ==========================================
    // ---- الحسابات الحركية ----
    // ==========================================
    readonly property bool _isInteracting: root.pressed || root.isDragging

    readonly property real _logicalCenterX: {
        if (root.width <= 0) return root.handleGap
        return root.handleGap + (root.visualPosition * (root.width - root.handleGap * 2))
    }

    property real _animCenterX: _logicalCenterX
    Behavior on _animCenterX {
        NumberAnimation { duration: root.useAnim ? 150 : 0; easing.type: Easing.OutQuad }
    }

    property real baseVisualGap: 6
    property real _currentGap: _isInteracting ? Math.max(0, baseVisualGap - 0.5) : baseVisualGap
    Behavior on _currentGap {
        NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutQuad }
    }

    property real _currentHandleWidth: _isInteracting
        ? Math.max(3, root.handleWidth * 0.5)
        : root.handleWidth
    Behavior on _currentHandleWidth {
        NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutQuad }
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
                    if (diff < minDiff) { minDiff = diff; closest = steps[i] }
                }
                return closest
            } else {
                var ss = (to - from) / (stepCount - 1)
                var idx = Math.round((newVal - from) / ss)
                return from + Math.max(0, Math.min(stepCount - 1, idx)) * ss
            }
        }
        return newVal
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
            value = newVal
            if (isUserAction) {
                userMoved(value)
                if (!pressed) userReleased(value)
            }
        }
    }

    function adjustToStepMode() {
        if (!stepMode) return
        if (steps.length > 0) {
            var closest = steps[0]; var minDiff = Math.abs(stepModeValue - steps[0])
            for (var i = 1; i < steps.length; ++i) {
                var diff = Math.abs(stepModeValue - steps[i])
                if (diff < minDiff) { minDiff = diff; closest = steps[i] }
            }
            stepModeValue = closest
        } else {
            var ss = (to - from) / (stepCount - 1)
            var idx = Math.max(0, Math.min(stepCount - 1, Math.round((stepModeValue - from) / ss)))
            stepModeValue = from + idx * ss
        }
    }

    // ==========================================
    // ---- التفاعل (MouseArea) ----
    // ==========================================
    MouseArea {
        id: sliderMouseArea
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root._isInteracting ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: (mouse) => {
            if (root.stepMode) {
                root.isDragging = true
                _updateValue(_calcValueFromX(mouse.x), true)
                mouse.accepted = true
            } else { mouse.accepted = false }
        }

        onPositionChanged: (mouse) => {
            if (root.stepMode && root.isDragging) {
                _updateValue(_calcValueFromX(mouse.x), true)
                mouse.accepted = true
            } else if (!root.stepMode) { mouse.accepted = false }
        }

        onReleased: {
            if (root.stepMode) { root.isDragging = false; root.userReleased(root.currentStepValue) }
        }

        onExited: {
            if (root.stepMode && root.isDragging) { root.isDragging = false; root.userReleased(root.currentStepValue) }
        }

        onWheel: (wheel) => {
            if (!root.scrollEnabled) { wheel.accepted = false; return }
            if (root.stepMode) {
                var delta = wheel.angleDelta.y > 0 ? -1 : 1
                var newIdx = root.stepIndex + delta
                if (root.steps.length > 0) {
                    newIdx = Math.max(0, Math.min(root.steps.length - 1, newIdx))
                    _updateValue(root.steps[newIdx], true)
                } else {
                    newIdx = Math.max(0, Math.min(root.stepCount - 1, newIdx))
                    _updateValue(root.from + newIdx * (root.to - root.from) / (root.stepCount - 1), true)
                }
            } else {
                var newVal = Math.max(root.from, Math.min(root.to, root.value + (wheel.angleDelta.y > 0 ? 5 : -5)))
                _updateValue(newVal, true)
            }
            wheel.accepted = true
        }
    }

    onMoved:          { if (!stepMode) userMoved(value) }
    onPressedChanged: { if (!pressed && !stepMode) userReleased(value) }
    onStepModeChanged:  adjustToStepMode()
    onStepsChanged:     if (stepMode) adjustToStepMode()
    onStepCountChanged: if (stepMode && steps.length === 0) adjustToStepMode()
    onFromChanged:      if (stepMode) adjustToStepMode()
    onToChanged:        if (stepMode) adjustToStepMode()

    // ==========================================
    // ---- الخلفية والنقاط (Background) ----
    // ==========================================
    background: Item {
        anchors.fill: parent

        // الجزء النشط
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            width: Math.max(0, root._animCenterX - (root._currentHandleWidth / 2) - root._currentGap)
            height: root.trackThickness
            color: root.colPrimary
            radius: root.trackRadius
            topRightRadius:    root.trackNearHandleRadius
            bottomRightRadius: root.trackNearHandleRadius
        }

        // الجزء غير النشط
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            width: Math.max(0, parent.width - root._animCenterX - (root._currentHandleWidth / 2) - root._currentGap)
            height: root.trackThickness
            color: root.colSecondaryContainer
            radius: root.trackRadius
            topLeftRadius:    root.trackNearHandleRadius
            bottomLeftRadius: root.trackNearHandleRadius
        }

        // نقاط الخطوات
        Repeater {
            model: stepMode ? (steps.length > 0 ? steps.length : stepCount) : 0
            delegate: Rectangle {
                required property int index
                readonly property real stepValue: root.steps.length > 0
                    ? root.steps[index]
                    : root.from + index * (root.to - root.from) / (root.stepCount - 1)
                readonly property real stepPosition: {
                    var pct = (root.to > root.from) ? (stepValue - root.from) / (root.to - root.from) : 0
                    return root.handleGap + pct * (parent.width - root.handleGap * 2)
                }
                readonly property bool isActive: index <= root.stepIndex

                width: root.stepDotSize; height: root.stepDotSize; radius: width / 2
                x: stepPosition - width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: isActive ? root.stepDotActiveColor : root.stepDotInactiveColor
                z: 2
                visible: root.showStepDots &&
                         Math.abs(stepPosition - root._animCenterX) > (root._currentHandleWidth / 2 + root.baseVisualGap - 2)
                Behavior on color { ColorAnimation { duration: root.useAnim ? 120 : 0 } }
            }
        }
    }

    // ==========================================
    // ---- الأيقونة النصية (تم التعديل هنا) ----
    // ==========================================
    
    Text {
        id: sliderIconText
        text: root.iconText
        font.family: root.iconFontFamily
        font.pixelSize: root.iconSize
        
        anchors.verticalCenter: parent.verticalCenter
        
        // الموضع الافتراضي للأيقونة على اليمين مع ترك مسافة بسيطة
        property real defaultX: parent.width - width - 12
        
        // التحقق مما إذا كان المقبض اقترب بدرجة تغطي الأيقونة
        property bool isOverlapped: (root._animCenterX + (root._currentHandleWidth / 2) + 16) >= defaultX
        
        // تغيير الموضع: إذا اقترب المقبض، تقفز خلفه. وإلا تبقى في موقعها الافتراضي
        x: isOverlapped ? Math.max(root.handleGap, root._animCenterX - (root._currentHandleWidth / 2) - width - 12) : defaultX
        
        // تغيير اللون
        color: isOverlapped ? root.colOnPrimary : root.colPrimary
        
        z: 4 
        visible: root.iconText !== "" && _sz.iconSize > 0 
        
        // 1. السر هنا: إذا كانت متداخلة (isOverlapped)، نلغي وقت الانيميشن (0) لتتحرك بنفس سرعة المقبض
        // وإذا ابتعد المقبض، تعود لمكانها بانيميشن ناعم (300)
        Behavior on x { 
            NumberAnimation { 
                duration: sliderIconText.isOverlapped ? 0 : 300 
                easing.type: Easing.OutCubic 
            } 
        }
        
        Behavior on color { ColorAnimation { duration: 150 } }

        // 2. تأثير "قفزة مرنة" (Pop) عند انتقال الأيقونة خلف المقبض لإعطاء شعور احترافي
        scale: 1.0
        onIsOverlappedChanged: {
            if (isOverlapped) {
                popAnim.restart()
            }
        }

        SequentialAnimation {
            id: popAnim
            NumberAnimation { target: sliderIconText; property: "scale"; from: 0.5; to: 1.15; duration: 200; easing.type: Easing.OutBack }
            NumberAnimation { target: sliderIconText; property: "scale"; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
        }
    }

    // ==========================================
    // ---- المقبض (Handle) ----
    // ==========================================
    handle: Rectangle {
        id: handleRect
        width:  root._currentHandleWidth
        height: root.handleHeight
        radius: width / 2
        x: root._animCenterX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        color:        root.colPrimary
        border.color: root.handleBorderColor
        border.width: root.handleBorderWidth
        z: 3

        ToolTip {
            id: sliderTip
            parent: root.handle
            visible: root.showToolTip && (root._isInteracting || sliderMouseArea.containsMouse)

            text: {
                if (stepMode && stepLabels.length > stepIndex && stepIndex >= 0)
                    return stepLabels[stepIndex]
                if (root.toolTipText !== "") return root.toolTipText
                if (stepMode && steps.length > 0 && stepIndex >= 0)
                    return steps[stepIndex].toString()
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
                verticalAlignment:   Text.AlignVCenter
            }

            background: Rectangle {
                implicitWidth:  root.isVertical ? 25 : sliderTip.contentItem.implicitWidth + 16
                implicitHeight: root.isVertical ? 25 : sliderTip.contentItem.implicitHeight + 10
                color:    root.isVertical ? root.colPrimary : root.colSecondaryContainer
                radius:   8
                rotation: root.isVertical ? -90 : 0

                Rectangle {
                    width: 10; height: 10; color: parent.color; rotation: 45
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top:          root.isVertical  ? parent.top    : undefined
                    anchors.topMargin:    root.isVertical  ? -4            : 0
                    anchors.bottom:       !root.isVertical ? parent.bottom : undefined
                    anchors.bottomMargin: !root.isVertical ? -4            : 0
                    z: -1
                }
            }
        }
    }
}