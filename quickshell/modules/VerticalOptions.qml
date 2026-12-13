// VerticalOptions.qml
// مكوّن خيارات عمودي/أفقي قابل لإعادة الاستخدام.
// يدعم current و values بأنواع string / int / real / bool
// ويدعم أيقونة اختيارية لكل خيار عبر icons.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.modules

Rectangle {
    id: root

    property string title: ""
    property string icon: ""
    property var options: []
    property var values: []
    // أيقونات اختيارية بنفس ترتيب options، مثال: ["apps", "keep"]
    property var icons: []
    property real iconSize: 16
    property var badges: []   // أرقام بنفس ترتيب options

    property var current: ""
    property real pillHeight: 40

    property color pillColor: Theme.m3_secondaryContainer
    property color pillHoverColor: Qt.alpha(Theme.m3_secondaryContainer, 0.8)
    property color selectedColor: Theme.m3_primary
    property color textColor: Theme.m3_onSecondaryContainer
    property color selectedTextColor: Theme.m3_onPrimary
    property color checkColor: Theme.m3_onPrimary
    property color iconBgColor: Qt.alpha(Theme.m3_primaryContainer, 0.5)
    property color iconColor: Theme.m3_primary
    property color titleColor: Theme.m3_onSurface
    property color scrollBarColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.4)
    property color scrollTrackColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.08)

    property var colors: []
    property bool showCheck: true

    signal picked(var value)

    readonly property bool hasHeader: title !== "" || icon !== ""
    readonly property bool hasCustomColors: colors.length > 0

    Layout.fillWidth: true
    implicitWidth: Math.max(btnRow.implicitWidth + 32, 60)
    height: hasHeader ? (pillHeight + 76) : (pillHeight + 22)
    radius: 16
    color: "transparent"

    // مقارنة متسامحة وآمنة بين الأنواع
    function valuesEqual(a, b) {
        if (a === b)
            return true

        if (a === undefined || a === null || b === undefined || b === null)
            return false

        var aText = String(a).trim()
        var bText = String(b).trim()

        if (aText === bText)
            return true

        var boolWords = ["true", "false"]
        var aLower = aText.toLowerCase()
        var bLower = bText.toLowerCase()
        if (boolWords.indexOf(aLower) !== -1 || boolWords.indexOf(bLower) !== -1) {
            var aBool = aLower === "true" || aText === "1"
            var bBool = bLower === "true" || bText === "1"
            return aBool === bBool
        }

        var aNumber = Number(a)
        var bNumber = Number(b)
        if (!isNaN(aNumber) && !isNaN(bNumber))
            return aNumber === bNumber

        return false
    }

    function colorFor(idx) {
        return (colors.length > idx && colors[idx]) ? colors[idx] : selectedColor
    }

    Behavior on height {
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 4
        anchors.bottomMargin: 4
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            visible: root.hasHeader
            Layout.preferredHeight: visible ? implicitHeight : 0

            Rectangle {
                width: 38
                height: 38
                radius: 14
                color: root.iconBgColor
                visible: root.icon !== ""

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    font.pixelSize: 18
                    color: root.iconColor
                }
            }

            Text {
                text: root.title
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: root.titleColor
                Layout.fillWidth: true
            }
        }

        Flickable {
            id: scrollArea
            Layout.fillWidth: true
            height: root.pillHeight + 20
            contentWidth: btnRow.implicitWidth
            contentHeight: height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.HorizontalFlick
            interactive: contentWidth > width

            // ── شريط التمرير الأفقي (مرفق — يربط size/position تلقائياً) ──
            ScrollBar.horizontal: ScrollBar {
                id: hBar
                policy: scrollArea.interactive ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                visible: scrollArea.interactive
                height: 6
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                anchors.left: parent.left
                anchors.right: parent.right

                background: Rectangle {
                    radius: 2
                    color: root.scrollTrackColor
                }

                contentItem: Rectangle {
                    implicitHeight: 4
                    radius: 2
                    color: root.scrollBarColor
                }
            }

            Row {
                id: btnRow
                height: root.pillHeight
                anchors.top: parent.top
                anchors.topMargin: 2
                spacing: 2

                Repeater {
                    model: root.options

                    delegate: Rectangle {
                        id: segBtn
                        readonly property bool isSelected: root.valuesEqual(root.current, root.values[index])
                        readonly property bool isFirst: index === 0
                        readonly property bool isLast: index === root.options.length - 1

                        readonly property string optIcon: (root.icons.length > index && root.icons[index]) ? root.icons[index] : ""
                        readonly property bool hasIcon: optIcon !== ""
                        readonly property int badge: (root.badges.length > index && root.badges[index]) ? root.badges[index] : 0
                        // علامة الصح فقط للخيارات التي بلا أيقونة
                        readonly property bool showCheckNow: isSelected && root.showCheck && !hasIcon

                        height: parent.height
                        width: contentRow.implicitWidth + 32
                        z: isSelected ? 10 : 1

                        color: isSelected
                            ? (root.hasCustomColors ? Qt.alpha(root.colorFor(index), 0.18) : root.selectedColor)
                            : (btnMouse.containsMouse ? root.pillHoverColor : root.pillColor)

                        Behavior on color { ColorAnimation { duration: 150 } }

                        topLeftRadius: isSelected || isFirst ? height / 2 : 4
                        bottomLeftRadius: isSelected || isFirst ? height / 2 : 4
                        topRightRadius: isSelected || isLast ? height / 2 : 4
                        bottomRightRadius: isSelected || isLast ? height / 2 : 4

                        Behavior on topLeftRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on bottomLeftRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on topRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        Row {
                            id: contentRow
                            anchors.centerIn: parent
                            spacing: 0

                            Item {
                                width: segBtn.hasIcon ? root.iconSize + 6 : 0
                                height: root.iconSize
                                anchors.verticalCenter: parent.verticalCenter
                                visible: segBtn.hasIcon

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: segBtn.optIcon
                                    size: root.iconSize
                                    filled: segBtn.isSelected
                                    color: segBtn.isSelected
                                        ? (root.hasCustomColors ? root.colorFor(index) : root.selectedTextColor)
                                        : root.textColor
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }
                            }

                            Item {
                                width: segBtn.showCheckNow ? checkIcon.implicitWidth + 8 : 0
                                height: checkIcon.implicitHeight
                                clip: true
                                anchors.verticalCenter: parent.verticalCenter

                                Behavior on width {
                                    NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.amplitude: 0.4 }
                                }

                                Text {
                                    id: checkIcon
                                    text: "󰄬"
                                    font.pixelSize: 14
                                    font.weight: Font.Black
                                    color: root.hasCustomColors ? root.colorFor(index) : root.checkColor
                                    anchors.verticalCenter: parent.verticalCenter
                                    opacity: segBtn.showCheckNow ? 1 : 0
                                    scale: segBtn.showCheckNow ? 1 : 0.75
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.amplitude: 0.55 } }
                                }
                            }

                            Text {
                                text: modelData
                                font.pixelSize: 13
                                font.weight: segBtn.isSelected ? Font.Bold : Font.Medium
                                color: segBtn.isSelected
                                    ? (root.hasCustomColors ? root.colorFor(index) : root.selectedTextColor)
                                    : root.textColor
                                anchors.verticalCenter: parent.verticalCenter

                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            Item {
                                width: segBtn.badge > 0 ? badgeRect.width + 6 : 0
                                height: 16
                                anchors.verticalCenter: parent.verticalCenter
                                visible: segBtn.badge > 0
                                Rectangle {
                                    id: badgeRect
                                    x: 6
                                    width: Math.max(16, badgeTxt.implicitWidth + 8)
                                    height: 16; radius: 8
                                    color: segBtn.isSelected ? Qt.alpha(root.selectedTextColor, 0.22) : Qt.alpha(root.selectedColor, 0.15)
                                    Text {
                                        id: badgeTxt
                                        anchors.centerIn: parent
                                        text: segBtn.badge
                                        font.pixelSize: 9; font.weight: Font.Bold
                                        color: segBtn.isSelected ? root.selectedTextColor : root.selectedColor
                                    }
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
}