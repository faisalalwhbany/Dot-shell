// DefaultAppsTab.qml — M3 Expressive: تحديد التطبيقات الافتراضية للنظام
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.components.Settings
import qs.modules

Item {
    id: root

    // ── تعريف فئات التطبيقات الافتراضية ──
    readonly property var defaultCategories: [
        {
            id: "browser", label: "متصفح الويب", icon: "language",
            mime: "x-scheme-handler/http",
            extraMimes: ["x-scheme-handler/https", "text/html"],
            settingsKey: "default-web-browser"
        },
        {
            id: "filemanager", label: "مدير الملفات", icon: "folder",
            mime: "inode/directory", extraMimes: []
        },
        {
            id: "terminal", label: "الطرفية", icon: "terminal",
            mime: "x-scheme-handler/terminal", extraMimes: []
        },
        {
            id: "texteditor", label: "محرر النصوص", icon: "edit_note",
            mime: "text/plain", extraMimes: []
        },
        {
            id: "imageviewer", label: "عارض الصور", icon: "image",
            mime: "image/png", extraMimes: ["image/jpeg", "image/gif", "image/webp"]
        },
        {
            id: "videoplayer", label: "مشغل الفيديو", icon: "movie",
            mime: "video/mp4", extraMimes: ["video/x-matroska", "video/webm"]
        },
        {
            id: "musicplayer", label: "مشغل الموسيقى", icon: "music_note",
            mime: "audio/mpeg", extraMimes: ["audio/flac", "audio/ogg", "audio/x-wav"]
        },
        {
            id: "archiver", label: "مدير الأرشيف", icon: "folder_zip",
            mime: "application/zip", extraMimes: ["application/x-tar", "application/x-7z-compressed", "application/x-rar"]
        },
        {
            id: "pdfviewer", label: "عارض PDF", icon: "picture_as_pdf",
            mime: "application/pdf", extraMimes: []
        },
        {
            id: "email", label: "البريد الإلكتروني", icon: "mail",
            mime: "x-scheme-handler/mailto", extraMimes: []
        }
    ]

    // ── الحالة: المعرّف الحالي للتطبيق الافتراضي بكل فئة ──
    property var currentDefaults: ({})   // { categoryId: "app.desktop" }
    property bool loading: true

    // ── شِيت اختيار التطبيق ──
    property bool   pickerOpen:    false
    property var    pickerCategory: null
    property string pickerSearch:  ""

    function appsForCategory(cat) {
        if (!cat) return []
        const all = DesktopEntries.applications.values
        return all.filter(a => !a.noDisplay)
    }

    function resolveAppName(desktopId) {
        if (!desktopId || desktopId === "") return "غير محدد"
        const all = DesktopEntries.applications.values
        for (const a of all) {
            if (a.id === desktopId || a.id === desktopId.replace(".desktop", ""))
                return a.name
        }
        return desktopId.replace(".desktop", "")
    }

    function resolveAppIcon(desktopId) {
        if (!desktopId || desktopId === "") return "application-x-executable"
        const all = DesktopEntries.applications.values
        for (const a of all) {
            if (a.id === desktopId || a.id === desktopId.replace(".desktop", ""))
                return a.icon
        }
        return "application-x-executable"
    }

    // ══════════════════════════════════════════════════════
    // Process: قراءة جميع الإعدادات الحالية دفعة واحدة
    // ══════════════════════════════════════════════════════
    function refreshAll() {
        root.loading = true
        let script = ""
        for (const cat of root.defaultCategories) {
            if (cat.settingsKey) {
                script += "echo \"" + cat.id + ":$(xdg-settings get " + cat.settingsKey + " 2>/dev/null)\"; "
            } else {
                script += "echo \"" + cat.id + ":$(xdg-mime query default '" + cat.mime + "' 2>/dev/null)\"; "
            }
        }
        refreshProc.command = ["/bin/sh", "-c", script]
        refreshProc.running = false
        refreshTimer.start()
    }

    Timer { id: refreshTimer; interval: 30; repeat: false; onTriggered: refreshProc.running = true }
    Component.onCompleted: refreshAll()

    Process {
        id: refreshProc
        stdout: StdioCollector {
            onStreamFinished: {
                const result = {}
                for (const line of this.text.trim().split("\n")) {
                    const idx = line.indexOf(":")
                    if (idx === -1) continue
                    const key = line.substring(0, idx).trim()
                    const val = line.substring(idx + 1).trim()
                    result[key] = val
                }
                root.currentDefaults = result
                root.loading = false
            }
        }
        onExited: root.loading = false
    }

    // ══════════════════════════════════════════════════════
    // Process: تطبيق الاختيار الجديد
    // ══════════════════════════════════════════════════════
    property string applyingCategory: ""

    function applyDefault(cat, desktopId) {
        let id = desktopId
        if (!id.endsWith(".desktop")) id = id + ".desktop"

        root.applyingCategory = cat.id
        let script = ""
        if (cat.settingsKey) {
            script += "xdg-settings set " + cat.settingsKey + " '" + id + "' 2>/dev/null; "
        }
        const mimes = [cat.mime].concat(cat.extraMimes || [])
        for (const m of mimes) {
            script += "xdg-mime default '" + id + "' '" + m + "' 2>&1; "
        }
        script += "sleep 0.15"
        applyProc.command = ["/bin/sh", "-c", script]
        applyProc.running = false
        applyTimer.start()
    }

    Timer { id: applyTimer; interval: 30; repeat: false; onTriggered: applyProc.running = true }

    Process {
        id: applyProc
        stdout: StdioCollector { id: applyOut }
        stderr: StdioCollector { id: applyErr }
        onExited: exitCode => {
            root.applyingCategory = ""
            root.refreshAll()
            const errText = (applyErr.text || "").trim()
            if (exitCode === 0 && errText === "") {
                root.showSnack("تم تعيين التطبيق الافتراضي بنجاح")
            } else {
                root.showSnack("تعذّر التطبيق: تحقق من توفر xdg-utils")
            }
        }
    }

    // ── Snackbar ──
    property bool   snackbarVisible: false
    property string snackbarText: ""
    Timer { id: snackbarTimer; interval: 2200; repeat: false; onTriggered: root.snackbarVisible = false }
    function showSnack(msg) {
        root.snackbarText = msg
        root.snackbarVisible = true
        snackbarTimer.restart()
    }

    // ══════════════════════════════════════════════════════
    // التخطيط الرئيسي
    // ══════════════════════════════════════════════════════
    ColumnLayout {
        anchors.fill: parent
        spacing: 8
        clip: true

        // ── بطاقة العنوان ──
        ContentCard {
            cardTitle: ""
            Layout.fillWidth: true

            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                LayoutMirroring.enabled: false
                LayoutMirroring.childrenInherit: true

                Rectangle {
                    Layout.preferredWidth: 54; Layout.preferredHeight: 54
                    Layout.alignment: Qt.AlignVCenter
                    radius: 18
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.85)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "app_registration"
                        size: 26
                        filled: true
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        text: "التطبيقات الافتراضية"
                        font.pixelSize: 17; font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        text: "اختر التطبيق المسؤول عن فتح كل نوع من الملفات والروابط"
                        font.pixelSize: 12; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.75)
                        wrapMode: Text.WordWrap
                    }
                }

                Rectangle {
                    id: refreshBtn
                    Layout.preferredWidth: 44; Layout.preferredHeight: 44
                    Layout.alignment: Qt.AlignVCenter
                    radius: 22
                    color: refreshM.containsMouse ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.14)
                    Behavior on color { ColorAnimation { duration: 180 } }
                    scale: refreshM.pressed ? 0.88 : 1.0
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on rotation {
                        enabled: !root.loading
                        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                    }
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "refresh"
                        size: 19
                        color: refreshM.containsMouse ? Theme.m3_onPrimary : Theme.m3_primary
                    }
                    RotationAnimator {
                        id: refreshSpin
                        target: refreshBtn; running: root.loading
                        loops: Animation.Infinite; from: 0; to: 360; duration: 900
                        onRunningChanged: if (!running) refreshBtn.rotation = 0
                    }
                    MouseArea {
                        id: refreshM; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refreshAll()
                    }
                }
            }
        }

        // ── بطاقة قائمة الفئات باستخدام SegmentedList ──
        ContentCard {
            cardTitle: "الفئات"
            cardIcon: "category"
            Layout.fillWidth: true
            fillContent: true
            Layout.bottomMargin: 12

            SegmentedList {
                id: catList
                Layout.fillWidth: true
                Layout.fillHeight: true
                itemHeight: 78
                model: root.defaultCategories

                onItemClicked: function(index, itemData) {
                    if (root.applyingCategory !== itemData.id) {
                        root.pickerCategory = itemData
                        root.pickerSearch   = ""
                        searchPickerFld.text = ""
                        root.pickerOpen     = true
                    }
                }

                itemContent: Component {
                    RowLayout {
                        id: rowLayout
                        property var  itemData
                        property int  itemIndex
                        property bool isSelected

                        readonly property string currentId: itemData ? (root.currentDefaults[itemData.id] || "") : ""
                        readonly property bool   isBusy:    itemData ? (root.applyingCategory === itemData.id) : false

                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                        spacing: 14
                        LayoutMirroring.enabled: false
                        LayoutMirroring.childrenInherit: true

                        // أيقونة الفئة
                        Rectangle {
                            Layout.preferredWidth: 48; Layout.preferredHeight: 48
                            Layout.alignment: Qt.AlignVCenter
                            radius: 16
                            color: Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: rowLayout.itemData ? rowLayout.itemData.icon : "apps"
                                size: 22
                                filled: true
                                color: Theme.m3_onSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 4

                            Text {
                                Layout.fillWidth: true
                                text: rowLayout.itemData ? rowLayout.itemData.label : ""
                                font.pixelSize: 14; font.weight: Font.Bold
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignRight
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Image {
                                    visible: rowLayout.currentId !== "" && !root.loading
                                    Layout.preferredWidth: 25
                                    Layout.preferredHeight: 25
                                    sourceSize.width: 32
                                    sourceSize.height: 32
                                    source: Quickshell.iconPath(root.resolveAppIcon(rowLayout.currentId), "application-x-executable")
                                    fillMode: Image.PreserveAspectFit; smooth: true; asynchronous: true
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.loading ? "جارٍ التحميل..."
                                        : (rowLayout.currentId !== "" ? root.resolveAppName(rowLayout.currentId) : "غير محدد")
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                    color: rowLayout.currentId !== "" ? Qt.alpha(Theme.m3_onSurfaceVariant, 0.85) : Qt.alpha(Theme.m3_error, 0.85)
                                }
                            }
                        }

                        // زر التغيير
                        Rectangle {
                            Layout.preferredWidth: 96; Layout.preferredHeight: 38
                            Layout.alignment: Qt.AlignVCenter
                            radius: 19
                            color: changeM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            Behavior on color { ColorAnimation { duration: 160 } }
                            scale: changeM.pressed ? 0.92 : 1.0
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            opacity: rowLayout.isBusy ? 0.5 : 1.0

                            RowLayout {
                                anchors.centerIn: parent; spacing: 5
                                visible: !rowLayout.isBusy
                                MaterialSymbol {
                                    icon: "edit"
                                    size: 14
                                    color: changeM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                                Text {
                                    text: "تغيير"
                                    font.pixelSize: 12; font.weight: Font.DemiBold
                                    color: changeM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                            }
                            MaterialSymbol {
                                anchors.centerIn: parent; visible: rowLayout.isBusy
                                icon: "sync"
                                size: 16
                                color: Theme.m3_onPrimaryContainer
                                RotationAnimator on rotation { running: rowLayout.isBusy; loops: Animation.Infinite; from: 0; to: 360; duration: 800 }
                            }

                            MouseArea {
                                id: changeM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: !rowLayout.isBusy
                                onClicked: {
                                    root.pickerCategory = rowLayout.itemData
                                    root.pickerSearch   = ""
                                    searchPickerFld.text = ""
                                    root.pickerOpen     = true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // شِيت اختيار التطبيق — Full Screen مع ارتداد مطاطي
    // ══════════════════════════════════════════════════════
    Rectangle {
        id: pickerPage
        anchors.fill: parent
        z: 99
        color: Theme.m3_surface
        visible: opacity > 0.01
        opacity: root.pickerOpen ? 1 : 0
        scale:   root.pickerOpen ? 1.0 : 0.85
        radius: 16
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        states: [
            State { name: "open";   when: root.pickerOpen;  PropertyChanges { target: pickerPage; scale: 1.0 } },
            State { name: "closed"; when: !root.pickerOpen; PropertyChanges { target: pickerPage; scale: 0.9 } }
        ]
        transitions: [
            Transition {
                from: "closed"; to: "open"
                NumberAnimation {
                    target: pickerPage; property: "scale"; duration: 450
                    easing.type: Easing.OutBack; easing.overshoot: 1.2
                }
            },
            Transition {
                from: "open"; to: "closed"
                NumberAnimation {
                    target: pickerPage; property: "scale"; duration: 250
                    easing.type: Easing.InCubic
                }
            }
        ]

        Keys.onEscapePressed: root.pickerOpen = false
        focus: root.pickerOpen

        layer.enabled: root.pickerOpen
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.32)
            shadowBlur: 1.2
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── شريط علوي مع زر رجوع ──
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                Layout.leftMargin: 12; Layout.rightMargin: 12; Layout.topMargin: 8
                spacing: 12

                Rectangle {
                    width: 44; height: 44; radius: 22
                    color: backM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    scale: backM.pressed ? 0.85 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "arrow_back"
                        size: 20
                        color: Theme.m3_onSurface
                    }
                    MouseArea {
                        id: backM; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickerOpen = false
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Text {
                        text: root.pickerCategory ? ("اختر تطبيق: " + root.pickerCategory.label) : ""
                        font.pixelSize: 17; font.weight: Font.Bold; color: Theme.m3_onSurface
                        elide: Text.ElideRight
                    }
                }
            }

            // ── حقل البحث ──
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 4
                height: 48; radius: 16
                color: searchPickerFld.activeFocus ? Theme.m3_surface : Theme.m3_surfaceContainerHigh
                border.color: searchPickerFld.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                border.width: searchPickerFld.activeFocus ? 2 : 1
                Behavior on color        { ColorAnimation { duration: 200 } }
                Behavior on border.color { ColorAnimation { duration: 200 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 10
                    spacing: 10
                    MaterialSymbol {
                        icon: "search"
                        size: 18
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.7)
                    }
                    TextInput {
                        id: searchPickerFld
                        Layout.fillWidth: true
                        onTextChanged: root.pickerSearch = text
                        font.pixelSize: 14; color: Theme.m3_onSurface
                        clip: true; verticalAlignment: TextInput.AlignVCenter
                        Text {
                            anchors.fill: parent
                            text: "ابحث عن تطبيق..."
                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.5)
                            visible: !searchPickerFld.text && !searchPickerFld.activeFocus
                            font: searchPickerFld.font
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            // ── قائمة التطبيقات باستخدام SegmentedList ──
            SegmentedList {
                id: pickerList
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.margins: 16
                itemHeight: 64
                selectedBorder: Qt.alpha(Theme.m3_primary, 0.45)

                model: {
                    if (!root.pickerCategory) return []
                    const apps = root.appsForCategory(root.pickerCategory)
                    const q = root.pickerSearch.trim().toLowerCase()
                    if (q === "") return apps
                    return apps.filter(a => a.name.toLowerCase().includes(q))
                }

                isSelectedFn: function(item, idx) {
                    if (!root.pickerCategory || !item) return false
                    const cur = root.currentDefaults[root.pickerCategory.id]
                    return cur === item.id || cur === item.id + ".desktop"
                }

                onItemClicked: function(index, itemData) {
                    if (root.pickerCategory)
                        root.applyDefault(root.pickerCategory, itemData.id)
                    root.pickerOpen = false
                }

                itemContent: Component {
                    RowLayout {
                        id: pickRowLayout
                        property var  itemData
                        property int  itemIndex
                        property bool isSelected

                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                        spacing: 12
                        LayoutMirroring.enabled: false
                        LayoutMirroring.childrenInherit: true

                        Rectangle {
                            Layout.preferredWidth: 44; Layout.preferredHeight: 44
                            Layout.alignment: Qt.AlignVCenter
                            radius: 14
                            color: Qt.alpha(Theme.m3_secondaryContainer, 0.8)
                            clip: true
                            Image {
                                anchors.centerIn: parent
                                width: 28; height: 28
                                sourceSize.width: 56
                                sourceSize.height: 56
                                source: pickRowLayout.itemData ? Quickshell.iconPath(pickRowLayout.itemData.icon, "application-x-executable") : ""
                                fillMode: Image.PreserveAspectFit; smooth: true; asynchronous: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 3
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideRight
                                text: pickRowLayout.itemData ? pickRowLayout.itemData.name : ""
                                font.pixelSize: 14; font.weight: Font.DemiBold
                                color: pickRowLayout.isSelected ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignRight
                                text: pickRowLayout.itemData ? (pickRowLayout.itemData.genericName || pickRowLayout.itemData.comment || "") : ""
                                font.pixelSize: 11
                                color: pickRowLayout.isSelected ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.8) : Qt.alpha(Theme.m3_onSurfaceVariant, 0.75)
                                visible: text !== ""; elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 28; Layout.preferredHeight: 28
                            Layout.alignment: Qt.AlignVCenter
                            radius: 14
                            visible: pickRowLayout.isSelected
                            color: Theme.m3_primary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "check"
                                size: 15
                                iconWeight: 700
                                color: Theme.m3_onPrimary
                            }
                        }
                    }
                }

                // ── حالة فارغة ──
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 10
                    visible: pickerList.count === 0
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        icon: "search_off"
                        size: 32
                        color: Qt.alpha(Theme.m3_onSurface, 0.25)
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "لا توجد نتائج"
                        font.pixelSize: 13; color: Qt.alpha(Theme.m3_onSurface, 0.4)
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════
    // Snackbar
    // ══════════════════════════════════════════════════════
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 28
        width: snackRow.implicitWidth + 36; height: 46; radius: 23
        color: Theme.m3_inverseSurface; z: 9999
        opacity: root.snackbarVisible ? 1.0 : 0.0
        transform: Translate { y: root.snackbarVisible ? 0 : 16 }
        Behavior on opacity   { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
        Behavior on transform { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
        layer.enabled: root.snackbarVisible
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0,0,0,0.3); shadowBlur: 0.8; shadowVerticalOffset: 4 }
        RowLayout {
            id: snackRow
            anchors.centerIn: parent; spacing: 8
            MaterialSymbol {
                icon: "check_circle"
                size: 16
                filled: true
                color: Theme.m3_inverseOnSurface
            }
            Text { id: snackLabel; text: root.snackbarText; font.pixelSize: 13; color: Theme.m3_inverseOnSurface }
        }
    }
}