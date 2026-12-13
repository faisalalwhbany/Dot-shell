// M3FolderCompactView.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.modules.RoundedPolygon
import qs.components.desktop

Item {
    id: compactView

    required property var root

    anchors.fill: parent
    visible: !root.isExpanded

    readonly property bool useCustomShape: root.folderShape !== "organic" && root.folderShape !== ""
    readonly property real currentRadius: compactMouse.pressed ? 56 : (compactMouse.containsMouse ? 44 : 99)

    // فتح المجلد: يفوّض كل منطق الموضع/الحجم/التقييد إلى M3Popup الخاص
    // بالحالة الموسّعة عبر openFromFolder()، والذي يحسب موضع root الفعلي
    // على الشاشة في لحظة الاستدعاء نفسها - لا قيمة مخزَّنة مسبقاً.
    function centerWidgetAndExpand() {
        if (root.expandedPopup) {
            root.expandedPopup.openFromFolder()
        }
    }

    // مكوّن داخلي: يغلّف AdaptiveIcon + إعادة ربط/رسم صريحة بعد اكتمال
    // التحميل، لضمان ظهور صورة الأيقونة دوماً (يعالج مشكلة الأيقونة الأولى
    // التي تظهر بخلفية سوداء بلا صورة بسبب تسابق التهيئة في onCompleted).
    component RobustAppIcon: Item {
        id: robustIconRoot
        property string iconSource: ""
        property real robustSize: 46
        property real innerIconScale: 0.72

        width: robustSize
        height: robustSize

        AdaptiveIcon {
            id: adaptiveIconInner
            anchors.fill: parent
            size: robustIconRoot.robustSize
            iconScaleFactor: robustIconRoot.innerIconScale
            iconItem: Image {
                id: imgItem
                source: robustIconRoot.iconSource
                fillMode: Image.PreserveAspectFit
                asynchronous: true

                /*onStatusChanged: {
                    if (status === Image.Ready) Qt.callLater(function() { adaptiveIconInner.attachIconItem() })
                }*/
            }
            visible: imgItem.status === Image.Ready

            /*Component.onCompleted: {
                Qt.callLater(function() {
                    adaptiveIconInner.attachIconItem()
                })
            }*/
        }
    }

    // الأيقونات الأربعة الخلفية "تتسرب" من خلف الشكل الرئيسي
    Item {
        id: peekLayer
        anchors.centerIn: parent
        width: 168; height: 168
        visible: root.appCount > 0
        opacity: compactMouse.containsMouse ? 1.0 : 0.85
        Behavior on opacity { NumberAnimation { duration: root.m3SpringFast } }

        Repeater {
            model: Math.min(root.appCount, 4)
            delegate: Item {
                id: peekCell
                readonly property var appData: root.folderAppsModel.get(index)

                property real ang: (Math.PI / 2) * index - Math.PI / 4
                property real dist: compactMouse.pressed ? 6 : (compactMouse.containsMouse ? 46 : 30)
                x: peekLayer.width/2 + Math.cos(ang) * dist - width/2
                y: peekLayer.height/2 + Math.sin(ang) * dist - height/2
                width: 46; height: 46
                rotation: (index - 1.5) * 6
                scale: compactMouse.containsMouse ? 1.0 : 0.82
                z: -index

                Behavior on x { NumberAnimation { duration: root.m3SpringDefault; easing.type: Easing.OutBack; easing.overshoot: root.m3Overshoot } }
                Behavior on y { NumberAnimation { duration: root.m3SpringDefault; easing.type: Easing.OutBack; easing.overshoot: root.m3Overshoot } }
                Behavior on scale { NumberAnimation { duration: root.m3SpringDefault; easing.type: Easing.OutBack; easing.overshoot: root.m3Overshoot } }

                RobustAppIcon {
                    anchors.fill: parent
                    robustSize: parent.width
                    innerIconScale: 0.72
                    iconSource: Quickshell.iconPath(peekCell.appData.icon, "application-x-executable")
                    opacity: peekCell.appData.missing ? 0.4 : 1.0
                }
            }
        }
    }

    // الشكل الرئيسي
    Item {
        id: folderBg
        anchors.centerIn: parent
        width: 148; height: 148

        scale: compactMouse.pressed ? 0.90 : (compactMouse.containsMouse ? 1.06 : 1.0)
        rotation: compactMouse.containsMouse ? -2 : 0

        Behavior on scale { NumberAnimation { duration: root.m3SpringDefault; easing.type: Easing.OutBack; easing.overshoot: root.m3Overshoot } }
        Behavior on rotation { NumberAnimation { duration: root.m3SpringDefault; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.35)
            shadowBlur: 0.9
            shadowVerticalOffset: 8
        }

        // ── النمط العضوي الأصلي (البلوب) ──
        Rectangle {
            id: organicBody
            anchors.fill: parent
            visible: !compactView.useCustomShape
            radius: compactView.currentRadius
            color: root.effectiveAccentColor
            antialiasing: true
            clip: true

            Behavior on radius { NumberAnimation { duration: root.m3SpringDefault; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on color { ColorAnimation { duration: 300 } }

            border.width: compactDropArea.containsDrag ? 4 : 0
            border.color: Theme.m3_primary
            Behavior on border.width { NumberAnimation { duration: 150 } }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                visible: root.useGradientBackground
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: root.effectiveAccentColor }
                    GradientStop { position: 1.0; color: root.gradientSecondColor }
                }
            }
        }

        // ── النمط المخصص: ShapeCanvas اليدوي ──
        ShapeCanvas {
            id: shapedBody
            anchors.fill: parent
            visible: compactView.useCustomShape
            color: root.effectiveAccentColor
            roundedPolygon: IconShapeRegistry.getPolygon(root.folderShape)
            borderWidth: compactDropArea.containsDrag ? 4 : 0
            borderColor: Theme.m3_primary

            Behavior on color { ColorAnimation { duration: 300 } }
            Behavior on borderWidth { NumberAnimation { duration: 150 } }

            Rectangle {
                anchors.fill: shapedBody
                visible: compactView.useCustomShape && root.useGradientBackground
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: root.effectiveAccentColor }
                    GradientStop { position: 1.0; color: root.gradientSecondColor }
                }
                layer.enabled: compactView.useCustomShape && root.useGradientBackground
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: shapedBody
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 0.05
                }
            }
        }

        // ── محتوى مقنَّع بشكل جسم المجلد (أيقونة الحقيبة الفارغة، الشارة،
        //    وشبكة أيقونات التطبيقات) - محصور داخل حدود 148×148 فقط.
        Item {
            
            id: frontContent
            // عند تفعيل الطفو، لا نحصر المحتوى داخل حدود 148×148 نفسها، بل نسمح
            // له بالتجاوز إلى مساحة folderBg الأكبر (تماماً كمساحة peekLayer) حتى
            // لا تُقصّ الأيقونات الكبيرة أو المتحركة عند الحواف.
            anchors.centerIn: root.iconsFloatOverFolder ? parent : undefined
            anchors.fill: root.iconsFloatOverFolder ? undefined : parent
            width: root.iconsFloatOverFolder ? parent.width + 40 : parent.width
            height: root.iconsFloatOverFolder ? parent.height + 40 : parent.height

            // القناع يُطبَّق فقط عند عدم تفعيل الطفو (السلوك الافتراضي القديم):
            // الأيقونات تُقصّ تحت حدود شكل المجلد (عضوي أو مخصّص).
            layer.enabled: !root.iconsFloatOverFolder
            layer.effect: MultiEffect {
                maskEnabled: !root.iconsFloatOverFolder
                maskSource: compactView.useCustomShape ? shapedBody : organicBody
                maskThresholdMin: 0.5
                maskSpreadAtMin: 0.05
            }

            Text {
                anchors.centerIn: parent
                text: "󰐗"
                font.pixelSize: 34
                color: Theme.m3_onPrimaryContainer
                opacity: 0.85
                visible: root.appCount === 0
            }

            Rectangle {
                visible: root.showCountBadgeCompact && root.appCount > 0
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 6; anchors.rightMargin: 6
                width: 26; height: 26; radius: 13
                color: Theme.m3_tertiaryContainer
                border.width: 2
                border.color: Theme.m3_surface
                Text {
                    anchors.centerIn: parent
                    text: root.appCount > 99 ? "99+" : root.appCount
                    font.pixelSize: root.appCount > 99 ? 9 : 11
                    font.weight: Font.Bold
                    color: Theme.m3_onTertiaryContainer
                }
            }

            // شبكة الأيقونات الأمامية (حتى 4) - RobustAppIcon يضمن ظهور صورة
            // كل أيقونة بشكل موثوق (يحل مشكلة الأيقونة الأولى السوداء).
            Grid {
                anchors.centerIn: parent
                columns: 2; rows: 2
                spacing: 14
                visible: root.appCount > 0

                Repeater {
                    model: root.appCount > 4 ? 4 : root.appCount
                    delegate: Item {
                        id: gridIconCell
                        readonly property var appData: root.folderAppsModel.get(index)

                        width: 52; height: 52
                        rotation: (index % 2 === 0) ? -3 : 3
                        scale: compactMouse.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        RobustAppIcon {
                            anchors.fill: parent
                            robustSize: parent.width
                            innerIconScale: 0.66
                            iconSource: Quickshell.iconPath(gridIconCell.appData.icon, "application-x-executable")
                            opacity: gridIconCell.appData.missing ? 0.4 : 1.0
                        }
                    }
                }
            }
        }

        
        Text {
            anchors.top: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 10
            text: root.folderName
            font.pixelSize: 14; font.weight: Font.Bold
            color: Theme.m3_onSurface
        }

        DropArea {
            id: compactDropArea
            anchors.fill: folderBg
            keys: ["m3-app-item"]
            onDropped: (drop) => {
                if (drop.source && drop.source.appId) {
                    root.addApp(drop.source.appId)
                    root.showStatus("تمت الإضافة إلى " + root.folderName)
                }
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: folderBg
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    compactView.centerWidgetAndExpand()
                    root.showSettingsPanel = true
                    return
                }
                if (root.openOnSingleClick) {
                    compactView.centerWidgetAndExpand()
                }
            }
            onDoubleClicked: {
                if (!root.openOnSingleClick) {
                    compactView.centerWidgetAndExpand()
                }
            }
        }
    }
}