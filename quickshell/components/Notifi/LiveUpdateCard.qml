// LiveUpdateCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

Item {
    id: root
    property string title: ""
    property string body: ""
    property int    progress: -1
    property url    iconSource
    property var    actions: []
    signal actionTriggered(string identifier)
    signal dismissed()

    property bool dismissing: false

    readonly property bool isHovered: hoverHandler.hovered
    readonly property bool isActiveProgress: progress >= 0 && progress < 100

    implicitHeight: cardBody.implicitHeight
    height: implicitHeight

    function triggerSwipeDismiss(dir) {
        if (dismissing) return
        dismissing = true
        liveDismissAnim.to = (dir >= 0 ? 1 : -1) * (width * 1.08)
        liveDismissAnim.start()
    }

    NumberAnimation {
        id: liveDismissAnim
        target: cardBody
        property: "x"
        duration: 190
        easing.type: Easing.OutCubic
        onFinished: root.dismissed()
    }

    // ─── خلفية السحب للحذف ثابتة خلف البطاقة (z: 0) ───
    Item {
        id: liveSwipeBg
        z: 0
        visible: Math.abs(cardBody.x) > 2
        x: 0
        y: 0
        width: parent.width
        height: cardBody.height

        readonly property real gap: Math.abs(cardBody.x)
        readonly property real progress: Math.min(1.0, gap / (width * 0.33))
        readonly property bool armed: progress >= 1.0
        readonly property bool swipingRight: cardBody.x > 0

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: liveSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
            width: Math.min(parent.width, Math.max(0, liveSwipeBg.gap - 6))
            height: parent.height
            radius: Math.min(cardBody.radius, width / 2)
            color: liveSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
            clip: true

            Behavior on color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors.centerIn: parent
                layoutDirection: liveSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                spacing: 6
                visible: parent.width > 34
                opacity: Math.min(1.0, (parent.width - 34) / 26)

                MaterialSymbol {
                    icon: liveSwipeBg.armed ? "delete_forever" : "delete_sweep"
                    size: liveSwipeBg.armed ? 24 : 20
                    filled: liveSwipeBg.armed
                    color: liveSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                    scale: liveSwipeBg.armed ? 1.18 : (0.75 + 0.25 * liveSwipeBg.progress)
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                }

                Text {
                    visible: liveSwipeBg.armed && parent.parent.width > 110
                    text: qsTr("إنهاء")
                    font.pixelSize: 12
                    font.weight: Font.ExtraBold
                    color: Theme.m3_onError
                }
            }
        }
    }

    // ─── جسم بطاقة النشاط المباشر (معتم z: 1 فوق خلفية السحب) ───
    Rectangle {
        id: cardBody
        z: 1
        width: parent.width
        radius: liveSwipe.active ? 20 : (root.isHovered ? 22 : 28)
        color: Theme.m3_primaryContainer
        opacity: 1.0
        border.width: 1.2
        border.color: Qt.alpha(Theme.m3_primary, root.isHovered || liveSwipe.active ? 0.42 : 0.2)
        implicitHeight: col.implicitHeight + 28
        height: implicitHeight
        clip: true

        Behavior on implicitHeight { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
        Behavior on radius         { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
        Behavior on border.color   { ColorAnimation  { duration: 180 } }
        Behavior on x              { enabled: !liveSwipe.active && !root.dismissing; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

        HoverHandler { id: hoverHandler }

        DragHandler {
            id: liveSwipe
            target: cardBody
            xAxis.enabled: true
            yAxis.enabled: false
            enabled: !root.dismissing
            onActiveChanged: {
                if (!active) {
                    if (Math.abs(cardBody.x) > cardBody.width * 0.33)
                        root.triggerSwipeDismiss(cardBody.x)
                    else
                        cardBody.x = 0
                }
            }
        }

        ColumnLayout {
            id: col
            anchors {
                left: parent.left; right: parent.right; top: parent.top
                leftMargin: 16; rightMargin: 16; topMargin: 14
            }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Qt.RightToLeft
                spacing: 12

                // حاوية الأيقونة التعبيرية مع تحول الحواف ونبض النشاط
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: root.isHovered || liveSwipe.active ? 12 : 16
                    color: Theme.m3_primary
                    Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

                    SequentialAnimation on scale {
                        running: root.isActiveProgress
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.06; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0;  duration: 900; easing.type: Easing.InOutSine }
                    }

                    Image {
                        anchors.fill: parent
                        anchors.margins: 9
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        source: root.iconSource
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        layoutDirection: Qt.RightToLeft
                        spacing: 6

                        // نقطة مؤشر حي نابضة
                        Item {
                            visible: root.isActiveProgress
                            Layout.preferredWidth: 10
                            Layout.preferredHeight: 10

                            Rectangle {
                                anchors.centerIn: parent
                                width: 10; height: 10; radius: 5
                                color: Qt.alpha(Theme.m3_primary, 0.3)
                                SequentialAnimation on scale {
                                    running: root.isActiveProgress
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.7; to: 1.5; duration: 1000; easing.type: Easing.OutQuad }
                                    NumberAnimation { from: 1.5; to: 0.7; duration: 1000; easing.type: Easing.InQuad }
                                }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 6; height: 6; radius: 3
                                color: Theme.m3_primary
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.title
                            font.pixelSize: 15
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onPrimaryContainer
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideLeft
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.body
                        font.pixelSize: 12
                        maximumLineCount: 1
                        color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.82)
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideLeft
                    }
                }

                // شارة النسبة المئوية بتصميم Pill بارز
                Rectangle {
                    visible: root.progress >= 0
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: pctTxt.implicitWidth + 20
                    radius: 14
                    color: Theme.m3_primary
                    Text {
                        id: pctTxt
                        anchors.centerIn: parent
                        text: root.progress + "%"
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                        color: Theme.m3_onPrimary
                    }
                }

                // ★ M3Button — ألوان مكيّفة لخلفية primaryContainer
                M3Button {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    variant: "subtleDanger"
                    restBgOverride: Qt.alpha(Theme.m3_onPrimaryContainer, 0.12)
                    restFgOverride: Theme.m3_onPrimaryContainer
                    icon: "close"
                    iconSize: 16
                    tooltip: qsTr("إغلاق")
                    tooltipBelow: true
                    onClicked: root.triggerSwipeDismiss(-1)
                }
            }

            WavyProgress {
                Layout.fillWidth: true
                Layout.preferredHeight: 14
                visible: root.progress >= 0
                value: Math.max(0, root.progress) / 100
                amplitude: root.isActiveProgress ? 2.5 : 0
                strokeWidth: 4
                activeColor: Theme.m3_primary
                trackColor: Qt.alpha(Theme.m3_onPrimaryContainer, 0.18)
            }

            Flow {
                Layout.fillWidth: true
                visible: root.actions.length > 0
                layoutDirection: Qt.RightToLeft
                spacing: 8
                Repeater {
                    model: root.actions
                    // ★ M3Button بدل ActionChip (نفس الألوان: primary / onPrimary)
                    delegate: M3Button {
                        required property var modelData
                        height: 32
                        variant: "filled"
                        label: modelData.text
                        onClicked: root.actionTriggered(modelData.identifier)
                    }
                }
            }
        }
    }
}