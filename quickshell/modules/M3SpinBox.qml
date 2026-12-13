// qs/components/M3SpinBox.qml

import QtQuick
import QtQuick.Controls
import qs.themes 1.0
import qs.Config

SpinBox {
    id: control

    // ── واجهة "حقيقية" بالأرقام العشرية ──
    property real realFrom: 0
    property real realTo: 1
    property real realStepSize: 0.01
    property real realValue: 0
    property int decimals: 2
    property color accent: Theme.m3_primary

    readonly property int factor: Math.pow(10, decimals)

    from: Math.round(realFrom * factor)
    to: Math.round(realTo * factor)
    stepSize: Math.max(1, Math.round(realStepSize * factor))
    editable: true

    // ── Locale ثابت (en_US) يحل مشكلة رفض الفاصلة العشرية "." ──
    locale: Qt.locale("en_US")

    validator: DoubleValidator {
        bottom: Math.min(control.realFrom, control.realTo)
        top: Math.max(control.realFrom, control.realTo)
        decimals: control.decimals
        notation: DoubleValidator.StandardNotation
        locale: "en_US"
    }

    textFromValue: function(value, loc) {
        return (value / control.factor).toFixed(control.decimals)
    }
    valueFromText: function(text, loc) {
        var n = parseFloat(text)
        if (isNaN(n)) return control.value
        return Math.round(n * control.factor)
    }

    Component.onCompleted: control.value = Math.round(control.realValue * control.factor)
    onRealValueChanged: {
        var target = Math.round(control.realValue * control.factor)
        if (control.value !== target) control.value = target
    }
    onValueModified: control.realValue = control.value / control.factor

    function resetTo(v) {
        control.realValue = v
        control.value = Math.round(v * control.factor)
    }

    // ── الخلفية ──
    background: Rectangle {
        implicitWidth: 140
        implicitHeight: 44
        radius: height / 2
        
        color: control.activeFocus 
               ? Qt.alpha(control.accent, 0.08) 
               : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
               
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus 
                      ? control.accent 
                      : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                      
        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on border.color { ColorAnimation { duration: 250 } }
        Behavior on border.width { NumberAnimation { duration: 250 } }
    }

    // ── حقل النص (تم إصلاح التوسيط هنا) ──
    contentItem: TextInput {
        id: valueInput
        text: control.textFromValue(control.value, control.locale)
        font.pixelSize: 15
        font.weight: Font.DemiBold
        font.family: "monospace"
        
        color: control.activeFocus ? control.accent : Theme.m3_onSurface
        selectionColor: Qt.alpha(control.accent, 0.3)
        selectedTextColor: Theme.m3_onSurface
        
        // ربط الحقل بالحواف مع ترك مساحة ثابتة للأزرار على الجانبين
        anchors.fill: parent
        anchors.leftMargin: 44
        anchors.rightMargin: 44
        
        // إجبار التوسيط
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        
        selectByMouse: true
        clip: true
        onEditingFinished: control.value = control.valueFromText(text, control.locale)
        
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    // زر "−" (استخدام anchors بدلاً من x لتوافق تام مع اتجاه الواجهة)
    down.indicator: Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36
        radius: 18 
        
        color: downM.pressed ? Qt.alpha(control.accent, 0.25)
               : (downM.containsMouse ? Qt.alpha(control.accent, 0.12) : "transparent")
               
        scale: downM.pressed ? 0.85 : 1.0
        
        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }

        Text {
            anchors.centerIn: parent
            text: "−"
            font.pixelSize: 20
            font.weight: Font.Medium
            color: !control.decreaseEnabled ? Qt.alpha(Theme.m3_onSurface, 0.3)
                   : (downM.containsMouse || control.activeFocus ? control.accent : Theme.m3_onSurface)
            Behavior on color { ColorAnimation { duration: 200 } }
        }
        MouseArea {
            id: downM
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: control.decreaseEnabled
            onPressed: control.decrease()
            onClicked: control.valueModified()
        }
    }

    // زر "+" (استخدام anchors بدلاً من x)
    up.indicator: Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36
        radius: 18 
        
        color: upM.pressed ? Qt.alpha(control.accent, 0.25)
               : (upM.containsMouse ? Qt.alpha(control.accent, 0.12) : "transparent")
               
        scale: upM.pressed ? 0.85 : 1.0
        
        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }

        Text {
            anchors.centerIn: parent
            text: "+"
            font.pixelSize: 20
            font.weight: Font.Medium
            color: !control.increaseEnabled ? Qt.alpha(Theme.m3_onSurface, 0.3)
                   : (upM.containsMouse || control.activeFocus ? control.accent : Theme.m3_onSurface)
            Behavior on color { ColorAnimation { duration: 200 } }
        }
        MouseArea {
            id: upM
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: control.increaseEnabled
            onPressed: control.increase()
            onClicked: control.valueModified()
        }
    }
}