// AppFolderIconVisual.qml

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.themes
import qs.modules
import qs.modules.RoundedPolygon
import qs.components.desktop.components

Item {
    id: root

    required property bool isFolder
    required property string shapeKey
    required property string colorMode
    required property color resolvedColor
    required property color resolvedColor2
    required property real folderOpacity
    required property bool glowEnabled
    required property bool isDropTarget
    required property var apps // [{ iconName, ... }] — أول 4 عناصر فقط تُعرض

    visible: isFolder

    // ── قناع الشكل الأساسي المشترك (خفي — يُستخدم فقط كمصدر قناع للخلفية) ──
    ShapeCanvas {
        id: shapeMask
        anchors.fill: parent
        visible: false
        color: "white"
        roundedPolygon: IconShapeRegistry.getPolygon(root.shapeKey)
    }

    // ── توهّج دائم اختياري حول المجلد (يتبع شكل المجلد الفعلي) ──
    Item {
        visible: root.glowEnabled
        anchors.fill: parent
        anchors.margins: -5
        z: -1

        ShapeCanvas {
            id: glowMask
            anchors.fill: parent
            visible: false
            color: "white"
            roundedPolygon: IconShapeRegistry.getPolygon(root.shapeKey)
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            color: "transparent"
            border.width: 3
            border.color: Qt.alpha(root.resolvedColor, 0.5)
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: glowMask
                maskThresholdMin: 0.35
                maskSpreadAtMin: 0.12
            }
        }

        SequentialAnimation on opacity {
            running: true
            loops: Animation.Infinite
            NumberAnimation { to: 0.5; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
        }
    }

    // ── حاوية الشكل الكاملة (الخلفية + الأيقونات) ──
    // تم دمج حاوية الأيقونات (previewWrap) داخل هذه الحاوية ليتم تطبيق قناع الشكل (Mask) عليها
    // حتى لا تظهر الأيقونات خارج حدود المجلد وتتكرر في الشاشة.
    Item {
        id: shapeBgContainer
        anchors.fill: parent

        readonly property real _scaleValue: root.isDropTarget ? bgFill.scale : 1.0

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shapeMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.05
        }

        Rectangle {
            id: bgFill
            anchors.fill: parent
            gradient: root.colorMode === "gradient" ? bgGradient : null
            color: root.colorMode === "gradient" ? "transparent"
                : Qt.alpha(root.isDropTarget ? Qt.lighter(root.resolvedColor, 1.25) : root.resolvedColor, root.folderOpacity)
            border.width: root.isDropTarget ? 2 : 0
            border.color: Theme.m3_primary
            Behavior on color { ColorAnimation { duration: 140 } }

            Gradient {
                id: bgGradient
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(root.resolvedColor, root.folderOpacity) }
                GradientStop { position: 1.0; color: Qt.alpha(root.resolvedColor2, root.folderOpacity) }
            }

            Behavior on scale { enabled: !root.isDropTarget; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            // تم إصلاح Binding Loop هنا
            scale: 1.0

            SequentialAnimation on scale {
                running: root.isDropTarget
                loops: Animation.Infinite
                NumberAnimation { to: 1.08; duration: 280; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 280; easing.type: Easing.InOutSine }
            }
        }

        // ── أيقونات المعاينة داخل المجلد ──
        Item {
            id: previewWrap
            anchors.fill: parent
            anchors.margins: root.width * 0.18
            scale: shapeBgContainer._scaleValue
            z: 1

            readonly property real _spacing: previewWrap.width * 0.08
            readonly property real _cellSize: (previewWrap.width - _spacing) / 2

            Repeater {
                model: (root.apps || []).slice(0, 4)
                delegate: AdaptiveIcon {
                    id: previewIcon
                    required property var modelData
                    required property int index

                    width: previewWrap._cellSize
                    height: previewWrap._cellSize
                    size: previewWrap._cellSize

                    x: (index % 2) * (previewWrap._cellSize + previewWrap._spacing)
                    y: Math.floor(index / 2) * (previewWrap._cellSize + previewWrap._spacing)

                    visible: false
                    Component.onCompleted: Qt.callLater(function() { previewIcon.visible = true })

                    iconItem: Image {
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        source: previewIcon.modelData.iconName
                            ? Quickshell.iconPath(previewIcon.modelData.iconName, true) : ""
                    }
                }
            }
        }
    }
}