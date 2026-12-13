import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.modules.RoundedPolygon
//import "../../../../modules/RoundedPolygon/material-shapes.js" as MaterialShapes
import qs.services

// ── AnalogClock.qml ──
// يقرأ بيانات الوقت مباشرةً من ClockTime Singleton

Rectangle {
    id: root

    // زيادة نعومة الحواف لتطابق هوية Material 3 الحديثة
    radius: 32
    color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.60)
    border.width: 1
    border.color: _mouse.containsMouse
                  ? Theme.m3_primary
                  : Qt.alpha(Theme.m3_outlineVariant, 0.20)
    scale: _mouse.containsMouse ? 1.02 : 1.0

    // حركات انسيابية أكثر مرونة
    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
    Behavior on border.color { ColorAnimation { duration: 250 } }

    MouseArea { id: _mouse; anchors.fill: parent; hoverEnabled: true }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        // ── Header Row ──
        RowLayout {
            Layout.fillWidth: true

            /*ColumnLayout {
                spacing: 2
                Text {
                    text: "Clock"
                    font.pixelSize: 20
                    font.weight: Font.Bold
                    color: Theme.m3_onSurface
                }
                // إضافة عرض للتاريخ أسفل كلمة Clock
                Text {
                    text: Qt.formatDate(ClockTimeService.now, "dddd, MMM d")
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }
            }*/

            Item { Layout.fillWidth: true }

            // مؤشر نابض (Pulsing Indicator) ليعطي إحساساً بأن الساعة "حية"
            /*Item {
                width: 12; height: 12
                
                Rectangle {
                    anchors.centerIn: parent
                    width: 12; height: 12; radius: 6
                    color: Theme.m3_primary
                }
                
                Rectangle {
                    anchors.centerIn: parent
                    width: 12; height: 12; radius: 6
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.m3_primary
                    
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 2.2; duration: 1200; easing.type: Easing.OutQuad }
                    }
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        NumberAnimation { from: 0.8; to: 0.0; duration: 1200; easing.type: Easing.OutQuad }
                    }
                }
            }*/
        }

        // ── Clock Face ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ShapeCanvas {
                anchors.centerIn: parent
                implicitWidth: 175
                implicitHeight: 175
                color: Qt.alpha(Theme.m3_primaryContainer, 0.45)
                z: -1
                roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided") //MaterialShapes.getCookie9Sided()
                
                // دوران بطيء جداً للخلفية يضيف لمسة ديناميكية ساحرة
                RotationAnimation on rotation {
                    loops: Animation.Infinite
                    from: 0; to: 360; duration: 90000 
                }
            }

            Item {
                id: dialWrap
                width: 170; height: 170
                anchors.centerIn: parent

                // ── علامات الدقائق والساعات ──
                Repeater {
                    model: 60
                    delegate: Rectangle {
                        required property int index
                        readonly property bool isHour: index % 5 === 0
                        // تمييز أوضح بين الساعات والدقائق
                        width: isHour ? 4 : 2
                        height: isHour ? 14 : 6
                        radius: width / 2
                        color: isHour
                            ? Qt.alpha(Theme.m3_onSurface, 0.95)
                            : Qt.alpha(Theme.m3_onSurfaceVariant, 0.35)
                        anchors.centerIn: parent
                        antialiasing: true
                        transform: [
                            Rotation { origin.x: width / 2; origin.y: 65; angle: index * 6 },
                            Translate { y: -58 }
                        ]
                    }
                }

                // ── عقرب الساعات ──
                Item {
                    width: 1; height: 1
                    anchors.centerIn: parent
                    rotation: ClockTimeService.sweepHour * 30

                    Rectangle {
                        width: 8; height: 50; radius: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        // الذيل: العقرب يمتد قليلاً تحت نقطة المركز 
                        y: -40 
                        color: Theme.m3_onSurface
                        antialiasing: true
                    }
                }

                // ── عقرب الدقائق ──
                Item {
                    width: 1; height: 1
                    anchors.centerIn: parent
                    rotation: ClockTimeService.sweepMinute * 6

                    Rectangle {
                        width: 6; height: 70; radius: 3
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -55
                        color: Qt.alpha(Theme.m3_primary, 0.9)
                        antialiasing: true
                    }
                }

                // ── عقرب الثواني ──
                Item {
                    width: 1; height: 1
                    anchors.centerIn: parent
                    rotation: ClockTimeService.sweepSecond * 6

                    Rectangle {
                        width: 2; height: 95; radius: 1
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -64
                        color: Theme.m3_tertiary
                        antialiasing: true
                    }
                }

                // ── النقطة المركزية (مجمعة) ──
                Rectangle {
                    anchors.centerIn: parent
                    width: 18; height: 18; radius: 9
                    color: Theme.m3_surface
                    border.width: 4
                    border.color: Theme.m3_onSurface
                    
                    Rectangle {
                        anchors.centerIn: parent
                        width: 4; height: 4; radius: 2
                        color: Theme.m3_tertiary
                    }
                }
            }
        }

        // ── شريط الوقت السفلي ──
        /*Rectangle {
            Layout.fillWidth: true
            height: 56; radius: 28
            color: Theme.m3_surfaceContainer
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.15)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 16
                spacing: 12

                // تحويل مؤشر AM/PM إلى شارة (Badge) حديثة
                Rectangle {
                    width: 40; height: 40; radius: 20
                    color: Theme.m3_primaryContainer

                    Text {
                        anchors.centerIn: parent
                        text: ClockTimeService.hour24 >= 12 ? "PM" : "AM"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                Item { Layout.fillWidth: true }

                // تجميع الساعات والدقائق بشكل بارز، والثواني بشكل أصغر
                RowLayout {
                    spacing: 4
                    Text {
                        text: Qt.formatTime(ClockTimeService.now, "hh:mm")
                        font.pixelSize: 22
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                        font.letterSpacing: 1.0
                    }
                    Text {
                        text: Qt.formatTime(ClockTimeService.now, ":ss")
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: Theme.m3_primary
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 3
                    }
                }
                
                Item { Layout.fillWidth: true }
            }
        }*/
    }
}