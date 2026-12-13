// OptionsOption.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Rectangle {
    id: root
    property string title: ""
    property string icon: ""
    property var options: []
    property var values: []
    property string current: ""
    signal picked(string value)

    Layout.fillWidth: true
    height: 68
    radius: 16
    color: "transparent"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 16

        // ==========================================
        // ===== أيقونة المكون =====
        // ==========================================
        Rectangle {
            width: 38
            height: 38
            radius: 14
            color: Qt.alpha(Theme.m3_primaryContainer, 0.5)
            visible: root.icon !== ""

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.pixelSize: 18
                color: Theme.m3_primary
            }
        }

        // ==========================================
        // ===== عنوان المكون =====
        // ==========================================
        Text {
            text: root.title
            font.pixelSize: 14
            font.weight: Font.DemiBold
            color: Theme.m3_onSurface
            Layout.fillWidth: true
        }

        // ==========================================
        // ===== مجموعة الأزرار المتصلة =====
        // ==========================================
        Row {
            Layout.alignment: Qt.AlignVCenter
            height: 40
            spacing: 2 // الفاصل الرفيع بين الأزرار كما في الصورة

            Repeater {
                model: root.options
                
                delegate: Rectangle {
                    id: segBtn
                    readonly property bool isSelected: root.current === root.values[index]
                    readonly property bool isFirst: index === 0
                    readonly property bool isLast: index === root.options.length - 1

                    height: parent.height
                    width: contentRow.implicitWidth + 32 // مساحة داخلية (Padding)
                    
                    // رفع العنصر المحدد للأعلى ليكون بارزاً وفوق الفواصل
                    z: isSelected ? 10 : 1

                    // الألوان المطابقة للصورة
                    color: isSelected 
                        ? Theme.m3_primary 
                        : (btnMouse.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.8) : Theme.m3_secondaryContainer)

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }
                    

                    // ✅ السر هنا: العنصر المحدد يأخذ زوايا دائرية من كل الجهات
                    // والعناصر غير المحددة تأخذ زوايا دائرية فقط من الأطراف الخارجية
                    topLeftRadius:     isSelected || isFirst ? height / 2 : 6
                    bottomLeftRadius:  isSelected || isFirst ? height / 2 : 6
                    topRightRadius:    isSelected || isLast  ? height / 2 : 6
                    bottomRightRadius: isSelected || isLast  ? height / 2 : 6
                    

                    // أنيميشن ناعم لتغير الزوايا عند الانتقال من وإلى التحديد
                    Behavior on topLeftRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on bottomLeftRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on topRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                    Row {
                        id: contentRow
                        anchors.centerIn: parent
                        spacing: 0

                        // علامة الصح (تنزلق وتدفع النص عند التحديد)
                        Item {
                            width: segBtn.isSelected ? checkIcon.implicitWidth + 8 : 0
                            height: checkIcon.implicitHeight
                            clip: true
                            anchors.verticalCenter: parent.verticalCenter
                            
                            Behavior on width {
                                NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                            }
                            
                            Text {
                                id: checkIcon
                                text: "󰄬" 
                                font.pixelSize: 14
                                font.weight: Font.Black
                                color: Theme.m3_onPrimary
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // نص الخيار
                        Text {
                            text: modelData
                            font.pixelSize: 13
                            font.weight: segBtn.isSelected ? Font.Bold : Font.Medium
                            color: segBtn.isSelected ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                            anchors.verticalCenter: parent.verticalCenter
                            
                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }
                        }
                    }

                    MouseArea {
                        id: btnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked(root.values[index])
                    }
                }
            }
        }
    }
}