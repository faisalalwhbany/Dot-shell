// M3FolderExpandedView.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.services
import qs.components.desktop
import qs.components.desktop.components

M3Popup {
    id: root

    required property var folderRoot

    // الأب: نفس نافذة المحتوى المستخدمة سابقاً - نظام إحداثيات واحد بسيط
    parent: folderRoot.Window ? folderRoot.Window.contentItem : folderRoot

    clip: true
    modal: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onOpenedChanged: {
        if (opened) {
            AppFolderFocusState.registerOpen()
        } else {
            AppFolderFocusState.registerClosed()
        }
    }

    Component.onDestruction: {
        if (root.opened) AppFolderFocusState.registerClosed()
    }

    readonly property color outlineVariantAlpha: Qt.rgba(
        Theme.m3_outlineVariant.r, Theme.m3_outlineVariant.g, Theme.m3_outlineVariant.b, 0.5)

    readonly property int cellWidth: folderRoot.effectiveIconSize + 26
    readonly property int gridContentWidth: folderRoot.gridColumns * cellWidth + (folderRoot.gridColumns - 1) * 16
    readonly property int requiredCardWidth: gridContentWidth + 64
    readonly property int baseCardWidth: Math.max(360, Math.min(requiredCardWidth, 720))

    // ─────────────────────────────────────────────────────────────
    // إدارة الحجم/الموضع: قيم "منكمشة" عند الفتح (تطابق مكان أيقونة
    // المجلد المطوية بالضبط) ثم تمدد نحو الحجم النهائي المقيَّد ضمن حدود
    // الشاشة. عند الإغلاق: exit: Transition يقرأ هذه القيم مباشرة كأهداف.
    // ─────────────────────────────────────────────────────────────
    property real _collapsedX: 0
    property real _collapsedY: 0
    property real _collapsedSize: 88
    property bool _animatePosition: false

    readonly property real finalWidth: baseCardWidth + (folderRoot.showSettingsPanel ? 40 : 0)
    readonly property real finalHeight: 500

    // هامش أمان بين حافة البطاقة وحافة الشاشة
    readonly property int screenEdgeMargin: 12

    width: _collapsedSize
    height: _collapsedSize

    // نشِطة فقط أثناء الفتح (توسيع من الأيقونة إلى الحجم الكامل).
    Behavior on x { enabled: root._animatePosition; NumberAnimation { duration: root.m3SpringSlow; easing.type: Easing.OutQuint } }
    Behavior on y { enabled: root._animatePosition; NumberAnimation { duration: root.m3SpringSlow; easing.type: Easing.OutQuint } }
    Behavior on width { enabled: root._animatePosition; NumberAnimation { duration: root.m3SpringSlow; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
    Behavior on height { enabled: root._animatePosition; NumberAnimation { duration: root.m3SpringSlow; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }

    readonly property int m3SpringSlow: folderRoot.reduceMotion ? 0 : 320

    onAboutToHide: {
        root._animatePosition = false
    }

    onClosed: {
        folderRoot.isExpanded = false
    }

    // ── حركة الخروج: انكماش نحو موضع الأيقونة الأصلي ──
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { target: root; property: "x"; to: root._collapsedX; duration: 260; easing.type: Easing.InQuart }
            NumberAnimation { target: root; property: "y"; to: root._collapsedY; duration: 260; easing.type: Easing.InQuart }
            NumberAnimation { target: root; property: "width"; to: root._collapsedSize; duration: 260; easing.type: Easing.InQuart }
            NumberAnimation { target: root; property: "height"; to: root._collapsedSize; duration: 260; easing.type: Easing.InQuart }
        }
    }

    Keys.onEscapePressed: {
        if (folderRoot.showSettingsPanel) folderRoot.showSettingsPanel = false
        else close()
    }

    // ─────────────────────────────────────────────────────────────
    // فتح المجلد: يحسب موضع أيقونة المجلد الفعلي مباشرة وقت النقر (لا
    // يعتمد على أي خاصية مخزَّنة مسبقاً)، يضبط القيم المنكمشة، يفتح
    // الـ Popup، ثم بعد Qt.callLater يوسّعها إلى الحجم النهائي مع تقييد
    // صريح ضمن حدود الشاشة.
    // ─────────────────────────────────────────────────────────────
    function openFromFolder() {
        if (!folderRoot.Window || !folderRoot.Window.contentItem) return
        const originPos = folderRoot.mapToItem(folderRoot.Window.contentItem, 0, 0)
        const originSize = folderRoot.width

        root._collapsedX = originPos.x
        root._collapsedY = originPos.y
        root._collapsedSize = originSize
        root._animatePosition = false

        width = root._collapsedSize
        height = root._collapsedSize
        x = root._collapsedX
        y = root._collapsedY

        folderRoot.isExpanded = true
        open()

        Qt.callLater(function() {
            root._animatePosition = true

            let fx = originPos.x - (root.finalWidth - originSize) / 2
            let fy = originPos.y - (root.finalHeight - originSize) / 2

            if (root.parent) {
                fx = Math.max(root.screenEdgeMargin, Math.min(fx, root.parent.width - root.finalWidth - root.screenEdgeMargin))
                fy = Math.max(root.screenEdgeMargin, Math.min(fy, root.parent.height - root.finalHeight - root.screenEdgeMargin))
            }

            width = root.finalWidth
            height = root.finalHeight
            x = fx
            y = fy
        })
    }

    background: Rectangle {
        id: cardBg
        radius: 32
        color: Theme.m3_surfaceContainerHigh
        opacity: folderRoot.folderOpacity
        border.color: root.outlineVariantAlpha
        border.width: 1
        antialiasing: true

        MultiEffect {
            source: cardBg
            anchors.fill: cardBg
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: 0.12
            shadowBlur: 32
            shadowVerticalOffset: 6
            z: -1
        }
    }

    component M3IconButton: Rectangle {
        id: btn

        property color idleColor: "transparent"
        property color hoverColor: Theme.m3_secondaryContainer
        property color iconIdleColor: Theme.m3_onSurfaceVariant
        property color iconHoverColor: iconIdleColor
        property string iconText: ""
        property int iconSize: 18
        property bool pressedScaleEnabled: true

        signal clicked()

        readonly property bool hovered: mouseArea.containsMouse
        readonly property bool pressedNow: mouseArea.pressed

        width: 40
        height: 40
        radius: width / 2
        color: hovered ? hoverColor : idleColor
        scale: pressedScaleEnabled && pressedNow ? 0.92 : 1.0

        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: btn.iconText
            font.pixelSize: btn.iconSize
            color: btn.hovered ? btn.iconHoverColor : btn.iconIdleColor
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    contentItem: ColumnLayout {
        id: cardContent
        width: root.width
        spacing: 20

        RowLayout {
            Layout.fillWidth: true; spacing: 12
            visible: !folderRoot.showSettingsPanel

            Rectangle {
                Layout.preferredWidth: 48; Layout.preferredHeight: 48
                radius: 16
                color: folderRoot.effectiveAccentColor
                Behavior on color { ColorAnimation { duration: 300 } }
                Text { anchors.centerIn: parent; text: "󰉋"; font.pixelSize: 24; color: Theme.m3_onPrimaryContainer }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                TextField {
                    id: nameInput
                    Layout.fillWidth: true
                    text: folderRoot.folderName
                    font.pixelSize: 20; font.weight: Font.Bold
                    color: Theme.m3_onSurface
                    horizontalAlignment: Text.AlignLeft
                    background: Rectangle {
                        color: nameInput.enabled && nameInput.activeFocus ? Theme.m3_surfaceContainerHighest : "transparent"
                        radius: 8
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                    enabled: folderRoot.isEditing
                    cursorDelegate: Rectangle { visible: nameInput.enabled; color: Theme.m3_primary; width: 2; radius: 1 }
                    selectByMouse: true

                    onEnabledChanged: {
                        if (enabled) {
                            Qt.callLater(function() { nameInput.forceActiveFocus() })
                        }
                    }

                    function commitLocalName() {
                        const trimmed = text.trim()
                        if (trimmed.length === 0) {
                            text = folderRoot.folderName
                        } else {
                            folderRoot.commitFolderName(trimmed)
                        }
                    }

                    onEditingFinished: commitLocalName()
                    Keys.onReturnPressed: commitLocalName()
                }

                Text {
                    Layout.leftMargin: 6
                    visible: !folderRoot.isEditing
                    text: folderRoot.appCount === 0 ? "فارغ" : (folderRoot.appCount + " " + (folderRoot.appCount === 1 ? "تطبيق" : "تطبيقات"))
                    font.pixelSize: 13; font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                    opacity: 0.8
                }
            }

            M3IconButton {
                visible: folderRoot.isEditing
                idleColor: Theme.m3_primaryContainer
                hoverColor: Theme.m3_primary
                iconIdleColor: Theme.m3_onPrimaryContainer
                iconHoverColor: Theme.m3_onPrimary
                iconText: "󰐗"
                onClicked: folderRoot.openAddAppOverlay()
            }

            M3IconButton {
                hoverColor: Theme.m3_tertiaryContainer
                iconText: "󰢻"
                onClicked: folderRoot.showSettingsPanel = true
            }

            M3IconButton {
                hoverColor: Theme.m3_secondaryContainer
                iconText: folderRoot.isEditing ? "✓" : "󰒓"
                iconSize: 17
                onClicked: {
                    if (folderRoot.isEditing) nameInput.commitLocalName()
                    folderRoot.isEditing = !folderRoot.isEditing
                }
            }

            M3IconButton {
                idleColor: Theme.m3_surfaceContainerHigh
                hoverColor: Theme.m3_errorContainer
                iconHoverColor: Theme.m3_onErrorContainer
                iconText: "󰅖"
                onClicked: root.close()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: folderRoot.statusMessage.length > 0 ? 36 : 0
            radius: 12
            color: Theme.m3_secondaryContainer
            clip: true
            visible: height > 0 && !folderRoot.showSettingsPanel
            Behavior on Layout.preferredHeight { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰄬"; font.pixelSize: 14; color: Theme.m3_onSecondaryContainer }
                Text {
                    text: folderRoot.statusMessage
                    font.pixelSize: 13; font.weight: Font.Medium
                    color: Theme.m3_onSecondaryContainer
                }
            }
        }

        /*Flow {
            Layout.fillWidth: true; spacing: 14
            visible: folderRoot.isEditing && !folderRoot.showSettingsPanel
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }

            Repeater {
                model: [
                    Theme.m3_primaryContainer,
                    Theme.m3_secondaryContainer,
                    Theme.m3_tertiaryContainer,
                    Theme.m3_errorContainer,
                    Theme.m3_surfaceContainerHighest
                ]
                delegate: Rectangle {
                    width: 36; height: 36
                    radius: (!folderRoot.useCustomColor && folderRoot.folderAccentColor === modelData) ? 18 : 10
                    color: modelData
                    border.width: (!folderRoot.useCustomColor && folderRoot.folderAccentColor === modelData) ? 2 : 0
                    border.color: Theme.m3_onSurface
                    Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                    scale: colorMouse.pressed ? 0.90 : 1.0
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    MouseArea {
                        id: colorMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            folderRoot.useCustomColor = false
                            folderRoot.folderAccentColor = modelData
                        }
                    }
                }
            }

            Rectangle {
                width: 36; height: 36; radius: sortMouse.containsMouse ? 10 : 18
                color: folderRoot.sortMode !== 0 ? Theme.m3_primaryContainer : "transparent"
                border.width: folderRoot.sortMode !== 0 ? 0 : 1
                border.color: Theme.m3_outlineVariant
                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }
                Text { anchors.centerIn: parent; text: "󰒺"; font.pixelSize: 16; color: folderRoot.sortMode !== 0 ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant }
                MouseArea {
                    id: sortMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        folderRoot.sortMode = folderRoot.sortMode === 1 ? 0 : 1
                        folderRoot.syncFolderApps()
                    }
                }
            }
        }*/

        // ──────────────────────────────────────────────
        // منطقة المحتوى الرئيسية: StackLayout بين شبكة التطبيقات ولوحة
        // الإعدادات - بدل عنصرين متجاورين بـ visible/active متنافسين.
        // ──────────────────────────────────────────────
        StackLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            currentIndex: folderRoot.showSettingsPanel ? 1 : 0

            // ── الفهرس 0: شبكة التطبيقات + شريط تمرير ──
            Item {
                id: appsContainer
                ScrollView {
                    id: appsScrollView
                    anchors.fill: parent
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ScrollBar.vertical: ScrollBar {
                        id: vBar
                        policy: appsGrid.implicitHeight > appsScrollView.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff

                        contentItem: Rectangle {
                            implicitWidth: 6
                            radius: 3
                            color: vBar.pressed ? Theme.m3_primary : Theme.m3_outline
                            opacity: vBar.policy === ScrollBar.AlwaysOn ? (vBar.pressed || vBar.hovered ? 0.8 : 0.4) : 0.0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        background: Rectangle {
                            implicitWidth: 6
                            radius: 3
                            color: Theme.m3_surfaceContainerHighest
                            opacity: vBar.policy === ScrollBar.AlwaysOn ? 0.3 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }
                    }

                    //width: Math.max(appsScrollView.width, root.gridContentWidth)
                    Grid {
                        id: appsGrid
                        width: root.gridContentWidth
                        // حساب المنتصف بناءً على العرض الكامل لـ ScrollView متجاهلاً شريط التمرير
                        x: Math.max(0, (appsScrollView.width - width) / 2)
                        columns: folderRoot.gridColumns; spacing: 16

                        move: Transition {
                            NumberAnimation { properties: "x,y"; duration: 300; easing.type: Easing.OutCubic }
                        }

                        Repeater {
                            id: appsRepeater
                            model: folderRoot.folderAppsModel
                            delegate: Item {
                                id: gridCell
                                width: folderRoot.effectiveIconSize + 26; height: folderRoot.effectiveIconSize + 42

                                Item {
                                    id: appDelegate
                                    width: gridCell.width
                                    height: gridCell.height
                                    x: 0; y: 0

                                    property bool dragActive: false
                                    property int appDelegateIndex: index

                                    // إصلاح: علم منفصل يُقفل الـ Behavior بشكل متزامن
                                    // ومضمون أثناء لحظة تغيير parent/x/y نفسها في onPressed
                                    // - يمنع أي التقاط لحركة انتقالية عابرة ناتجة عن تغيّر
                                    // نظام الإحداثيات المرجعي عند تغيير parent.
                                    property bool _reparenting: false

                                    Drag.active: appDelegate.dragActive
                                    Drag.source: appDelegate
                                    Drag.keys: ["m3-folder-reorder"]
                                    Drag.hotSpot.x: width / 2
                                    Drag.hotSpot.y: height / 2

                                    Behavior on x {
                                        enabled: !appDelegate.dragActive && !appDelegate._reparenting
                                        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
                                    }
                                    Behavior on y {
                                        enabled: !appDelegate.dragActive && !appDelegate._reparenting
                                        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
                                    }

                                    DropArea {
                                        id: reorderDrop
                                        anchors.fill: parent
                                        keys: ["m3-folder-reorder"]
                                        onEntered: (drag) => {
                                            if (drag.source && drag.source !== appDelegate && folderRoot.isEditing
                                                    && drag.source.appDelegateIndex !== undefined) {
                                                folderRoot.moveApp(drag.source.appDelegateIndex, appDelegate.appDelegateIndex)
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        anchors.fill: parent; spacing: 8

                                        Item {
                                            Layout.alignment: Qt.AlignHCenter
                                            width: folderRoot.effectiveIconSize; height: folderRoot.effectiveIconSize

                                            Rectangle {
                                                id: hoverBg
                                                anchors.fill: parent
                                                radius: appM.containsMouse ? width * 0.30 : width * folderRoot.cornerStyle
                                                color: appM.containsMouse ? Theme.m3_secondaryContainer : "transparent"
                                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                                Behavior on color { ColorAnimation { duration: 200 } }
                                            }

                                            AdaptiveIcon {
                                                id: appIconAdaptive
                                                anchors.fill: parent
                                                size: folderRoot.effectiveIconSize
                                                iconScaleFactor: folderRoot.effectiveIconInner / folderRoot.effectiveIconSize

                                                scale: appM.pressed ? 0.92 : (appDelegate.dragActive ? 1.08 : 1.0)
                                                rotation: appDelegate.dragActive ? -2 : 0
                                                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                                Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                                                layer.enabled: appDelegate.dragActive
                                                layer.effect: MultiEffect {
                                                    shadowEnabled: true
                                                    shadowColor: Qt.rgba(0, 0, 0, 0.3)
                                                    shadowBlur: 1.5
                                                    shadowVerticalOffset: 8
                                                }

                                                iconItem: Image {
                                                    source: Quickshell.iconPath(model.icon, "application-x-executable")
                                                    fillMode: Image.PreserveAspectFit
                                                    opacity: model.missing ? 0.4 : 1.0
                                                }
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: hoverBg.radius
                                                color: "transparent"
                                                border.width: appDelegate.dragActive ? 2 : 0
                                                border.color: Theme.m3_primary
                                                Behavior on border.width { NumberAnimation { duration: 150 } }
                                            }

                                            Rectangle {
                                                visible: !!model.missing
                                                anchors.bottom: parent.bottom; anchors.right: parent.right
                                                width: 18; height: 18; radius: 9
                                                color: Theme.m3_errorContainer
                                                Text { anchors.centerIn: parent; text: "!"; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onErrorContainer }
                                            }

                                            Rectangle {
                                                visible: folderRoot.isEditing
                                                z: 9999
                                                anchors.top: parent.top; anchors.right: parent.right
                                                anchors.topMargin: -6; anchors.rightMargin: -6
                                                width: 24; height: 24; radius: 12
                                                color: Theme.m3_errorContainer
                                                scale: delM.pressed ? 0.90 : 1.0
                                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                                Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.m3_onErrorContainer }
                                                MouseArea {
                                                    id: delM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: folderRoot.requestRemoveApp(model.id, model.name)
                                                }
                                            }

                                            MouseArea {
                                                id: appM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: folderRoot.isEditing ? Qt.SizeAllCursor : Qt.PointingHandCursor
                                                drag.target: null

                                                property real _startDelegateX: 0
                                                property real _startDelegateY: 0
                                                property real _startMouseSceneX: 0
                                                property real _startMouseSceneY: 0

                                                onClicked: {
                                                    if (!folderRoot.isEditing) folderRoot.launchApp(model.id)
                                                }

                                                onPressed: (mouse) => {
                                                    if (folderRoot.isEditing) {
                                                        appDelegate._reparenting = true
                                                        appDelegate.dragActive = true

                                                        // ─── التعديل هنا ───
                                                        // استخدام appsContainer بدلاً من النافذة الرئيسية
                                                        var dragParent = appsContainer 
                                                        var delegateTopLeft = appDelegate.mapToItem(dragParent, 0, 0)
                                                        var mouseScenePos = appM.mapToItem(dragParent, mouse.x, mouse.y)

                                                        appM._startDelegateX = delegateTopLeft.x
                                                        appM._startDelegateY = delegateTopLeft.y
                                                        appM._startMouseSceneX = mouseScenePos.x
                                                        appM._startMouseSceneY = mouseScenePos.y

                                                        appDelegate.parent = dragParent
                                                        appDelegate.x = delegateTopLeft.x
                                                        appDelegate.y = delegateTopLeft.y
                                                        appDelegate.z = 9999

                                                        appDelegate._reparenting = false
                                                    }
                                                }

                                                onPositionChanged: (mouse) => {
                                                    if (folderRoot.isEditing && appDelegate.dragActive) {
                                                        // ─── التعديل هنا ───
                                                        var dragParent = appsContainer
                                                        var mouseScenePos = appM.mapToItem(dragParent, mouse.x, mouse.y)

                                                        var deltaX = mouseScenePos.x - appM._startMouseSceneX
                                                        var deltaY = mouseScenePos.y - appM._startMouseSceneY

                                                        appDelegate.x = appM._startDelegateX + deltaX
                                                        appDelegate.y = appM._startDelegateY + deltaY
                                                    }
                                                }

                                                onReleased: {
                                                    if (folderRoot.isEditing) {
                                                        appDelegate.parent = gridCell
                                                        appDelegate.x = 0
                                                        appDelegate.y = 0
                                                        appDelegate.z = 1
                                                        appDelegate.dragActive = false
                                                    }
                                                }

                                                ToolTip.visible: !folderRoot.isEditing && folderRoot.showGenericNameTooltips && containsMouse && model.genericName && model.genericName.length > 0
                                                ToolTip.text: model.genericName || ""
                                                ToolTip.delay: 600
                                            }
                                        }

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            visible: folderRoot.showAppNamesInGrid
                                            text: model.name
                                            font.pixelSize: 12; font.weight: Font.Medium
                                            color: model.missing ? Theme.m3_outline : Theme.m3_onSurface
                                            opacity: 0.9
                                            elide: Text.ElideRight
                                            Layout.maximumWidth: appDelegate.width - 2
                                            horizontalAlignment: Text.AlignHCenter
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    visible: folderRoot.appCount === 0
                    spacing: 16

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 80; height: 80; radius: 40
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.m3_surfaceVariant
                        Text { anchors.centerIn: parent; text: "󰏗"; font.pixelSize: 36; color: Theme.m3_outline }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: folderRoot.emptyStateHint
                        font.pixelSize: 14
                        color: Theme.m3_onSurfaceVariant
                        opacity: 0.8
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        Layout.maximumWidth: 280
                    }
                }
            }

            // ── الفهرس 1: لوحة الإعدادات (Loader كسول - يُحمَّل مرة واحدة
            // فقط عند أول دخول، ويبقى موجوداً بعدها؛ الإخفاء يتم بواسطة
            // StackLayout.currentIndex وليس بتدمير/إعادة بناء العنصر) ──
            Loader {
                active: folderRoot.showSettingsPanel || _everActivated
                asynchronous: true
                property bool _everActivated: false
                onActiveChanged: if (active) _everActivated = true
                sourceComponent: settingsPanelComponent
            }
        }
    }

    Component {
        id: settingsPanelComponent

        M3FolderSettingsPanel {
            root: folderRoot
        }
    }
}