// AppFolderPopup.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.themes
import qs.services
import qs.modules
import qs.modules.RoundedPolygon
import qs.components.desktop.components


M3Popup {
    id: root


    clip: true


    // ── الحالة الهدف ──
    property string folderName: ""
    property var folderApps: []


    // ── خصائص التخصيص ──
    property string folderColorMode: "none"
    property real folderHue: -1
    property real folderHue2: 0.9
    property string folderCornerStyle: "rounded"
    property string folderShape: "circle"
    property real folderBgOpacity: 1.0
    property bool folderGlowEnabled: false
    property string folderSpacingMode: "normal"
    property int folderColumns: 4
    property string folderIconScale: "m"
    property string folderSortMode: "manual"


    // ── مرجع المنطق ──
    required property var logic


    // ── متغيرات الأنيميشن ──
    property real originX: 0
    property real originY: 0
    property real originSize: 88
    property real _collapsedX: 0
    property real _collapsedY: 0
    property real _collapsedSize: 88
    property bool _animatePosition: false


    // ── الخصائص المحسوبة ──
    readonly property color _resolvedFolderColor: {
        if (folderColorMode === "auto") return Theme.m3_primary
        if (folderColorMode === "solid" || folderColorMode === "gradient")
            return Qt.hsla(folderHue, 0.55, 0.5, 1.0)
        return "transparent"
    }
    readonly property color _resolvedFolderColor2: Qt.hsla(folderHue2, 0.55, 0.5, 1.0)
    readonly property bool _hasFolderColor: folderColorMode !== "none"
    readonly property real _iconCellSize: folderIconScale === "s" ? 46 : (folderIconScale === "l" ? 68 : 56)
    readonly property real _iconGlyphSize: folderIconScale === "s" ? 28 : (folderIconScale === "l" ? 44 : 36)
    readonly property real _gridRowSpacing: folderSpacingMode === "compact" ? 10 : (folderSpacingMode === "relaxed" ? 26 : 18)
    readonly property real _gridColSpacing: folderSpacingMode === "compact" ? 4 : (folderSpacingMode === "relaxed" ? 14 : 8)


    width: 420
    readonly property real naturalHeight: Math.min(560, 120 + Math.ceil(folderApps.length / Math.max(2, folderColumns)) * (_iconCellSize + 46 + _gridRowSpacing))
    height: naturalHeight


    // M3 Expressive: حركات مرنة (Spring-like) للفتح والإغلاق
    Behavior on x { enabled: root._animatePosition; NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
    Behavior on y { enabled: root._animatePosition; NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
    Behavior on width { enabled: root._animatePosition; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
    Behavior on height { enabled: root._animatePosition; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }


    // ── حركة الخروج: انكماش ناعم وسريع نحو موضع الأيقونة الأصلي ──
    exit: Transition {
        NumberAnimation {
            properties: "x,y,width,height"
            duration: 260
            easing.type: Easing.InQuart
        }
    }


    // معالج إشارة aboutToHide الخاصة بـ Popup — يضبط القيم الهدف قبل تشغيل exit
    onAboutToHide: {
        x = root._collapsedX
        y = root._collapsedY
        width = root._collapsedSize
        height = root._collapsedSize
    }


    signal appRemoveRequested(string appId)
    signal folderRenameRequested()
    signal folderDeleteRequested()
    signal customizeRequested()
    // ── طلب عرض خصائص تطبيق مفرد داخل المجلد (يُعالَج في DesktopIconsLayer) ──
    signal appPropertiesRequested(var appData)


    function openFor(name, apps, atX, atY, atSize, colorMode, hue, hue2, cornerStyle, bgOpacityValue, glowEnabled, spacingMode, columns, iconScale, sortMode, shapeKey) {
        folderName = name
        folderApps = apps || []
        folderColorMode = colorMode || "none"
        folderHue = hue !== undefined && hue !== null ? hue : -1
        folderHue2 = hue2 !== undefined && hue2 !== null ? hue2 : 0.9
        folderCornerStyle = cornerStyle || "rounded"
        folderShape = (shapeKey && shapeKey.length > 0) ? shapeKey
            : (folderCornerStyle === "square" ? "square" : (folderCornerStyle === "circle" ? "circle" : "square"))
        folderBgOpacity = bgOpacityValue !== undefined ? bgOpacityValue : 1.0
        folderGlowEnabled = glowEnabled === true
        folderSpacingMode = spacingMode || "normal"
        folderColumns = columns || 4
        folderIconScale = iconScale || "m"
        folderSortMode = sortMode || "manual"


        const finalWidth = 420
        const finalHeight = Math.min(560, 120 + Math.ceil((apps || []).length / Math.max(2, folderColumns)) * (_iconCellSize + 46 + _gridRowSpacing))


        const collapsedSize = atSize !== undefined ? atSize : finalWidth
        const collapsedX = atX !== undefined ? atX : (root.parent ? (root.parent.width - finalWidth) / 2 : 0)
        const collapsedY = atY !== undefined ? atY : (root.parent ? (root.parent.height - finalHeight) / 2 : 0)


        root._collapsedX = collapsedX
        root._collapsedY = collapsedY
        root._collapsedSize = collapsedSize
        root._animatePosition = false


        width = collapsedSize
        height = collapsedSize
        x = collapsedX
        y = collapsedY


        open()


        Qt.callLater(function() {
            root._animatePosition = true
            let fx = atX !== undefined ? atX - (finalWidth - collapsedSize) / 2 : x
            let fy = atY !== undefined ? atY - (finalHeight - collapsedSize) / 2 : y
            if (root.parent) {
                fx = Math.max(12, Math.min(fx, root.parent.width - finalWidth - 12))
                fy = Math.max(12, Math.min(fy, root.parent.height - finalHeight - 12))
            }
            width = finalWidth
            height = finalHeight
            x = fx
            y = fy
        })
    }


    function applyCustomization(patch) {
        if (patch.colorMode !== undefined) folderColorMode = patch.colorMode
        if (patch.hue !== undefined) folderHue = patch.hue
        if (patch.hue2 !== undefined) folderHue2 = patch.hue2
        if (patch.cornerStyle !== undefined) folderCornerStyle = patch.cornerStyle
        if (patch.shape !== undefined) folderShape = patch.shape
        if (patch.bgOpacity !== undefined) folderBgOpacity = patch.bgOpacity
        if (patch.glowEnabled !== undefined) folderGlowEnabled = patch.glowEnabled
        if (patch.spacingMode !== undefined) folderSpacingMode = patch.spacingMode
        if (patch.columns !== undefined) folderColumns = patch.columns
        if (patch.iconScale !== undefined) folderIconScale = patch.iconScale
        if (patch.sortMode !== undefined) folderSortMode = patch.sortMode
    }


    function refreshApps(apps) {
        folderApps = apps || []
    }


    // ── فتح قائمة سياق خاصة بتطبيق مفرد داخل المجلد ──
    function openAppContextMenu(appData, sceneX, sceneY) {
        appContextMenuLoader.active = true
        appContextMenuLoader.item.appData = appData
        appContextMenuLoader.item.openAt(sceneX, sceneY)
    }


    // ── نقل تطبيق من هذا المجلد إلى مجلد تطبيقات آخر ──
    function moveAppToFolder(appId, targetFolderName) {
        const removed = root.logic.removeAppFromFolder(root.folderName, appId)
        if (!removed) return
        root.logic.addAppToFolder(targetFolderName, removed)
        root.folderApps = root.folderApps.filter(a => a.appId !== appId)
    }


    contentItem: ColumnLayout {
        id: rootContentLayout
        width: root.width
        spacing: 12


        // ── رأس النافذة ──
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            spacing: 8


            opacity: root.opened ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }


            // شارة الشكل/اللون
            Item {
                visible: root._hasFolderColor
                width: 18; height: 18
                Layout.rightMargin: 4


                ShapeCanvas {
                    id: headerShapeMask
                    anchors.fill: parent
                    color: "white"
                    roundedPolygon: IconShapeRegistry.getPolygon(root.folderShape)
                }


                Rectangle {
                    anchors.fill: parent
                    gradient: root.folderColorMode === "gradient" ? headerGradient : null
                    color: root.folderColorMode === "gradient" ? "transparent" : Qt.alpha(root._resolvedFolderColor, root.folderBgOpacity)


                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: headerShapeMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 0.05
                    }


                    Gradient {
                        id: headerGradient
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(root._resolvedFolderColor, root.folderBgOpacity) }
                        GradientStop { position: 1.0; color: Qt.alpha(root._resolvedFolderColor2, root.folderBgOpacity) }
                    }
                }
            }


            Text {
                text: root.folderName
                color: Theme.m3_onSurface
                font.pixelSize: 20 // أكبر قليلاً لـ Expressive
                font.weight: Font.Bold
                Layout.fillWidth: true
                elide: Text.ElideRight
            }


            // أزرار الإجراءات (مكون موحد ونظيف)
            HeaderAction { iconText: "⚙"; onClicked: root.customizeRequested() }
            HeaderAction { iconText: "✎"; onClicked: root.folderRenameRequested() }
            HeaderAction { iconText: "🗑"; onClicked: root.folderDeleteRequested() }
            HeaderAction { iconText: "✕"; onClicked: root.close() }
        }


        // ── حالة المجلد الفارغ ──
        ColumnLayout {
            visible: root.folderApps.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 16
            spacing: 6


            Item { Layout.fillHeight: true }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "📂"
                font.pixelSize: 34
                opacity: 0.5
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "لا توجد تطبيقات في هذا المجلد"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 13
            }
            Item { Layout.fillHeight: true }
        }


        // ── شبكة التطبيقات ──
        Flickable {
            visible: root.folderApps.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 16
            contentWidth: width
            contentHeight: appsGrid.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // ── لمس: تمرير عمودي سلس بدون تأخير الضغط ──
            flickableDirection: Flickable.VerticalFlick
            pressDelay: 0
            maximumFlickVelocity: 2500


            GridLayout {
                id: appsGrid
                width: parent.width
                columns: Math.max(2, root.folderColumns)
                rowSpacing: root._gridRowSpacing
                columnSpacing: root._gridColSpacing


                Repeater {
                    model: root.folderApps


                    delegate: ColumnLayout {
                        id: appCell
                        required property var modelData
                        Layout.preferredWidth: (appsGrid.width - appsGrid.columnSpacing * (appsGrid.columns - 1)) / appsGrid.columns
                        spacing: 8


                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            width: root._iconCellSize
                            height: root._iconCellSize


                            // خلفية الأيقونة - تتغير ديناميكياً في M3 Expressive
                            Rectangle {
                                id: iconBg
                                anchors.fill: parent
                                // التحول من دائرة إلى Squircle عند التحويم أو الضغط
                                radius: (appHover.hovered || appContextTap.pressed || appTouchLongPress.pressed) ? width * 0.35 : width / 2
                                color: (appContextTap.pressed || appTouchLongPress.pressed) ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                                scale: (appTap.pressed || appTouchLongPress.pressed) ? 0.88 : 1.0


                                Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
                                Behavior on color { ColorAnimation { duration: 200 } }


                                // طبقة الحالة (State Layer) - ميزة أساسية في M3
                                Rectangle {
                                    anchors.fill: parent
                                    radius: iconBg.radius
                                    color: Theme.m3_onSurface
                                    opacity: (appTap.pressed || appTouchLongPress.pressed) ? 0.12 : (appHover.hovered ? 0.08 : 0)
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                }


                                AdaptiveIcon {
                                    anchors.centerIn: parent
                                    size: root._iconGlyphSize
                                    iconItem: Image {
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        source: appCell.modelData.iconName ? Quickshell.iconPath(appCell.modelData.iconName, true) : ""
                                    }
                                }


                                HoverHandler { id: appHover; cursorShape: Qt.PointingHandCursor }


                                // ── ماوس / تاتش باد: نقرة يسرى = تشغيل ──
                                TapHandler {
                                    id: appTap
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    acceptedButtons: Qt.LeftButton
                                    gesturePolicy: TapHandler.ReleaseWithinBounds
                                    onTapped: {
                                        root.logic.launchApp(appCell.modelData.appId, appCell.modelData.exec, appCell.modelData.runInTerminal)
                                        root.close()
                                    }
                                }


                                // ── ماوس / تاتش باد: نقر أيمن = قائمة السياق ──
                                // ملاحظة: التحويل يتم إلى root.contentItem (Item حقيقي) لا إلى root
                                // نفسه (M3Popup/Popup ليس QQuickItem)، وإلا يفشل mapToItem.
                                TapHandler {
                                    id: appContextTap
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    acceptedButtons: Qt.RightButton
                                    gesturePolicy: TapHandler.ReleaseWithinBounds
                                    onTapped: (eventPoint) => {
                                        const scenePos = iconBg.mapToItem(root.contentItem, eventPoint.position.x, eventPoint.position.y)
                                        root.openAppContextMenu(appCell.modelData, scenePos.x, scenePos.y)
                                    }
                                }


                                // ── لمس / قلم: نقرة = تشغيل، ضغطة مطوّلة = قائمة السياق ──
                                TapHandler {
                                    id: appTouchLongPress
                                    acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
                                    gesturePolicy: TapHandler.ReleaseWithinBounds
                                    longPressThreshold: 0.6

                                    onTapped: {
                                        root.logic.launchApp(appCell.modelData.appId, appCell.modelData.exec, appCell.modelData.runInTerminal)
                                        root.close()
                                    }
                                    onLongPressed: {
                                        const scenePos = iconBg.mapToItem(root.contentItem, point.position.x, point.position.y)
                                        root.openAppContextMenu(appCell.modelData, scenePos.x, scenePos.y)
                                    }
                                }


                                // زر الإزالة (تصميم M3 Expressive مع ألوان Error)
                                Rectangle {
                                    visible: removeHover.hovered || appHover.hovered
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.topMargin: -4
                                    anchors.rightMargin: -4
                                    width: 26; height: 26; radius: 13
                                    color: removeHover.hovered ? Theme.m3_error : Theme.m3_surfaceContainerHighest
                                    border.width: 1
                                    border.color: Qt.alpha(Theme.m3_outline, 0.2)
                                    z: 2
                                    scale: visible ? 1.0 : 0.0


                                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on color { ColorAnimation { duration: 150 } }


                                    Text {
                                        anchors.centerIn: parent
                                        text: "✕"
                                        color: removeHover.hovered ? Theme.m3_onError : Theme.m3_error
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                    }


                                    HoverHandler { id: removeHover; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                        gesturePolicy: TapHandler.ReleaseWithinBounds
                                        onTapped: root.appRemoveRequested(appCell.modelData.appId)
                                    }
                                    TapHandler {
                                        acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
                                        gesturePolicy: TapHandler.ReleaseWithinBounds
                                        onTapped: root.appRemoveRequested(appCell.modelData.appId)
                                    }
                                }
                            }
                        }


                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: parent.Layout.preferredWidth
                            text: appCell.modelData.name || ""
                            color: Theme.m3_onSurface
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }
            }
        }
    }


    // ── تحميل كسول لقائمة سياق تطبيق مفرد داخل المجلد (نسخة مطوّرة) ──
    // الأصل (parent) هو root.contentItem لأنه Item حقيقي يمكن أن يكون
    // مرجعاً بصرياً؛ root نفسه (M3Popup) لا يصلح كـ parent لعنصر Item/Popup آخر.
    Loader {
        id: appContextMenuLoader
        active: false
        z: 5000
        sourceComponent: M3Popup {
            id: appMenu
            parent: root.contentItem
            width: 240
            property var appData: null
            property var otherFolderNames: []
            property bool movePanelExpanded: false
            property real menuHeight: menuColumn.implicitHeight + 16


            function openAt(px, py) {
                otherFolderNames = (root.logic.icons || [])
                    .filter(i => i.isAppFolder === true && i.name !== root.folderName)
                    .map(i => i.name)
                movePanelExpanded = false


                let fx = px, fy = py
                if (fx + width > root.contentItem.width) fx = root.contentItem.width - width - 12
                if (fy + menuHeight > root.contentItem.height) fy = root.contentItem.height - menuHeight - 12
                x = Math.max(4, fx)
                y = Math.max(4, fy)
                open()
            }


            // إعادة ضبط الموضع الرأسي عند تمدد القائمة (توسيع "نقل إلى مجلد")
            // بحيث لا تتجاوز حدود نافذة المجلد.
            onMenuHeightChanged: {
                if (!opened) return
                if (y + menuHeight > root.contentItem.height) {
                    y = Math.max(4, root.contentItem.height - menuHeight - 12)
                }
            }


            contentItem: Column {
                id: menuColumn
                width: appMenu.width
                topPadding: 8
                bottomPadding: 8
                spacing: 2


                // ── رأس مصغّر يوضّح التطبيق المستهدف ──
                RowLayout {
                    width: parent.width - 16
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8


                    AdaptiveIcon {
                        size: 22
                        iconItem: Image {
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            source: (appMenu.appData && appMenu.appData.iconName)
                                ? Quickshell.iconPath(appMenu.appData.iconName, true) : ""
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: appMenu.appData ? (appMenu.appData.name || "") : ""
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                }


                M3MenuDivider {}


                M3MenuItem {
                    text: "فتح"
                    iconGlyph: "open_in_new"
                    onClicked: {
                        const a = appMenu.appData
                        if (a) root.logic.launchApp(a.appId, a.exec, a.runInTerminal)
                        appMenu.close()
                        root.close()
                    }
                }


                M3MenuDivider {}


                M3MenuItem {
                    text: "إظهار في مدير الملفات"
                    iconGlyph: "folder_open"
                    enabled: appMenu.appData && appMenu.appData.exec && appMenu.appData.exec.length > 0
                    opacity: enabled ? 1.0 : 0.38
                    onClicked: {
                        root.logic.revealExecInFileManager(appMenu.appData.exec)
                        appMenu.close()
                    }
                }
                M3MenuItem {
                    text: "نسخ مسار التنفيذ"
                    iconGlyph: "link"
                    enabled: appMenu.appData && appMenu.appData.exec && appMenu.appData.exec.length > 0
                    opacity: enabled ? 1.0 : 0.38
                    onClicked: {
                        root.logic.copyExecPathToSystemClipboard(appMenu.appData.exec)
                        appMenu.close()
                    }
                }
                M3MenuItem {
                    text: "نسخ اسم التطبيق"
                    iconGlyph: "content_copy"
                    enabled: appMenu.appData && appMenu.appData.name && appMenu.appData.name.length > 0
                    opacity: enabled ? 1.0 : 0.38
                    onClicked: {
                        root.logic.copyPathToSystemClipboard(appMenu.appData.name)
                        appMenu.close()
                    }
                }


                M3MenuDivider {}


                // ── نقل التطبيق إلى مجلد آخر (قسم قابل للتوسيع) ──
                M3MenuItem {
                    text: "نقل إلى مجلد آخر"
                    iconGlyph: appMenu.movePanelExpanded ? "expand_less" : "expand_more"
                    enabled: appMenu.otherFolderNames.length > 0
                    opacity: enabled ? 1.0 : 0.38
                    onClicked: {
                        if (appMenu.otherFolderNames.length > 0)
                            appMenu.movePanelExpanded = !appMenu.movePanelExpanded
                    }
                }


                Column {
                    width: parent.width
                    visible: appMenu.movePanelExpanded && appMenu.otherFolderNames.length > 0
                    spacing: 1
                    topPadding: 2
                    bottomPadding: 4


                    Repeater {
                        model: appMenu.otherFolderNames
                        delegate: Item {
                            id: moveRow
                            required property string modelData
                            width: parent.width
                            height: 44   // هدف لمس مريح (كان 32)


                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                radius: 8
                                color: (moveHover.hovered || moveTap.pressed || moveTouchTap.pressed) ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }


                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 24
                                anchors.rightMargin: 16
                                spacing: 8


                                Text {
                                    text: "📁"
                                    font.pixelSize: 14
                                    opacity: 0.8
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: moveRow.modelData
                                    color: Theme.m3_onSurface
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }


                            HoverHandler { id: moveHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                id: moveTap
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: {
                                    const a = appMenu.appData
                                    if (a) root.moveAppToFolder(a.appId, moveRow.modelData)
                                    appMenu.close()
                                }
                            }
                            TapHandler {
                                id: moveTouchTap
                                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: {
                                    const a = appMenu.appData
                                    if (a) root.moveAppToFolder(a.appId, moveRow.modelData)
                                    appMenu.close()
                                }
                            }
                        }
                    }
                }


                M3MenuDivider {}


                M3MenuItem {
                    text: "خصائص"
                    iconGlyph: "info"
                    onClicked: {
                        const a = appMenu.appData
                        if (a) root.appPropertiesRequested(a)
                        appMenu.close()
                    }
                }


                M3MenuDivider {}


                M3MenuItem {
                    text: "إخراج إلى سطح المكتب"
                    iconGlyph: "logout"
                    destructive: true
                    onClicked: {
                        const a = appMenu.appData
                        if (a) root.appRemoveRequested(a.appId)
                        appMenu.close()
                    }
                }
            }
        }
    }


    // ── مكون مدمج لأزرار الرأس ──
    component HeaderAction: Item {
        id: actionBtn
        property string iconText
        signal clicked()


        width: 44; height: 44   // هدف لمس مريح (كان 36)


        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: (actionHover.hovered || actionTap.pressed || actionTouchTap.pressed) ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
            scale: (actionTap.pressed || actionTouchTap.pressed) ? 0.9 : 1.0


            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }


            Text {
                anchors.centerIn: parent
                text: actionBtn.iconText
                color: actionHover.hovered ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                font.pixelSize: 18
                Behavior on color { ColorAnimation { duration: 150 } }
            }


            HoverHandler { id: actionHover; cursorShape: Qt.PointingHandCursor }


            TapHandler {
                id: actionTap
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: actionBtn.clicked()
            }
            TapHandler {
                id: actionTouchTap
                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Stylus
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: actionBtn.clicked()
            }
        }
    }
}