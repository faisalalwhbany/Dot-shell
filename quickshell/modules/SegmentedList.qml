// components/Settings/SegmentedList.qml — M3 Expressive
import QtQuick
import QtQuick.Controls
import qs.themes 1.0

ListView {
    id: listRoot

    // ── أنصاف الأقطار (حسب مواصفات M3E: السكون 4، التمرير 12، غير ذلك 16) ──
    property real itemHeight:       72
    property bool dynamicHeight:    false
    property real outerRadius:      16
    property real innerRadius:      4
    property real hoverInner:       12
    property real selectedRadius:   16
    property real pressedOuter:     16
    property real pressedInner:     16
    property bool interactive:      true
    property bool animateEntrance:  true

    // ── ألوان البطاقات ──
    property color itemColor:        Theme.m3_surfaceContainerHigh
    property color itemHoverColor:   Theme.m3_surfaceContainerHighest
    property color itemBorderColor:  Qt.alpha(Theme.m3_outlineVariant, 0.28)
    property color selectedColor:    Theme.m3_primaryContainer
    property color selectedBorder:   Qt.alpha(Theme.m3_primary, 0.45)

    // ── محتوى الصف المخصص ──
    property Component itemContent: null

    // ── دوال اختيارية لتخصيص الحالة والمظهر ──
    property var isSelectedFn:   null
    property var customColorFn:  null
    property var customBorderFn: null

    signal itemClicked(int index, var itemData)
    signal itemPressAndHold(int index, var itemData)

    clip: true
    spacing: 2
    cacheBuffer: 250
    reuseItems: true

    ScrollBar.vertical: ScrollBar {
        policy: ScrollBar.AsNeeded
        width: 4
        contentItem: Rectangle {
            radius: 2
            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.28)
        }
    }

    add: Transition {
        enabled: listRoot.animateEntrance
        SequentialAnimation {
            PauseAnimation { duration: Math.min(index * 24, 240) }
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale";   from: 0.92; to: 1; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            }
        }
    }

    displaced: Transition {
        NumberAnimation { property: "y"; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }

    delegate: Rectangle {
        id: cardDelegate
        required property var modelData
        required property int index

        readonly property bool isFirst:   index === 0
        readonly property bool isLast:    index === listRoot.count - 1
        readonly property bool isPressed: cardMouse.pressed && listRoot.interactive
        readonly property bool isHovered: cardMouse.containsMouse && listRoot.interactive
        readonly property bool isSelected: listRoot.isSelectedFn
                                           ? Boolean(listRoot.isSelectedFn(modelData, index))
                                           : false

        // أولوية الحالات: ضغط > تحديد > تمرير > سكون
        readonly property real rIn:  isPressed  ? listRoot.pressedInner
                                   : isSelected ? listRoot.selectedRadius
                                   : isHovered  ? listRoot.hoverInner
                                   : listRoot.innerRadius
        readonly property real rOut: isPressed  ? listRoot.pressedOuter
                                   : isSelected ? listRoot.selectedRadius
                                   : listRoot.outerRadius

        width: listRoot.width
        height: (listRoot.dynamicHeight && contentLoader.item && contentLoader.item.implicitHeight > 0)
                ? contentLoader.item.implicitHeight
                : listRoot.itemHeight

        topLeftRadius:     isFirst ? rOut : rIn
        topRightRadius:    isFirst ? rOut : rIn
        bottomLeftRadius:  isLast  ? rOut : rIn
        bottomRightRadius: isLast  ? rOut : rIn

        color: {
            if (isSelected) return listRoot.selectedColor
            if (listRoot.customColorFn) {
                const c = listRoot.customColorFn(modelData, index, isHovered)
                if (c !== undefined && c !== null) return c
            }
            return isHovered ? listRoot.itemHoverColor : listRoot.itemColor
        }

        border.color: {
            if (isSelected) return listRoot.selectedBorder
            if (listRoot.customBorderFn) {
                const b = listRoot.customBorderFn(modelData, index, isHovered)
                if (b !== undefined && b !== null) return b
            }
            return listRoot.itemBorderColor
        }
        border.width: isSelected ? 1.5 : 1
        clip: true

        scale: isPressed ? 0.985 : 1.0

        // تأثيرات اللون: انتقال سريع بدون ارتداد (effects spring)
        Behavior on color        { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on height       { enabled: listRoot.dynamicHeight; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        // الحركة المكانية: نوابض سريعة مع ارتداد خفيف (spatial spring)
        Behavior on topLeftRadius     { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
        Behavior on topRightRadius    { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
        Behavior on bottomLeftRadius  { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
        Behavior on bottomRightRadius { SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.1 } }
        Behavior on scale             { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.001 } }

        Loader {
            id: contentLoader
            anchors.fill: parent
            sourceComponent: listRoot.itemContent
            onLoaded: {
                if (item.hasOwnProperty("itemData"))   item.itemData   = Qt.binding(() => cardDelegate.modelData)
                if (item.hasOwnProperty("itemIndex"))  item.itemIndex  = Qt.binding(() => cardDelegate.index)
                if (item.hasOwnProperty("isSelected")) item.isSelected = Qt.binding(() => cardDelegate.isSelected)
                if (item.hasOwnProperty("isHovered"))  item.isHovered  = Qt.binding(() => cardDelegate.isHovered)
            }
        }

        MouseArea {
            id: cardMouse
            anchors.fill: parent
            z: -1
            enabled: listRoot.interactive
            hoverEnabled: true
            cursorShape: listRoot.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: listRoot.itemClicked(cardDelegate.index, cardDelegate.modelData)
            onPressAndHold: listRoot.itemPressAndHold(cardDelegate.index, cardDelegate.modelData)
        }
    }
}