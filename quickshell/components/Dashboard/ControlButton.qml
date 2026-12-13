import QtQuick

Rectangle {
    id: root
    property string icon: ""
    property int size: 45
    property color iconColor: "white"
    property color bgColor: Qt.rgba(255, 255, 255, 0.07)
    signal clicked

    width: size
    height: size
    radius: size / 2
    color: bgColor

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.pixelSize: root.size * 0.5 // حجم الأيقونة يتناسب مع حجم الزر
        color: root.iconColor
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        
        // تأثير بسيط عند الضغط
        onPressed: root.opacity = 0.7
        onReleased: root.opacity = 1.0
    }
}