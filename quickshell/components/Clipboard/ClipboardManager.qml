// ClipboardManager.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: managerRoot
    color: "transparent"
    radius: 24
    focus: true

    property var parentWindow: null
    property int count: ClipboardService.count
    property string searchText: ""
    property string activeCategory: "all" // all | pinned | text | link | code | color | image
    property string copiedFeedbackId: ""

    Connections {
        target: ClipboardService
        function onWiped() { listView.model = managerRoot.activeCategory === "pinned" ? ClipboardService.pinnedModel : ClipboardService.model 
            listView.currentIndex = -1
        }
        function onRefreshed() { listView.model = managerRoot.activeCategory === "pinned" ? ClipboardService.pinnedModel : ClipboardService.model 
            listView.currentIndex = -1
        }
        function onItemCopied(clipId) {
            managerRoot.copiedFeedbackId = clipId
            copiedResetTimer.restart()
        }
    }

    Timer {
        id: copiedResetTimer
        interval: 1200
        onTriggered: managerRoot.copiedFeedbackId = ""
    }

    function refresh() {
        ClipboardService.refresh()
    }

    function triggerPrimaryAction(item) {
        if (!item) return
        if (managerRoot.activeCategory === "pinned") {
            ClipboardService.copyPinned({
                clipId: item.clipId,
                content: item.content,
                isImage: item.isImage,
                imgPath: item.imgPath
            })
        } else {
            ClipboardService.copy(item.clipId)
        }
    }

    function matchesFilter(isImg, content, contentType, isPinnedItem) {
        if (isImg && !SettingsManager.clipboardSaveImages) return false

        if (managerRoot.activeCategory === "pinned" && !isPinnedItem) return false
        if (managerRoot.activeCategory === "image" && contentType !== "image") return false
        if (managerRoot.activeCategory === "link" && contentType !== "link" && contentType !== "email") return false
        if (managerRoot.activeCategory === "code" && contentType !== "code") return false
        if (managerRoot.activeCategory === "color" && contentType !== "color") return false
        if (managerRoot.activeCategory === "text" && contentType !== "text") return false

        if (managerRoot.searchText.trim() !== "") {
            if (isImg) return "image صورة".includes(managerRoot.searchText.toLowerCase())
            return content.toLowerCase().includes(managerRoot.searchText.toLowerCase())
        }
        return true
    }

    Keys.onDownPressed: listView.incrementCurrentIndex()
    Keys.onUpPressed: listView.decrementCurrentIndex()
    Keys.onReturnPressed: {
        if (listView.currentIndex >= 0 && listView.currentIndex < listView.count) {
            const item = listView.model.get ? listView.model.get(listView.currentIndex) : listView.model[listView.currentIndex]
            managerRoot.triggerPrimaryAction(item)
        }
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Slash || (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier))) {
            searchField.forceActiveFocus()
            event.accepted = true
        }
    }

    HoverHandler { id: windowHover }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // ═══════════════════════════════════════════════
        //  1. الرأس
        // ═══════════════════════════════════════════════
        Rectangle {
            Layout.fillWidth: true
            height: 54
            radius: 18
            color: Qt.alpha(Theme.m3_primary, 0.07)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 12
                spacing: 10

                Rectangle {
                    width: 34; height: 34; radius: 12
                    color: ClipboardService.paused
                           ? Qt.alpha(Theme.m3_error, 0.15)
                           : Qt.alpha(Theme.m3_primary, 0.14)

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: ClipboardService.paused ? "pause_circle" : "content_paste"
                        size: 20
                        filled: true
                        color: ClipboardService.paused ? Theme.m3_error : Theme.m3_primary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    RowLayout {
                        spacing: 6
                        Text {
                            text: qsTr("الحافظة")
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: Theme.m3_onSurface
                        }
                        Rectangle {
                            visible: ClipboardService.paused
                            implicitWidth: pausedBadge.implicitWidth + 10
                            implicitHeight: 16
                            radius: 8
                            color: Theme.m3_errorContainer
                            Text {
                                id: pausedBadge
                                anchors.centerIn: parent
                                text: qsTr("متوقف")
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                color: Theme.m3_onErrorContainer
                            }
                        }
                    }

                    Text {
                        text: !SettingsManager.clipboardHistory
                              ? qsTr("سجل الحافظة معطّل")
                              : (ClipboardService.count > 0
                                 ? qsTr("%1 / %2 عنصر · %3 مثبّت")
                                   .arg(ClipboardService.count)
                                   .arg(SettingsManager.clipboardMaxItems)
                                   .arg(ClipboardService.pinnedCount)
                                 : qsTr("لا توجد عناصر محفوظة"))
                        font.pixelSize: 10
                        color: !SettingsManager.clipboardHistory
                               ? Qt.alpha(Theme.m3_error, 0.7)
                               : Qt.alpha(Theme.m3_onSurface, 0.5)
                    }
                }

                M3Button {
                    id: pauseBtn
                    size: "xs"
                    shape: "square"
                    variant: ClipboardService.paused ? "danger" : "subtle"
                    active: ClipboardService.paused
                    icon: ClipboardService.paused ? "play_arrow" : "shield_lock"
                    iconSize: 17
                    enabled: SettingsManager.clipboardHistory
                    tooltip: ClipboardService.paused ? qsTr("استئناف السجل") : qsTr("إيقاف السجل مؤقتاً")
                    onClicked: ClipboardService.togglePause()
                }

                M3Button {
                    id: refreshBtn
                    size: "xs"
                    shape: "square"
                    variant: "subtle"
                    icon: "refresh"
                    iconSize: 18
                    enabled: SettingsManager.clipboardHistory
                    tooltip: qsTr("تحديث")
                    onClicked: ClipboardService.refresh()

                    RotationAnimation on iconRotation {
                        running: ClipboardService.loading
                        from: 0; to: 360; duration: 700
                        loops: Animation.Infinite
                        easing.type: Easing.Linear
                        onStopped: refreshBtn.iconRotation = 0
                    }
                }
            }
        }

        // ── شريط تنبيه تعطيل السجل ──
        Rectangle {
            Layout.fillWidth: true
            height: !SettingsManager.clipboardHistory ? 44 : 0
            opacity: !SettingsManager.clipboardHistory ? 1.0 : 0.0
            clip: true
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
            radius: 12
            color: Qt.alpha(Theme.m3_error, 0.08)
            border.color: Qt.alpha(Theme.m3_error, 0.2)
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                MaterialSymbol { icon: "block"; size: 18; color: Theme.m3_error }
                Text {
                    text: qsTr("تم إيقاف حفظ سجل الحافظة من الإعدادات")
                    font.pixelSize: 11
                    color: Qt.alpha(Theme.m3_error, 0.8)
                    Layout.fillWidth: true
                }
            }
        }

        // ═══════════════════════════════════════════════
        //  2. شريط البحث
        // ═══════════════════════════════════════════════
        Rectangle {
            Layout.fillWidth: true
            height: 38
            radius: 14
            opacity: SettingsManager.clipboardHistory ? 1.0 : 0.38
            color: Qt.alpha(Theme.m3_onSurface, 0.06)
            border.color: searchField.activeFocus ? Qt.alpha(Theme.m3_primary, 0.6) : "transparent"
            border.width: 1
            Behavior on border.color { ColorAnimation { duration: 180 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 8

                MaterialSymbol {
                    icon: "search"
                    size: 20
                    filled: searchField.activeFocus
                    color: searchField.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.4)
                }

                TextInput {
                    id: searchField
                    Layout.fillWidth: true
                    font.pixelSize: 12
                    color: Theme.m3_onSurface
                    clip: true
                    enabled: SettingsManager.clipboardHistory
                    onTextChanged: managerRoot.searchText = text
                    Keys.onEscapePressed: {
                        if (text !== "") text = ""
                        else managerRoot.forceActiveFocus()
                    }

                    Text {
                        anchors.fill: parent
                        text: qsTr("ابحث في الحافظة... (Ctrl+F)")
                        font.pixelSize: 12
                        color: Qt.alpha(Theme.m3_onSurface, 0.3)
                        visible: searchField.text === ""
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                M3Button {
                    width: 24
                    height: 24
                    shape: "round"
                    variant: "ghost"
                    icon: "close"
                    iconSize: 13
                    visible: searchField.text !== ""
                    opacity: visible ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    onClicked: searchField.text = ""
                }
            }
        }

        // ═══════════════════════════════════════════════
        //  3. فلاتر التصنيف
        // ═══════════════════════════════════════════════
        VerticalOptions {
            id: filterOptions
            Layout.fillWidth: true
            visible: SettingsManager.clipboardHistory
            pillHeight: 32
            options: [qsTr("الكل"), qsTr("مثبّت"), qsTr("نصوص"), qsTr("أكواد"), qsTr("روابط"), qsTr("ألوان"), qsTr("صور")]
            badges: [
                ClipboardService.count,
                ClipboardService.pinnedCount,
                0,
                ClipboardService.codesCount,
                ClipboardService.linksCount,
                ClipboardService.colorsCount,
                ClipboardService.imagesCount
            ]
            values: ["all", "pinned", "text", "code", "link", "color", "image"]
            icons: ["apps", "keep", "notes", "terminal", "link", "palette", "image"]
            current: managerRoot.activeCategory
            onPicked: function(v) { managerRoot.activeCategory = v }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.alpha(Theme.m3_onSurface, 0.08)
        }

        // ═══════════════════════════════════════════════
        //  4. قائمة العناصر (SegmentedList - M3 Expressive)
        // ═══════════════════════════════════════════════
        SegmentedList {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true

            model: managerRoot.activeCategory === "pinned"
                   ? ClipboardService.pinnedModel
                   : ClipboardService.model

            dynamicHeight: true
            interactive: SettingsManager.clipboardHistory
            outerRadius: 14
            innerRadius: 4
            hoverInner: 10
            spacing: 4
            currentIndex: -1

            isSelectedFn: function(item, idx) {
                return (managerRoot.copiedFeedbackId === (item.clipId ?? "") && (item.clipId ?? "") !== "")
            }

            customColorFn: function(item, idx, hovered) {
                const isPinnedItem = !!(item.pinned)
                if (listView.currentIndex === idx)
                    return Qt.alpha(Theme.m3_primaryContainer, 0.42)
                if (hovered)
                    return Theme.m3_surfaceContainerHighest
                if (isPinnedItem)
                    return Qt.alpha(Theme.m3_secondaryContainer, 0.45)
                return Theme.m3_surfaceContainerHigh
            }

            customBorderFn: function(item, idx, hovered) {
                const isPinnedItem = !!(item.pinned)
                if (listView.currentIndex === idx)
                    return Qt.alpha(Theme.m3_primary, 0.65)
                if (hovered)
                    return Qt.alpha(Theme.m3_primary, 0.35)
                if (isPinnedItem)
                    return Qt.alpha(Theme.m3_secondary, 0.35)
                return Qt.alpha(Theme.m3_outlineVariant, 0.22)
            }

            onItemClicked: function(index, itemData) {
                listView.currentIndex = index
                managerRoot.triggerPrimaryAction(itemData)
            }

            Item {
                anchors.centerIn: parent
                visible: managerRoot.activeCategory === "pinned"
                         ? ClipboardService.pinnedCount === 0
                         : ClipboardService.count === 0
                width: emptyCol.implicitWidth
                height: emptyCol.implicitHeight

                ColumnLayout {
                    id: emptyCol
                    anchors.centerIn: parent
                    spacing: 10

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 56; height: 56; radius: 18
                        color: Qt.alpha(Theme.m3_primary, 0.07)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: managerRoot.activeCategory === "pinned" ? "keep" : "content_paste"
                            size: 28
                            color: Qt.alpha(Theme.m3_primary, 0.3)
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: !SettingsManager.clipboardHistory
                              ? qsTr("سجل الحافظة معطّل")
                              : (managerRoot.activeCategory === "pinned"
                                 ? qsTr("لا توجد عناصر مثبّتة")
                                 : qsTr("الحافظة فارغة"))
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Qt.alpha(Theme.m3_onSurface, 0.4)
                    }
                }
            }

            itemContent: Item {
                id: clipItem
                property var itemData: ({})
                property int itemIndex: 0
                property bool isSelected: false
                property bool isHovered: false

                property bool expanded: false
                readonly property string itemType: itemData.contentType ?? (itemData.isImage ? "image" : "text")
                readonly property bool isPinnedItem: !!(itemData.pinned)
                readonly property bool isMatched: managerRoot.matchesFilter(
                                                      !!itemData.isImage,
                                                      itemData.content ?? "",
                                                      itemType,
                                                      isPinnedItem)
                readonly property bool justCopied: isSelected
                readonly property bool hovered: isHovered
                                                || ocrImgBtn.hovered
                                                || editImgBtn.hovered
                                                || pinImgBtn.hovered
                                                || delImgBtn.hovered
                                                || openLinkBtn.hovered
                                                || expandBtn.hovered
                                                || pinTxtBtn.hovered
                                                || delTxtBtn.hovered

                visible: isMatched
                implicitHeight: !isMatched
                                ? 0
                                : (itemData.isImage
                                   ? 140
                                   : (expanded
                                      ? Math.min(220, Math.max(66, fullTextMeasure.implicitHeight + 38))
                                      : (itemType === "code" ? 68 : 54)))

                TapHandler {
                    acceptedButtons: Qt.RightButton
                    enabled: SettingsManager.clipboardHistory && !(clipItem.itemData.isImage)
                    onTapped: clipItem.expanded = !clipItem.expanded
                }

                // ── عرض الصورة ──
                Item {
                    anchors.fill: parent
                    anchors.margins: 8
                    visible: !!(clipItem.itemData.isImage) && clipItem.height > 10

                    Rectangle {
                        anchors.centerIn: parent
                        visible: (clipItem.itemData.imgPath ?? "") === ""
                        width: 40; height: 40; radius: 12
                        color: Qt.alpha(Theme.m3_primary, 0.08)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "image"
                            size: 24
                            color: Qt.alpha(Theme.m3_primary, 0.35)
                            RotationAnimation on rotation {
                                running: (clipItem.itemData.imgPath ?? "") === ""
                                from: 0; to: 360; duration: 1200
                                loops: Animation.Infinite
                                easing.type: Easing.Linear
                            }
                        }
                    }

                    Image {
                        anchors.fill: parent
                        source: (clipItem.itemData.imgPath ?? "") !== "" ? ("file://" + clipItem.itemData.imgPath) : ""
                        visible: (clipItem.itemData.imgPath ?? "") !== ""
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        cache: false
                    }

                    Rectangle {
                        anchors.top: parent.top; anchors.left: parent.left
                        anchors.topMargin: 4; anchors.leftMargin: 4
                        width: imgBadgeRow.implicitWidth + 14
                        height: 20; radius: 10
                        color: clipItem.justCopied ? Theme.m3_primary : Qt.alpha(Theme.m3_primaryContainer, 0.92)

                        Row {
                            id: imgBadgeRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: clipItem.justCopied ? "check" : "image"
                                size: 12
                                color: clipItem.justCopied ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: clipItem.justCopied ? qsTr("تم النسخ") : qsTr("صورة")
                                font.pixelSize: 9; font.weight: Font.Bold
                                color: clipItem.justCopied ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top; anchors.right: parent.right
                        anchors.topMargin: 4; anchors.rightMargin: 4
                        height: 28; width: imgActRow.implicitWidth + 8
                        radius: 10
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.92)
                        visible: clipItem.hovered || clipItem.isPinnedItem

                        RowLayout {
                            id: imgActRow
                            anchors.centerIn: parent
                            spacing: 2

                            M3Button {
                                id: ocrImgBtn
                                width: 26; height: 26
                                shape: "square"; variant: "ghost"
                                icon: "document_scanner"; iconSize: 15
                                restFgOverride: Theme.m3_primary
                                onClicked: ClipboardService.ocrImage(clipItem.itemData.imgPath)
                            }

                            M3Button {
                                id: editImgBtn
                                width: 26; height: 26
                                shape: "square"; variant: "ghost"
                                icon: "edit"; iconSize: 15
                                onClicked: ClipboardService.editImage(clipItem.itemData.imgPath)
                            }

                            M3Button {
                                id: pinImgBtn
                                width: 26; height: 26
                                shape: "square"; variant: "ghost"
                                icon: "keep"; iconSize: 15
                                active: clipItem.isPinnedItem
                                filledIcon: clipItem.isPinnedItem
                                onClicked: ClipboardService.togglePin({
                                    clipId: clipItem.itemData.clipId,
                                    content: "",
                                    isImage: true,
                                    imgPath: clipItem.itemData.imgPath,
                                    contentType: "image"
                                })
                            }

                            M3Button {
                                id: delImgBtn
                                visible: managerRoot.activeCategory !== "pinned"
                                width: 26; height: 26
                                shape: "square"; variant: "subtleDanger"
                                restBgOverride: "transparent"
                                restFgOverride: Theme.m3_error
                                icon: "delete"; iconSize: 15
                                onClicked: ClipboardService.deleteItem(clipItem.itemData.clipId)
                            }
                        }
                    }
                }

                // ── عرض النص / الكود / الرابط / اللون ──
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 10
                    anchors.topMargin: 8; anchors.bottomMargin: 8
                    spacing: 10
                    visible: !(clipItem.itemData.isImage) && clipItem.height > 10

                    Rectangle {
                        Layout.preferredWidth: 32; Layout.preferredHeight: 32
                        Layout.alignment: clipItem.expanded ? Qt.AlignTop : Qt.AlignVCenter
                        radius: 10
                        color: clipItem.itemType === "color"
                               ? (clipItem.itemData.content ?? "").trim()
                               : (clipItem.justCopied ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.10))
                        border.color: clipItem.itemType === "color" ? Qt.alpha(Theme.m3_onSurface, 0.25) : "transparent"
                        border.width: clipItem.itemType === "color" ? 1.5 : 0

                        MaterialSymbol {
                            anchors.centerIn: parent
                            visible: clipItem.itemType !== "color" || clipItem.justCopied
                            icon: clipItem.justCopied ? "check"
                                : clipItem.itemType === "link"  ? "link"
                                : clipItem.itemType === "email" ? "mail"
                                : clipItem.itemType === "code"  ? "terminal"
                                : "content_paste"
                            size: 18
                            color: clipItem.justCopied ? Theme.m3_onPrimary : Theme.m3_primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 2

                        Text {
                            id: fullTextMeasure
                            text: clipItem.itemData.content ?? ""
                            Layout.fillWidth: true
                            color: clipItem.justCopied ? Theme.m3_primary : Theme.m3_onSurface
                            font.pixelSize: clipItem.itemType === "code" ? 11 : 12
                            font.family: clipItem.itemType === "code" ? "JetBrainsMono Nerd Font" : ""
                            font.weight: clipItem.justCopied ? Font.Bold : Font.Normal
                            elide: clipItem.expanded ? Text.ElideNone : Text.ElideRight
                            wrapMode: clipItem.expanded ? Text.WrapAnywhere : Text.NoWrap
                            maximumLineCount: clipItem.expanded ? 12 : (clipItem.itemType === "code" ? 2 : 1)
                        }

                        Text {
                            text: clipItem.justCopied
                                  ? qsTr("تم النسخ إلى الحافظة")
                                  : (clipItem.itemType === "code"  ? qsTr("كود · %1 حرف").arg((clipItem.itemData.content ?? "").length)
                                   : clipItem.itemType === "color" ? qsTr("لون · %1").arg((clipItem.itemData.content ?? "").trim())
                                   : clipItem.itemType === "link"  ? qsTr("رابط")
                                   : qsTr("%1 حرف").arg((clipItem.itemData.content ?? "").length))
                            font.pixelSize: 9
                            color: clipItem.justCopied ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.45)
                        }
                    }

                    RowLayout {
                        Layout.alignment: clipItem.expanded ? Qt.AlignTop : Qt.AlignVCenter
                        spacing: 2
                        opacity: (clipItem.hovered || clipItem.isPinnedItem || clipItem.expanded) ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140 } }

                        M3Button {
                            id: openLinkBtn
                            visible: clipItem.itemType === "link" || clipItem.itemType === "email"
                            width: 26; height: 26
                            shape: "square"; variant: "ghost"
                            icon: "open_in_new"; iconSize: 15
                            restFgOverride: Theme.m3_primary
                            onClicked: ClipboardService.openLink(clipItem.itemData.content)
                        }

                        M3Button {
                            id: expandBtn
                            visible: (clipItem.itemData.content ?? "").length > 45 || (clipItem.itemData.content ?? "").includes("\n")
                            width: 26; height: 26
                            shape: "square"; variant: "ghost"
                            icon: clipItem.expanded ? "expand_less" : "expand_more"
                            iconSize: 16
                            onClicked: clipItem.expanded = !clipItem.expanded
                        }

                        M3Button {
                            id: pinTxtBtn
                            width: 26; height: 26
                            shape: "square"; variant: "ghost"
                            icon: "keep"; iconSize: 15
                            active: clipItem.isPinnedItem
                            filledIcon: clipItem.isPinnedItem
                            onClicked: ClipboardService.togglePin({
                                clipId: clipItem.itemData.clipId,
                                content: clipItem.itemData.content,
                                isImage: false,
                                imgPath: "",
                                contentType: clipItem.itemType
                            })
                        }

                        M3Button {
                            id: delTxtBtn
                            visible: managerRoot.activeCategory !== "pinned"
                            width: 26; height: 26
                            shape: "square"; variant: "subtleDanger"
                            restBgOverride: "transparent"
                            restFgOverride: Theme.m3_error
                            icon: "delete"; iconSize: 15
                            onClicked: ClipboardService.deleteItem(clipItem.itemData.clipId)
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.alpha(Theme.m3_onSurface, 0.08)
            visible: ClipboardService.count > 0 && managerRoot.activeCategory !== "pinned"
        }

        // ═══════════════════════════════════════════════
        //  5. زر مسح الكل
        // ═══════════════════════════════════════════════
        M3Button {
            Layout.fillWidth: true
            size: "s"
            shape: "square"
            variant: "danger"
            visible: ClipboardService.count > 0 && managerRoot.activeCategory !== "pinned"
            icon: "delete_sweep"
            iconSize: 20
            label: ClipboardService.pinnedCount > 0
                   ? qsTr("مسح غير المثبّت")
                   : qsTr("مسح السجل بالكامل")
            onClicked: ClipboardService.wipe()
        }
    }
}