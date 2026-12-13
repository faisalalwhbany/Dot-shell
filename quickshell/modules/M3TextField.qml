// M3TextField.qml — حقل نصي مطوّر بتصميم Material 3 Expressive
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import qs.themes 1.0
import qs.Config
import qs.modules

TextField {
    id: control

    // =========================================================================
    // 1. الخصائص المخصصة (متوافقة عكسياً + خصائص Expressive جديدة)
    // =========================================================================
    property color activeColor: Theme.m3_primary
    property color errorColor: Theme.m3_error !== undefined ? Theme.m3_error : "#ffb4ab"
    property bool isError: false
    property string errorText: ""
    property string supportingText: ""
    property string label: ""

    property bool showClearButton: false
    property bool showCharacterCount: false

    // دعم الأيقونات عبر الاسم المباشر (MaterialSymbol) أو عبر Component مخصص
    property string leadingSymbol: ""
    property string trailingSymbol: ""
    property Component leadingIcon: null
    property Component trailingIcon: null

    readonly property color effectiveColor: control.isError ? control.errorColor : control.activeColor
    readonly property bool hasLeading: control.leadingSymbol !== "" || leadingLoader.item !== null
    readonly property bool hasTrailing: control.trailingSymbol !== "" || trailingLoader.item !== null
    readonly property bool isFloated: control.activeFocus || control.text.length > 0
    readonly property bool hasFooter: (control.isError && control.errorText.length > 0)
                                      || control.supportingText.length > 0
                                      || (control.showCharacterCount && control.maximumLength > 0)

    readonly property int leadingSpace: control.hasLeading ? 44 : 16
    readonly property int trailingSpace: {
        var count = (clearBtn.visible ? 1 : 0) + (control.hasTrailing ? 1 : 0)
        if (count === 2) return 76
        if (count === 1) return 44
        return 16
    }

    // =========================================================================
    // 2. النصوص، الألوان، والهوامش التكيفية (RTL & LTR)
    // =========================================================================
    color: control.enabled
           ? (control.isError
              ? control.errorColor
              : (control.activeFocus ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.90)))
           : Qt.alpha(Theme.m3_onSurface, 0.38)
    placeholderTextColor: (control.label !== "" && !control.activeFocus)
                          ? "transparent"
                          : Qt.alpha(Theme.m3_onSurfaceVariant, 0.58)
    selectionColor: Qt.alpha(control.effectiveColor, 0.28)
    selectedTextColor: Theme.m3_onSurface

    selectByMouse: true
    font.pixelSize: 13
    font.weight: Font.Medium
    verticalAlignment: TextInput.AlignVCenter

    leftPadding:  LayoutMirroring.enabled ? control.trailingSpace : control.leadingSpace
    rightPadding: LayoutMirroring.enabled ? control.leadingSpace  : control.trailingSpace
    topPadding:    control.label !== "" ? 20 : 12
    bottomPadding: (control.label !== "" ? 8 : 12) + (control.hasFooter ? 20 : 0)

    // =========================================================================
    // 3. تتبع التحويم واللمس (Hover & Focus Handlers)
    // =========================================================================
    HoverHandler {
        id: hoverHandler
        enabled: control.enabled
        cursorShape: Qt.IBeamCursor
    }

    // =========================================================================
    // 4. الخلفية التعبيرية (Material 3 Expressive Surface & Rim)
    // =========================================================================
    background: Item {
        implicitWidth: 220
        implicitHeight: (control.label !== "" ? 54 : 46) + (control.hasFooter ? 20 : 0)

        // الحاوية الرئيسية للحقل (تتوقف فوق منطقة النص السفلي إن وُجد)
        Rectangle {
            id: fieldBox
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: control.hasFooter ? 20 : 0

            // تحوّل هندسي طفيف في الاستدارة عند التركيز (Expressive Shape Morph)
            radius: control.activeFocus ? 18 : 15

            color: {
                if (!control.enabled) return Qt.alpha(Theme.m3_surfaceContainerHigh, 0.35)
                if (control.isError) return Qt.alpha(control.errorColor, 0.10)
                if (control.activeFocus) return Theme.m3_surfaceContainerHighest
                return Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
            }

            border.width: (control.activeFocus || control.isError) ? 1.8 : 1
            border.color: {
                if (!control.enabled) return Qt.alpha(Theme.m3_outlineVariant, 0.22)
                if (control.isError) return control.errorColor
                if (control.activeFocus) return control.effectiveColor
                if (hoverHandler.hovered) return Qt.alpha(Theme.m3_outline, 0.65)
                return Qt.alpha(Theme.m3_outlineVariant, 0.42)
            }

            Behavior on radius       { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
            Behavior on color        { ColorAnimation  { duration: Appearance.fast } }
            Behavior on border.color { ColorAnimation  { duration: Appearance.fast } }
            Behavior on border.width { NumberAnimation { duration: 160 } }

            // طبقة حالة التحويم (State Layer)
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Theme.m3_onSurface
                opacity: (hoverHandler.hovered && !control.activeFocus && control.enabled) ? 0.05 : 0
                Behavior on opacity { NumberAnimation { duration: Appearance.fast } }
            }

            // لمعة زجاجية داخلية رفيعة (Glass Rim Highlight)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, parent.radius - 1)
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, control.activeFocus ? 0.08 : 0.04)
                border.width: 1
            }

            // مؤشر تركيز سفلي ناعم داخل الحقل
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: 2
                height: 2.5
                radius: 1.25
                color: control.effectiveColor
                width: control.activeFocus && control.enabled ? Math.max(0, parent.width - 36) : 0
                opacity: control.activeFocus && control.enabled ? 0.85 : 0

                Behavior on width {
                    SpringAnimation { spring: 4.5; damping: 0.60; mass: 0.35 }
                }
                Behavior on opacity { NumberAnimation { duration: Appearance.fast } }
            }
        }
    }

    // =========================================================================
    // 5. التسمية العائمة (Floating Label)
    // =========================================================================
    Text {
        id: floatingLabel
        visible: control.label !== ""
        text: control.label
        font.pixelSize: control.isFloated ? 10 : 13
        font.weight: control.isFloated ? Font.Black : Font.Medium
        color: {
            if (!control.enabled) return Qt.alpha(Theme.m3_onSurface, 0.38)
            if (control.isError) return control.errorColor
            if (control.activeFocus) return control.effectiveColor
            return Theme.m3_onSurfaceVariant
        }

        x: LayoutMirroring.enabled
           ? (control.width - control.leadingSpace - width)
           : control.leadingSpace
        y: control.isFloated
           ? 6
           : (((control.height - (control.hasFooter ? 20 : 0)) - height) / 2)

        Behavior on y              { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on font.pixelSize { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on color          { ColorAnimation  { duration: Appearance.fast } }
        z: 2
    }

    // =========================================================================
    // 6. أيقونة البداية (Leading Icon)
    // =========================================================================
    Item {
        visible: control.hasLeading
        width: 24
        height: 24
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: control.hasFooter ? -10 : 0
        z: 2

        MaterialSymbol {
            visible: control.leadingSymbol !== ""
            anchors.centerIn: parent
            icon: control.leadingSymbol
            size: 19
            filled: control.activeFocus
            color: {
                if (!control.enabled) return Qt.alpha(Theme.m3_onSurface, 0.38)
                if (control.isError) return control.errorColor
                if (control.activeFocus) return control.effectiveColor
                return Theme.m3_onSurfaceVariant
            }
            Behavior on color { ColorAnimation { duration: Appearance.fast } }
        }

        Loader {
            id: leadingLoader
            anchors.centerIn: parent
            sourceComponent: control.leadingIcon
        }
    }

    // =========================================================================
    // 7. أزرار وأيقونات النهاية (Clear Button & Trailing Icon)
    // =========================================================================
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: control.hasFooter ? -10 : 0
        spacing: 4
        z: 2

        // زر المسح السريع (Expressive Clear Button)
        Rectangle {
            id: clearBtn
            width: 28
            height: 28
            radius: clearMouse.pressed ? 9 : 14
            visible: control.showClearButton && control.text.length > 0 && control.enabled
            color: clearMouse.pressed
                   ? Qt.alpha(control.effectiveColor, 0.24)
                   : (clearMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.10) : "transparent")
            scale: clearMouse.pressed ? 0.90 : 1.0

            Behavior on color  { ColorAnimation  { duration: Appearance.fast } }
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

            MaterialSymbol {
                anchors.centerIn: parent
                icon: "close"
                size: 16
                iconWeight: 600
                color: clearMouse.containsMouse ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    control.clear()
                    control.forceActiveFocus()
                }
            }
        }

        // أيقونة النهاية (Symbol أو Component)
        Item {
            visible: control.hasTrailing
            width: 24
            height: 24
            anchors.verticalCenter: parent.verticalCenter

            MaterialSymbol {
                visible: control.trailingSymbol !== ""
                anchors.centerIn: parent
                icon: control.trailingSymbol
                size: 19
                color: control.isError ? control.errorColor : Theme.m3_onSurfaceVariant
            }

            Loader {
                id: trailingLoader
                anchors.centerIn: parent
                sourceComponent: control.trailingIcon
            }
        }
    }

    // =========================================================================
    // 8. الشريط السفلي: رسالة الخطأ / النص المساعد / عداد الأحرف
    // =========================================================================
    RowLayout {
        visible: control.hasFooter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.bottomMargin: 2
        spacing: 8
        z: 2

        MaterialSymbol {
            visible: control.isError && control.errorText.length > 0
            icon: "error"
            size: 13
            filled: true
            color: control.errorColor
        }

        Text {
            Layout.fillWidth: true
            text: (control.isError && control.errorText.length > 0)
                  ? control.errorText
                  : control.supportingText
            font.pixelSize: 10
            font.weight: control.isError ? Font.Bold : Font.Medium
            color: control.isError ? control.errorColor : Theme.m3_onSurfaceVariant
            elide: Text.ElideRight
        }

        Text {
            visible: control.showCharacterCount && control.maximumLength > 0
            text: control.text.length + " / " + control.maximumLength
            font.pixelSize: 10
            font.family: "monospace"
            font.weight: Font.Bold
            color: control.isError ? control.errorColor : Theme.m3_onSurfaceVariant
        }
    }

    // =========================================================================
    // 9. اختصار لوحة المفاتيح (Escape لمسح النص)
    // =========================================================================
    Keys.onEscapePressed: {
        if (control.showClearButton && control.text.length > 0) {
            control.clear()
            event.accepted = true
        }
    }
}