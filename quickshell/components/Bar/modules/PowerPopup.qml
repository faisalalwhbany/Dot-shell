// PowerPopup.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

BasePopup {
    id: pop

    property var batteryRef

    // زيادة العرض ليتناسب مع النصوص وحواف M3 المريحة
    popupWidth:  280
    popupHeight: mainCol.implicitHeight + 32
    bgColor:     Theme.m3_surfaceContainerHigh

    // ===== دوال مساعدة =====
    function cardBgColor() {
        if (!batteryRef)               return Theme.m3_secondaryContainer
        if (batteryRef.isFullyCharged) return Theme.m3_tertiaryContainer
        if (batteryRef.isCharging)     return Theme.m3_tertiaryContainer
        if (batteryRef.isCritical)     return Theme.m3_errorContainer
        if (batteryRef.isLow)          return Qt.darker(Theme.m3_errorContainer, 0.85)
        return Theme.m3_secondaryContainer
    }

    function cardFgColor() {
        if (!batteryRef)                                        return Theme.m3_onSecondaryContainer
        if (batteryRef.isFullyCharged || batteryRef.isCharging) return Theme.m3_onTertiaryContainer
        if (batteryRef.isCritical || batteryRef.isLow)          return Theme.m3_onErrorContainer
        return Theme.m3_onSecondaryContainer
    }

    function mapBatteryIcon(name) {
        if (!name) return "󰂑"
        if (name.includes("full-charged"))     return "󰂄"
        if (name.includes("full-charging"))    return "󰂅"
        if (name.includes("good-charging"))    return "󰂊"
        if (name.includes("low-charging"))     return "󰂆"
        if (name.includes("caution-charging")) return "󰢜"
        if (name.includes("full"))             return "󰁹"
        if (name.includes("good"))             return "󰁿"
        if (name.includes("low"))              return "󰁻"
        if (name.includes("caution"))          return "󰁺"
        if (name.includes("empty"))            return "󰂃"
        return "󰂑"
    }

    function statusLabel() {
        if (!batteryRef)               return ""
        if (batteryRef.isFullyCharged) return "󰄬  " + qsTr("مشحونة بالكامل")
        if (batteryRef.isCharging)     return "󱐋  " + batteryRef.timeRemainingText
        if (batteryRef.isCritical)     return "  "  + qsTr("مستوى حرج!")
        if (batteryRef.isLow)          return "  "  + batteryRef.timeRemainingText
        return "󰁹  " + batteryRef.timeRemainingText
    }

    // ===== المحتوى =====
    ColumnLayout {
        id: mainCol
        anchors.left:    parent.left
        anchors.right:   parent.right
        anchors.top:     parent.top
        anchors.margins: 16 // مساحة تنفس أفضل
        spacing: 16

        // ==================== بطاقة البطارية المدمجة ====================
        Rectangle {
            Layout.fillWidth: true
            height: 105; radius: 24
            color: pop.cardBgColor()
            Behavior on color { ColorAnimation { duration: 350; easing.type: Easing.OutCubic } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // الجزء العلوي (الأيقونة والنصوص)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Text {
                        id: batteryIconText
                        text:              pop.mapBatteryIcon(batteryRef ? batteryRef.batteryIcon : "")
                        font.pixelSize:    42 // تكبير الأيقونة لتبدو كعنصر واجهة رئيسي (Widget)
                        color:             pop.cardFgColor()
                        verticalAlignment: Text.AlignVCenter

                        SequentialAnimation on scale {
                            running: batteryRef ? batteryRef.isCharging : false
                            loops:   Animation.Infinite
                            NumberAnimation { to: 1.1; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                        }

                        SequentialAnimation on opacity {
                            running: batteryRef ? (batteryRef.isCritical && !batteryRef.isCharging) : false
                            loops:   Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 600; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                            onStopped: batteryIconText.opacity = 1.0
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text:           batteryRef ? batteryRef.percentage + "%" : "—"
                            font.pixelSize: 32
                            font.weight:    Font.Black // خط أعرض ليعطي طابع M3
                            color:          pop.cardFgColor()
                            lineHeight:     1.0

                            Behavior on text {
                                SequentialAnimation {
                                    NumberAnimation { target: parent; property: "opacity"; to: 0.4; duration: 100 }
                                    NumberAnimation { target: parent; property: "opacity"; to: 1.0; duration: 180 }
                                }
                            }
                        }

                        Text {
                            text:           pop.statusLabel()
                            font.pixelSize: 12
                            font.weight:    Font.Medium
                            color:          Qt.alpha(pop.cardFgColor(), 0.8)
                        }
                    }
                }

                // الجزء السفلي (شريط التقدم المدمج)
                Item {
                    Layout.fillWidth: true
                    height: 6

                    Rectangle {
                        anchors.fill: parent
                        radius: 3
                        color:  Qt.alpha(Theme.m3_onSurface, 0.15)
                    }

                    Rectangle {
                        width:  parent.width * (batteryRef ? batteryRef.percentage / 100 : 0)
                        height: parent.height
                        radius: 3
                        color:  pop.cardFgColor() // استخدام نفس لون النص ليعطي تناسقاً عالياً داخل البطاقة
                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation  { duration: 350 } }
                    }
                }
            }
        }

        // ==================== فاصل عنوان الأوضاع ====================
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_onSurface, 0.08) }

            Text {
                text:               qsTr("وضع الطاقة")
                font.pixelSize:     11
                font.weight:        Font.DemiBold
                color:              Qt.alpha(Theme.m3_onSurface, 0.5)
                font.letterSpacing: 0.5
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_onSurface, 0.08) }
        }

        // ==================== أوضاع الطاقة ====================
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6 // تباعد مريح بين الأزرار

            Repeater {
                model: [
                    { id: "performance", label: qsTr("أداء عالٍ"),    sub: qsTr("أقصى أداء ممكن"),               icon: "󰓅", accent: "#ff6b6b"       },
                    { id: "balanced",    label: qsTr("متوازن"),        sub: qsTr("توازن الأداء والكفاءة"),        icon: "󰗑", accent: Theme.m3_primary },
                    { id: "power-saver", label: qsTr("توفير الطاقة"), sub: qsTr("أطول عمر ممكن للبطارية"),       icon: "󰌪", accent: "#69db7c"        }
                ]

                delegate: Rectangle {
                    id: profileItem
                    Layout.fillWidth: true
                    height: 60; radius: 20 // ارتفاع أكبر وانحناء كبسولي

                    readonly property bool active: batteryRef ? batteryRef.currentProfile === modelData.id : false

                    // ألوان متفاعلة بنعومة
                    color: active
                           ? Qt.alpha(modelData.accent, 0.15)
                           : (itemHover.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.05) : "transparent")
                    
                    border.color: active
                                  ? Qt.alpha(modelData.accent, 0.4)
                                  : (itemHover.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent")
                    border.width: 1

                    Behavior on color        { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 250 } }

                    // ارتداد عند الضغط
                    scale: itemHover.pressed ? 0.96 : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                    }

                    RowLayout {
                        anchors.fill:        parent
                        anchors.leftMargin:  14
                        anchors.rightMargin: 16
                        spacing: 14

                        // أيقونة بخلفية دائرية
                        Rectangle {
                            width: 38; height: 38; radius: 19
                            color: active
                                   ? Qt.alpha(modelData.accent, 0.25)
                                   : Qt.alpha(Theme.m3_onSurface, 0.06)
                            Behavior on color { ColorAnimation { duration: 250 } }

                            Text {
                                anchors.centerIn: parent
                                text:           modelData.icon
                                font.pixelSize: 18
                                color:  active ? modelData.accent : Qt.alpha(Theme.m3_onSurface, 0.6)
                                scale:  active ? 1.15 : 1.0
                                Behavior on color { ColorAnimation { duration: 250 } }
                                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                            }
                        }

                        // نصوص الوضع
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text:           modelData.label
                                font.pixelSize: 14
                                font.weight:    active ? Font.Bold : Font.Medium
                                color:          active ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.8)
                            }
                            Text {
                                text:           modelData.sub
                                font.pixelSize: 11
                                color:          Qt.alpha(Theme.m3_onSurface, active ? 0.65 : 0.45)
                            }
                        }

                        // علامة الصح الديناميكية
                        Text {
                            text:           "󰄬"
                            font.pixelSize: 18
                            color:          modelData.accent
                            opacity: active ? 1.0 : 0.0
                            scale:   active ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            Behavior on scale   { NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
                        }
                    }

                    MouseArea {
                        id:           itemHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked: {
                            if (batteryRef && !profileItem.active)
                                batteryRef.setProfile(modelData.id)
                            pop.isOpen = false
                        }
                    }
                }
            }
        }
    }
}