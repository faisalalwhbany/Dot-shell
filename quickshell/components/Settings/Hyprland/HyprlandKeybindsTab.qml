// components/Settings/Hyprland/HyprlandKeybindsTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

Item {
    id: tabRoot
    property var controller
    Layout.fillWidth: true
    Layout.fillHeight: true

    property var bindList: []
    property string searchQuery: ""

    property var selectedMods: ["SUPER"]
    property var selectedExtraFlags: []

    property bool formMouse: false
    property bool formLocked: false
    property bool formRepeating: false
    property string newPresetCurrent: presetOptions[0]

    property int editingIndex: -1
    property var editingOriginalBind: null
    readonly property bool isEditing: editingIndex !== -1

    property bool capturingKey: false

    readonly property int enabledCount: bindList.filter(function(b) { return b.enabled !== false }).length

    readonly property var modOptions: ["SUPER", "ALT", "SHIFT", "CTRL"]

    readonly property var extraFlagOptions: [
        { key: "release", label: "release — عند التحرير" },
        { key: "click", label: "click — نقرة (ضمن drag_threshold)" },
        { key: "drag", label: "drag — سحب (خارج drag_threshold)" },
        { key: "long_press", label: "long_press — ضغطة طويلة" },
        { key: "non_consuming", label: "non_consuming — تمرير للنافذة أيضاً" },
        { key: "transparent", label: "transparent — لا يُحجَب بربط آخر" },
        { key: "ignore_mods", label: "ignore_mods — تجاهل المُعدِّلات" },
        { key: "dont_inhibit", label: "dont_inhibit — تجاوز تثبيط التطبيق" },
        { key: "submap_universal", label: "submap_universal — فعّال في كل submap" }
    ]

    readonly property var presetOptions: [
        "تنفيذ أمر (exec_cmd)",
        "إغلاق النافذة بلطف (window.close)",
        "إنهاء قسري SIGKILL (window.kill)",
        "تبديل تعويم (window.float toggle)",
        "شبه نافذة (window.pseudo)",
        "تبديل التقسيم (layout togglesplit)",
        "تبديل ملء الشاشة (window.fullscreen)",
        "توسيط النافذة (window.center)",
        "نقل التركيز باتجاه (focus direction l/r/u/d)",
        "الانتقال لمساحة عمل (focus workspace)",
        "نقل النافذة لمساحة عمل (window.move workspace)",
        "تبديل مساحة خاصة (workspace.toggle_special)",
        "نقل لمساحة خاصة (window.move special)",
        "مساحة العمل التالية بالتمرير (focus e+1)",
        "مساحة العمل السابقة بالتمرير (focus e-1)",
        "سحب النافذة بالماوس (window.drag)",
        "تحجيم النافذة بالماوس (window.resize)",
        "تدوير النوافذ (window.cycle_next)",
        "إحضار للأعلى (window.alter_zorder top)",
        "تبديل مجموعة تبويب (group.toggle)",
        "الخروج من Hyprland (exit)",
        "مخصص (فارغ)"
    ]
    readonly property var presetExprs: [
        'hl.dsp.exec_cmd("")',
        'hl.dsp.window.close()',
        'hl.dsp.window.kill()',
        'hl.dsp.window.float({ action = "toggle" })',
        'hl.dsp.window.pseudo()',
        'hl.dsp.layout("togglesplit")',
        'hl.dsp.window.fullscreen({ mode = "fullscreen" })',
        'hl.dsp.window.center()',
        'hl.dsp.focus({ direction = "l" })',
        'hl.dsp.focus({ workspace = 1 })',
        'hl.dsp.window.move({ workspace = 1 })',
        'hl.dsp.workspace.toggle_special("magic")',
        'hl.dsp.window.move({ workspace = "special:magic" })',
        'hl.dsp.focus({ workspace = "e+1" })',
        'hl.dsp.focus({ workspace = "e-1" })',
        'hl.dsp.window.drag()',
        'hl.dsp.window.resize()',
        'hl.dsp.window.cycle_next()',
        'hl.dsp.window.alter_zorder({ mode = "top" })',
        'hl.dsp.group.toggle()',
        'hl.dsp.exit()',
        ''
    ]

    function loadBinds() {
        try {
            var parsed = JSON.parse(HyprlandConfig.hyprKeybindsJson)
            tabRoot.bindList = Array.isArray(parsed) ? parsed : []
        } catch (e) {
            console.warn("[HyprlandKeybindsTab] فشل تحليل hyprKeybindsJson:", e)
            tabRoot.bindList = []
        }
    }

    function saveBinds() {
        HyprlandConfig.hyprKeybindsJson = JSON.stringify(tabRoot.bindList)
    }

    function commitBindList(arr) {
        tabRoot.bindList = arr
        tabRoot.saveBinds()
    }

    function bindMatchId(b) {
        return "bind::" + b.keySpec
    }

    function applyBind(b) {
        tabRoot.controller.hypr("bind", JSON.stringify(b))
    }

    function removeBindLine(b) {
        if (tabRoot.controller && tabRoot.controller.hyprReset)
            tabRoot.controller.hyprReset(tabRoot.bindMatchId(b))
    }

    function cloneBind(b, overrides) {
        var out = {
            keySpec: b.keySpec,
            dispatcherExpr: b.dispatcherExpr,
            description: b.description || "",
            mouse: !!b.mouse,
            locked: !!b.locked,
            repeating: !!b.repeating,
            extraFlags: (b.extraFlags || []).slice(),
            enabled: b.enabled !== false
        }
        if (overrides) {
            for (var k in overrides) out[k] = overrides[k]
        }
        return out
    }

    function applyAllBinds() {
        if (tabRoot.controller && tabRoot.controller.backupHyprlandSettings)
            tabRoot.controller.backupHyprlandSettings()
        for (var i = 0; i < tabRoot.bindList.length; i++) {
            var b = tabRoot.bindList[i]
            if (b.enabled === false) tabRoot.removeBindLine(b)
            else tabRoot.applyBind(b)
        }
        quickAddToast.show("تمت مزامنة جميع الاختصارات المفعّلة مع النظام")
    }

    function findKeySpecIndex(spec, ignoreIndex) {
        for (var i = 0; i < tabRoot.bindList.length; i++) {
            if (i === ignoreIndex) continue
            if (tabRoot.bindList[i].keySpec === spec) return i
        }
        return -1
    }

    function iconForExpr(expr) {
        if (!expr) return "keyboard"
        if (expr.indexOf("exec_cmd") !== -1) return "terminal"
        if (expr.indexOf("window.close") !== -1 || expr.indexOf("window.kill") !== -1) return "close"
        if (expr.indexOf("window.float") !== -1) return "picture_in_picture_alt"
        if (expr.indexOf("fullscreen") !== -1) return "fullscreen"
        if (expr.indexOf("drag") !== -1 || expr.indexOf("resize") !== -1 || expr.indexOf("mouse") !== -1) return "mouse"
        if (expr.indexOf("focus") !== -1) return "center_focus_strong"
        if (expr.indexOf("workspace") !== -1) return "workspaces"
        if (expr.indexOf("exit") !== -1) return "logout"
        if (expr.indexOf("group") !== -1) return "tab"
        return "keyboard"
    }

    function bindSummaryExpr(b) {
        var s = b.dispatcherExpr
        var opts = []
        if (b.mouse) opts.push("mouse")
        if (b.locked) opts.push("locked")
        if (b.repeating) opts.push("repeating")
        if (b.extraFlags && b.extraFlags.length) opts = opts.concat(b.extraFlags)
        if (b.description) opts.push('"' + b.description + '"')
        if (opts.length) s += "  [" + opts.join(", ") + "]"
        return s
    }

    function filterList(list, query) {
        if (!list.length) return []
        var paired = new Array(list.length)
        for (var i = 0; i < list.length; i++) paired[i] = { data: list[i], idx: i }
        if (!query) return paired
        var q = query.toLowerCase()
        var out = []
        for (var j = 0; j < paired.length; j++) {
            var b = paired[j].data
            if (b.keySpec.toLowerCase().indexOf(q) !== -1 ||
                b.dispatcherExpr.toLowerCase().indexOf(q) !== -1 ||
                (b.description || "").toLowerCase().indexOf(q) !== -1) {
                out.push(paired[j])
            }
        }
        return out
    }

    readonly property var filteredBindList: filterList(bindList, searchQuery)

    function flagsToLabels(flags) {
        return tabRoot.extraFlagOptions
            .filter(function(f) { return (flags || []).indexOf(f.key) !== -1 })
            .map(function(f) { return f.label })
    }

    function labelsToFlags(labels) {
        var out = []
        for (var i = 0; i < tabRoot.extraFlagOptions.length; i++) {
            if (labels.indexOf(tabRoot.extraFlagOptions[i].label) !== -1)
                out.push(tabRoot.extraFlagOptions[i].key)
        }
        return out
    }

    function toggleEnabled(origIndex) {
        var arr = tabRoot.bindList.slice()
        var cur = arr[origIndex]
        var nowEnabled = cur.enabled === false ? true : false
        var updated = tabRoot.cloneBind(cur, { enabled: nowEnabled })
        arr[origIndex] = updated
        tabRoot.commitBindList(arr)

        tabRoot.removeBindLine(cur)
        if (nowEnabled) tabRoot.applyBind(updated)

        quickAddToast.show(nowEnabled
            ? ("تم تفعيل الاختصار: " + updated.keySpec)
            : ("تم تعطيل الاختصار: " + updated.keySpec))
    }

    function clearForm() {
        tabRoot.selectedMods = ["SUPER"]
        newKey.text = ""
        newExpr.text = tabRoot.presetExprs[0]
        newDescription.text = ""
        tabRoot.formMouse = false
        tabRoot.formLocked = false
        tabRoot.formRepeating = false
        tabRoot.selectedExtraFlags = []
        tabRoot.newPresetCurrent = tabRoot.presetOptions[0]
        tabRoot.capturingKey = false
    }

    function startEdit(origIndex) {
        var b = tabRoot.bindList[origIndex]
        tabRoot.editingIndex = origIndex
        tabRoot.editingOriginalBind = JSON.parse(JSON.stringify(b))
        addEditCard.expanded = true

        var parts = b.keySpec.split(" + ")
        var key, mods
        if (parts.length > 1) {
            key = parts[parts.length - 1]
            mods = parts.slice(0, parts.length - 1).filter(function(m) { return tabRoot.modOptions.indexOf(m) !== -1 })
        } else {
            key = parts[0]
            mods = []
        }
        tabRoot.selectedMods = mods
        newKey.text = key
        newExpr.text = b.dispatcherExpr
        newDescription.text = b.description || ""
        tabRoot.formMouse = !!b.mouse
        tabRoot.formLocked = !!b.locked
        tabRoot.formRepeating = !!b.repeating
        tabRoot.selectedExtraFlags = tabRoot.flagsToLabels(b.extraFlags)
        tabRoot.newPresetCurrent = tabRoot.presetOptions[tabRoot.presetOptions.length - 1]

        quickAddToast.show("وضع التعديل مفعّل — عدّل الحقول أدناه ثم اضغط «حفظ التعديل»")
    }

    function cancelEdit() {
        tabRoot.editingIndex = -1
        tabRoot.editingOriginalBind = null
        clearForm()
    }

    function addBundle(bundle) {
        var arr = tabRoot.bindList.slice()
        var existing = {}
        for (var i = 0; i < arr.length; i++) existing[arr[i].keySpec] = true
        var added = 0
        bundle.forEach(function(b) {
            if (!existing[b.keySpec]) {
                arr.push(b)
                existing[b.keySpec] = true
                added++
            }
        })
        tabRoot.commitBindList(arr)
        return added
    }

    function addMediaKeysBundle() {
        var mk = function(key, expr, desc, repeating) {
            return { keySpec: key, dispatcherExpr: expr, description: desc, mouse: false, locked: true, repeating: !!repeating, extraFlags: [], enabled: true }
        }
        var bundle = [
            mk("XF86AudioRaiseVolume", 'hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")', "رفع الصوت", true),
            mk("XF86AudioLowerVolume", 'hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")', "خفض الصوت", true),
            mk("XF86AudioMute", 'hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")', "كتم الصوت", true),
            mk("XF86AudioMicMute", 'hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")', "كتم المايكروفون", true),
            mk("XF86MonBrightnessUp", 'hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+")', "رفع سطوع الشاشة", true),
            mk("XF86MonBrightnessDown", 'hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-")', "خفض سطوع الشاشة", true),
            mk("XF86AudioNext", 'hl.dsp.exec_cmd("playerctl next")', "المقطع التالي", false),
            mk("XF86AudioPrev", 'hl.dsp.exec_cmd("playerctl previous")', "المقطع السابق", false),
            mk("XF86AudioPlay", 'hl.dsp.exec_cmd("playerctl play-pause")', "تشغيل / إيقاف", false),
            mk("XF86AudioPause", 'hl.dsp.exec_cmd("playerctl play-pause")', "إيقاف مؤقت", false)
        ]
        var added = tabRoot.addBundle(bundle)
        tabRoot.applyAllBinds()
        return added
    }

    function addWorkspaceLoopBundle() {
        var mods = tabRoot.modOptions.indexOf("SUPER") !== -1 ? "SUPER" : tabRoot.modOptions[0]
        var arr = tabRoot.bindList.slice()
        var existing = {}
        for (var i = 0; i < arr.length; i++) existing[arr[i].keySpec] = true
        var added = 0
        for (var w = 1; w <= 10; w++) {
            var key = (w % 10).toString()
            var focusSpec = mods + " + " + key
            var moveSpec = mods + " + SHIFT + " + key
            if (!existing[focusSpec]) {
                arr.push({ keySpec: focusSpec, dispatcherExpr: 'hl.dsp.focus({ workspace = ' + w + ' })', description: "الانتقال لمساحة العمل " + w, mouse: false, locked: false, repeating: false, extraFlags: [], enabled: true })
                existing[focusSpec] = true
                added++
            }
            if (!existing[moveSpec]) {
                arr.push({ keySpec: moveSpec, dispatcherExpr: 'hl.dsp.window.move({ workspace = ' + w + ' })', description: "نقل النافذة لمساحة العمل " + w, mouse: false, locked: false, repeating: false, extraFlags: [], enabled: true })
                existing[moveSpec] = true
                added++
            }
        }
        tabRoot.commitBindList(arr)
        tabRoot.applyAllBinds()
        return added
    }

    Component.onCompleted: loadBinds()

    // ملتقط ضغطات المفاتيح الفوري
    Item {
        id: keyCatcher
        focus: tabRoot.capturingKey
        Keys.onPressed: function(event) {
            if (!tabRoot.capturingKey) return
            var mods = []
            if (event.modifiers & Qt.MetaModifier) mods.push("SUPER")
            if (event.modifiers & Qt.AltModifier) mods.push("ALT")
            if (event.modifiers & Qt.ShiftModifier) mods.push("SHIFT")
            if (event.modifiers & Qt.ControlModifier) mods.push("CTRL")
            var keyName = (event.text && event.text.trim().length > 0)
                ? event.text.trim().toUpperCase()
                : ("KEYCODE_" + event.key)
            tabRoot.selectedMods = mods.length ? mods : []
            newKey.text = keyName
            tabRoot.capturingKey = false
            quickAddToast.show("تم التقاط: " + (mods.length ? mods.join(" + ") + " + " : "") + keyName)
            event.accepted = true
        }
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar
            policy: ScrollBar.AsNeeded
            width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: Appearance.fast } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: col
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) حزم الإضافة السريعة (Quick Bundles)
            // =================================================================
            ContentCard {
                cardTitle: "حزم الإضافة السريعة"
                cardSubtitle: "إضافة مجموعات اختصارات أساسية بضغطة واحدة دون تكرار"
                cardIcon: "bolt"
                cardBadge: "قوالب جاهزة"
                elevated: true
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 10

                    // بطاقة حزمة مفاتيح الوسائط والسطوع
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: mediaM.containsPress ? 14 : 20
                        color: mediaM.containsMouse
                               ? Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                               : Qt.alpha(Theme.m3_secondaryContainer, 0.52)
                        border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                        border.width: 1
                        scale: mediaM.containsPress ? 0.96 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 42; height: 42; radius: 14
                                color: Qt.alpha(Theme.m3_secondary, 0.18)
                                MaterialSymbol { anchors.centerIn: parent; icon: "volume_up"; size: 21; filled: true; color: Theme.m3_secondary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: "مفاتيح الوسائط والسطوع"
                                    font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                                Text {
                                    text: "الصوت · المايكروفون · السطوع · المشغّل (10 اختصارات)"
                                    font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }

                            MaterialSymbol { icon: "add_circle"; size: 20; color: Theme.m3_secondary }
                        }

                        MouseArea {
                            id: mediaM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var n = tabRoot.addMediaKeysBundle()
                                quickAddToast.show(n > 0 ? ("أُضيف " + n + " اختصار وسائط بنجاح") : "جميع اختصارات الوسائط موجودة مسبقاً")
                            }
                        }
                    }

                    // بطاقة حزمة مساحات العمل 1-10
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: wsM.containsPress ? 14 : 20
                        color: wsM.containsMouse
                               ? Qt.alpha(Theme.m3_tertiaryContainer, 0.85)
                               : Qt.alpha(Theme.m3_tertiaryContainer, 0.52)
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.35)
                        border.width: 1
                        scale: wsM.containsPress ? 0.96 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 42; height: 42; radius: 14
                                color: Qt.alpha(Theme.m3_tertiary, 0.18)
                                MaterialSymbol { anchors.centerIn: parent; icon: "workspaces"; size: 21; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: "مساحات العمل (1 – 10)"
                                    font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                                Text {
                                    text: "التنقل ونقل النوافذ بين المساحات (20 اختصاراً)"
                                    font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }

                            MaterialSymbol { icon: "add_circle"; size: 20; color: Theme.m3_tertiary }
                        }

                        MouseArea {
                            id: wsM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var n = tabRoot.addWorkspaceLoopBundle()
                                quickAddToast.show(n > 0 ? ("أُضيف " + n + " اختصار لمساحات العمل") : "جميع اختصارات مساحات العمل موجودة مسبقاً")
                            }
                        }
                    }
                }

                // ── شريط إشعارات الحالة (Toast Banner) ──
                Rectangle {
                    id: quickAddToast
                    property string message: ""
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    Layout.maximumHeight: opacity > 0.01 ? (toastRow.implicitHeight + 14) : 0
                    radius: 14
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.65)
                    border.color: Qt.alpha(Theme.m3_primary, 0.35)
                    border.width: 1
                    opacity: 0
                    clip: true

                    function show(msg) {
                        message = msg
                        opacity = 1
                        hideTimer.restart()
                    }

                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }
                    Behavior on Layout.maximumHeight { NumberAnimation { duration: Appearance.fast; easing.type: Easing.OutCubic } }
                    Timer { id: hideTimer; interval: 2800; onTriggered: quickAddToast.opacity = 0 }

                    RowLayout {
                        id: toastRow
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        anchors.topMargin: 7; anchors.bottomMargin: 7
                        spacing: 8
                        MaterialSymbol { icon: "check_circle"; size: 16; filled: true; color: Theme.m3_primary }
                        Text {
                            text: quickAddToast.message
                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // =================================================================
            // 2) إدارة اختصارات لوحة المفاتيح (Keybinds Manager)
            // =================================================================
            ContentCard {
                cardTitle: "اختصارات لوحة المفاتيح"
                cardSubtitle: "تُكتب بصيغة hl.bind(\"MODS + KEY\", hl.dsp.xxx(...), { flags })"
                cardIcon: "keyboard"
                cardBadge: tabRoot.enabledCount + " / " + tabRoot.bindList.length + " مفعّل"
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── بانر مزامنة وتطبيق الاختصارات ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: syncBindsRow.implicitHeight + 20
                    radius: 20
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.42)
                    border.color: Qt.alpha(Theme.m3_primary, 0.32)
                    border.width: 1

                    RowLayout {
                        id: syncBindsRow
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        anchors.topMargin: 10; anchors.bottomMargin: 10
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_primary, 0.16)
                            border.color: Qt.alpha(Theme.m3_primary, 0.28); border.width: 1
                            MaterialSymbol { anchors.centerIn: parent; icon: "sync_saved_locally"; size: 20; filled: true; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: "مزامنة وحفظ الاختصارات"
                                font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface
                            }
                            Text {
                                text: "ينشئ نسخة احتياطية تلقائياً قبل كتابة جميع الاختصارات المفعّلة إلى main.lua"
                                font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                            }
                        }

                        Rectangle {
                            height: 38
                            radius: applyAllBM.pressed ? 12 : 19
                            width: applyAllBRow.implicitWidth + 24
                            color: applyAllBM.pressed ? Qt.alpha(Theme.m3_primary, 0.85) : Theme.m3_primary
                            scale: applyAllBM.pressed ? 0.94 : 1.0

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: applyAllBRow
                                anchors.centerIn: parent
                                spacing: 5
                                MaterialSymbol { icon: "done_all"; size: 16; iconWeight: 700; color: Theme.m3_onPrimary }
                                Text { text: "تطبيق الكل"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onPrimary }
                            }

                            MouseArea {
                                id: applyAllBM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tabRoot.applyAllBinds()
                            }
                        }
                    }
                }

                // ── حقل البحث ──
                M3TextField {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    placeholderText: "بحث في الاختصارات (المفتاح، الديسباتشر، الوصف)…"
                    showClearButton: true
                    text: tabRoot.searchQuery
                    onTextChanged: tabRoot.searchQuery = text
                }

                // ── قائمة الاختصارات ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        MaterialSymbol { icon: "list_alt"; size: 16; color: Theme.m3_primary }
                        Text {
                            text: "قائمة الاختصارات (" + tabRoot.filteredBindList.length + " من " + tabRoot.bindList.length + ")"
                            font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_primary
                            Layout.fillWidth: true
                        }
                    }

                    // حالة القائمة الفارغة
                    Rectangle {
                        visible: tabRoot.bindList.length === 0
                        Layout.fillWidth: true
                        height: 92; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.35)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25); border.width: 1

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol { Layout.alignment: Qt.AlignHCenter; icon: "keyboard_off"; size: 28; color: Theme.m3_onSurfaceVariant }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "لا توجد اختصارات مضافة بعد — استخدم القوالب السريعة أو أضف اختصاراً أدناه"
                                font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: tabRoot.bindList.length > 0 && tabRoot.filteredBindList.length === 0
                        text: "لا توجد نتائج مطابقة لعبارة البحث"
                        font.pixelSize: 11; font.weight: Font.Medium
                        color: Theme.m3_onSurfaceVariant
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Repeater {
                        model: tabRoot.filteredBindList

                        delegate: Rectangle {
                            id: rowDelegate
                            required property var modelData
                            readonly property var b: modelData.data
                            readonly property int origIndex: modelData.idx
                            readonly property bool isBeingEdited: tabRoot.editingIndex === origIndex
                            property bool confirmingDelete: false

                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(62, rowContent.implicitHeight + 18)
                            radius: 18
                            color: isBeingEdited
                                   ? Qt.alpha(Theme.m3_primaryContainer, 0.55)
                                   : (b.enabled === false
                                      ? Qt.alpha(Theme.m3_surfaceContainerLow, 0.55)
                                      : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48))
                            opacity: b.enabled === false ? 0.56 : 1.0
                            border.color: isBeingEdited ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: isBeingEdited ? 1.5 : 1

                            Behavior on opacity      { NumberAnimation { duration: Appearance.fast } }
                            Behavior on color        { ColorAnimation  { duration: Appearance.fast } }
                            Behavior on border.color { ColorAnimation  { duration: Appearance.fast } }

                            scale: 1
                            Component.onCompleted: entryAnim.start()
                            SequentialAnimation {
                                id: entryAnim
                                NumberAnimation { target: rowDelegate; property: "scale"; from: 0.96; to: 1; duration: Appearance.normal; easing.type: Easing.OutCubic }
                            }

                            Timer {
                                id: confirmResetTimer
                                interval: 2600
                                onTriggered: rowDelegate.confirmingDelete = false
                            }

                            RowLayout {
                                id: rowContent
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                anchors.topMargin: 9; anchors.bottomMargin: 9
                                spacing: 10

                                // أيقونة نوع الإجراء
                                Rectangle {
                                    width: 34; height: 34; radius: 11
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: tabRoot.iconForExpr(rowDelegate.b.dispatcherExpr)
                                        size: 18
                                        color: Theme.m3_primary
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 5

                                    // صف أزرار المفاتيح (Keycaps)
                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Repeater {
                                            model: rowDelegate.b.keySpec.split(" + ")
                                            delegate: Rectangle {
                                                required property string modelData
                                                height: 24
                                                width: kCapTxt.implicitWidth + 16
                                                radius: 8
                                                color: Theme.m3_surfaceContainerHigh
                                                border.color: Qt.alpha(Theme.m3_outline, 0.42)
                                                border.width: 1

                                                // حافة سفلية لإعطاء إحساس زر لوحة المفاتيح الفعلي
                                                Rectangle {
                                                    anchors.bottom: parent.bottom
                                                    anchors.left: parent.left; anchors.right: parent.right
                                                    anchors.leftMargin: 2; anchors.rightMargin: 2
                                                    height: 2; radius: 1
                                                    color: Qt.alpha(Theme.m3_primary, 0.35)
                                                }

                                                Text {
                                                    id: kCapTxt
                                                    anchors.centerIn: parent
                                                    anchors.verticalCenterOffset: -0.5
                                                    text: modelData
                                                    font.pixelSize: 10
                                                    font.weight: Font.Black
                                                    font.family: "monospace"
                                                    color: Theme.m3_onSurface
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        text: tabRoot.bindSummaryExpr(rowDelegate.b)
                                        font.pixelSize: 10
                                        font.family: "monospace"
                                        color: Theme.m3_onSurfaceVariant
                                        Layout.fillWidth: true
                                        wrapMode: Text.WrapAnywhere
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }

                                // زر تعديل
                                Rectangle {
                                    width: 32; height: 32; radius: 16
                                    color: editBM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                    scale: editBM.pressed ? 0.92 : 1.0
                                    Behavior on color { ColorAnimation  { duration: Appearance.fast } }
                                    Behavior on scale { NumberAnimation { duration: 120 } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "edit"
                                        size: 16
                                        color: editBM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                    }
                                    MouseArea {
                                        id: editBM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: tabRoot.startEdit(rowDelegate.origIndex)
                                    }
                                }

                                // زر تفعيل / تعطيل
                                Rectangle {
                                    width: 32; height: 32; radius: 16
                                    color: togBM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                                    scale: togBM.pressed ? 0.92 : 1.0
                                    Behavior on color { ColorAnimation  { duration: Appearance.fast } }
                                    Behavior on scale { NumberAnimation { duration: 120 } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: rowDelegate.b.enabled === false ? "play_arrow" : "pause"
                                        size: 16
                                        filled: true
                                        color: togBM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                    }
                                    MouseArea {
                                        id: togBM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: tabRoot.toggleEnabled(rowDelegate.origIndex)
                                    }
                                }

                                // زر حذف بخطوتين (تأكيد)
                                Rectangle {
                                    width: rowDelegate.confirmingDelete ? delConfirmRow.implicitWidth + 18 : 32
                                    height: 32
                                    radius: 16
                                    color: rowDelegate.confirmingDelete
                                           ? Theme.m3_error
                                           : (delM.containsMouse ? Qt.alpha(Theme.m3_error, 0.25) : Qt.alpha(Theme.m3_errorContainer, 0.75))
                                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on color { ColorAnimation  { duration: Appearance.fast } }

                                    RowLayout {
                                        id: delConfirmRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        MaterialSymbol {
                                            icon: "delete"
                                            size: 16
                                            color: rowDelegate.confirmingDelete ? Theme.m3_onError : Theme.m3_onErrorContainer
                                        }
                                        Text {
                                            visible: rowDelegate.confirmingDelete
                                            text: "تأكيد؟"
                                            font.pixelSize: 11
                                            font.weight: Font.Black
                                            color: Theme.m3_onError
                                        }
                                    }

                                    MouseArea {
                                        id: delM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!rowDelegate.confirmingDelete) {
                                                rowDelegate.confirmingDelete = true
                                                confirmResetTimer.restart()
                                                return
                                            }
                                            if (tabRoot.editingIndex === rowDelegate.origIndex) tabRoot.cancelEdit()
                                            tabRoot.removeBindLine(rowDelegate.b)
                                            var arr = tabRoot.bindList.slice()
                                            arr.splice(rowDelegate.origIndex, 1)
                                            tabRoot.commitBindList(arr)
                                            quickAddToast.show("تم حذف الاختصار: " + rowDelegate.b.keySpec)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // نموذج إضافة / تعديل اختصار
                // =============================================================
                ExpandableCard {
                    id: addEditCard
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    headerIcon: tabRoot.isEditing ? "󰏫" : "󰐕"
                    headerTitle: tabRoot.isEditing ? "تعديل اختصار" : "إضافة اختصار جديد"
                    headerSubtitle: (tabRoot.selectedMods.join(" + ") || "بلا مُعدِّل") + " + " + (newKey.text || "؟")

                    Item { height: 4 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        // شريط وضع التعديل النشط
                        Rectangle {
                            Layout.fillWidth: true
                            visible: tabRoot.isEditing
                            height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                spacing: 8
                                MaterialSymbol { icon: "edit_note"; size: 18; color: Theme.m3_primary }
                                Text {
                                    text: "قيد التعديل: " + (tabRoot.editingOriginalBind ? tabRoot.editingOriginalBind.keySpec : "")
                                    font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_primary
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                }
                                Rectangle {
                                    height: 26; radius: 13; width: cancelEditRow.implicitWidth + 14
                                    color: Qt.alpha(Theme.m3_errorContainer, 0.85)
                                    RowLayout {
                                        id: cancelEditRow
                                        anchors.centerIn: parent; spacing: 3
                                        MaterialSymbol { icon: "close"; size: 13; color: Theme.m3_onErrorContainer }
                                        Text { text: "إلغاء"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onErrorContainer }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tabRoot.cancelEdit() }
                                }
                            }
                        }

                        // ── المفاتيح المُعدِّلة ──
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: modSectionCol.implicitHeight + 20
                            radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.36)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24); border.width: 1

                            ColumnLayout {
                                id: modSectionCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    MaterialSymbol { icon: "keyboard_command_key"; size: 16; color: Theme.m3_primary }
                                    Text {
                                        text: "المفاتيح المُعدِّلة (Modifiers)"
                                        font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        Layout.fillWidth: true
                                    }
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: tabRoot.modOptions
                                        delegate: Rectangle {
                                            required property string modelData
                                            readonly property bool sel: tabRoot.selectedMods.indexOf(modelData) !== -1

                                            height: 32
                                            radius: modChipM.containsPress ? 10 : (sel ? 16 : 13)
                                            width: modChipRow.implicitWidth + 22
                                            color: sel ? Theme.m3_primaryContainer
                                                       : (modChipM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                                 : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                                            border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                            border.width: sel ? 1.5 : 1
                                            scale: modChipM.containsPress ? 0.95 : 1.0

                                            Behavior on color        { ColorAnimation  { duration: 150 } }
                                            Behavior on border.color { ColorAnimation  { duration: 150 } }
                                            Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                            Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                            RowLayout {
                                                id: modChipRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                MaterialSymbol { visible: sel; icon: "check"; size: 14; iconWeight: 700; color: Theme.m3_onPrimaryContainer }
                                                Text {
                                                    text: modelData
                                                    font.pixelSize: 11
                                                    font.weight: sel ? Font.Black : Font.DemiBold
                                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                            }
                                            MouseArea {
                                                id: modChipM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    var arr = tabRoot.selectedMods.slice()
                                                    var idx = arr.indexOf(modelData)
                                                    if (idx === -1) arr.push(modelData); else arr.splice(idx, 1)
                                                    tabRoot.selectedMods = arr
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── المفتاح + زر الالتقاط الفوري ──
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            M3TextField {
                                id: newKey
                                Layout.fillWidth: true
                                placeholderText: "المفتاح (مثال: Q أو XF86AudioRaiseVolume أو mouse:272)"
                                showClearButton: true
                            }

                            Rectangle {
                                width: captureRow.implicitWidth + 22
                                height: 42
                                radius: capM.pressed ? 12 : 16
                                color: tabRoot.capturingKey ? Theme.m3_error : Theme.m3_tertiaryContainer
                                border.color: tabRoot.capturingKey ? Theme.m3_error : Qt.alpha(Theme.m3_tertiary, 0.35)
                                border.width: 1
                                scale: capM.pressed ? 0.95 : 1.0

                                Behavior on color  { ColorAnimation  { duration: Appearance.fast } }
                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    id: captureRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: tabRoot.capturingKey ? "hearing" : "sensors"
                                        size: 17
                                        filled: true
                                        color: tabRoot.capturingKey ? Theme.m3_onError : Theme.m3_onTertiaryContainer
                                    }
                                    Text {
                                        text: tabRoot.capturingKey ? "اضغط أي مفتاح…" : "التقاط ضغطة"
                                        font.pixelSize: 11
                                        font.weight: Font.Black
                                        color: tabRoot.capturingKey ? Theme.m3_onError : Theme.m3_onTertiaryContainer
                                    }
                                }

                                MouseArea {
                                    id: capM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        tabRoot.capturingKey = !tabRoot.capturingKey
                                        if (tabRoot.capturingKey) keyCatcher.forceActiveFocus()
                                    }
                                }
                            }
                        }

                        readonly property string computedKeySpec: tabRoot.selectedMods.length > 0
                            ? (tabRoot.selectedMods.join(" + ") + " + " + newKey.text)
                            : newKey.text
                        readonly property int dupIndex: newKey.text.length > 0
                            ? tabRoot.findKeySpecIndex(computedKeySpec, tabRoot.editingIndex)
                            : -1

                        // تحذير تكرار المفتاح
                        Rectangle {
                            visible: newKey.text.length > 0 && dupIndex !== -1
                            Layout.fillWidth: true
                            implicitHeight: dupWarnRow.implicitHeight + 14
                            radius: 14
                            color: Qt.alpha(Theme.m3_errorContainer, 0.65)
                            border.color: Qt.alpha(Theme.m3_error, 0.4); border.width: 1

                            RowLayout {
                                id: dupWarnRow
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 8
                                MaterialSymbol { icon: "warning"; size: 16; filled: true; color: Theme.m3_error }
                                Text {
                                    text: "هذا المفتاح مستخدَم بالفعل — الإضافة ستحل محل الاختصار السابق عند التطبيق"
                                    font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onErrorContainer
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                }
                            }
                        }

                        VerticalOptions {
                            id: newPreset
                            title: "قالب الديسباتشر الجاهز"
                            icon: "󰆾"
                            options: tabRoot.presetOptions
                            values: tabRoot.presetOptions
                            current: tabRoot.newPresetCurrent
                            onPicked: function(v) {
                                tabRoot.newPresetCurrent = v
                                var idx = tabRoot.presetOptions.indexOf(v)
                                if (idx !== -1) newExpr.text = tabRoot.presetExprs[idx]
                            }
                        }

                        M3TextField {
                            id: newExpr
                            Layout.fillWidth: true
                            font.family: "monospace"
                            font.pixelSize: 11
                            placeholderText: 'تعبير الديسباتشر — مثال: hl.dsp.exec_cmd("kitty")'
                            text: tabRoot.presetExprs[0]
                            showClearButton: true
                        }

                        M3TextField {
                            id: newDescription
                            Layout.fillWidth: true
                            placeholderText: "الوصف (اختياري — يظهر عبر hyprctl binds)"
                            showClearButton: true
                        }

                        // ── الأعلام الأساسية (Segmented Toggle Cards) ──
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "أعلام أساسية (Flags)"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Repeater {
                                    model: [
                                        { label: "mouse",     desc: "زر فأرة",       icon: "mouse",  prop: "formMouse"     },
                                        { label: "locked",    desc: "حتى عند القفل", icon: "lock",   prop: "formLocked"    },
                                        { label: "repeating", desc: "تكرار مستمر",   icon: "repeat", prop: "formRepeating" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: tabRoot[modelData.prop]

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 52
                                        radius: bfM.containsPress ? 12 : (sel ? 18 : 15)
                                        color: sel ? Theme.m3_primaryContainer
                                                   : (bfM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                        border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                        border.width: sel ? 1.5 : 1
                                        scale: bfM.containsPress ? 0.96 : 1.0

                                        Behavior on color        { ColorAnimation  { duration: 150 } }
                                        Behavior on border.color { ColorAnimation  { duration: 150 } }
                                        Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        ColumnLayout {
                                            anchors.centerIn: parent
                                            spacing: 1
                                            RowLayout {
                                                Layout.alignment: Qt.AlignHCenter
                                                spacing: 4
                                                MaterialSymbol {
                                                    icon: modelData.icon
                                                    size: 15
                                                    filled: sel
                                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                                Text {
                                                    text: modelData.label
                                                    font.pixelSize: 11; font.weight: Font.Black
                                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: modelData.desc
                                                font.pixelSize: 9; font.weight: Font.Medium
                                                color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                            }
                                        }

                                        MouseArea {
                                            id: bfM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: tabRoot[modelData.prop] = !tabRoot[modelData.prop]
                                        }
                                    }
                                }
                            }
                        }

                        // ── الأعلام الإضافية ──
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: extraFlagsCol.implicitHeight + 20
                            radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.36)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24); border.width: 1

                            ColumnLayout {
                                id: extraFlagsCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    MaterialSymbol { icon: "flag"; size: 16; color: Theme.m3_primary }
                                    Text {
                                        text: "أعلام إضافية (اختياري)"
                                        font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        Layout.fillWidth: true
                                    }
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: tabRoot.extraFlagOptions
                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property bool sel: tabRoot.selectedExtraFlags.indexOf(modelData.label) !== -1

                                            height: 30
                                            radius: efM.containsPress ? 9 : (sel ? 15 : 12)
                                            width: efRow.implicitWidth + 20
                                            color: sel ? Theme.m3_primaryContainer
                                                       : (efM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                                            border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                            border.width: sel ? 1.5 : 1
                                            scale: efM.containsPress ? 0.95 : 1.0

                                            Behavior on color        { ColorAnimation  { duration: 150 } }
                                            Behavior on border.color { ColorAnimation  { duration: 150 } }
                                            Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                            Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                            RowLayout {
                                                id: efRow
                                                anchors.centerIn: parent
                                                spacing: 4
                                                MaterialSymbol { visible: sel; icon: "check"; size: 13; iconWeight: 700; color: Theme.m3_onPrimaryContainer }
                                                Text {
                                                    text: modelData.label
                                                    font.pixelSize: 10
                                                    font.weight: sel ? Font.Black : Font.Medium
                                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                            }
                                            MouseArea {
                                                id: efM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    var arr = tabRoot.selectedExtraFlags.slice()
                                                    var idx = arr.indexOf(modelData.label)
                                                    if (idx === -1) arr.push(modelData.label); else arr.splice(idx, 1)
                                                    tabRoot.selectedExtraFlags = arr
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // أزرار الحفظ والإلغاء
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            ActionButton {
                                label: tabRoot.isEditing ? "حفظ التعديل" : "إضافة الاختصار"
                                icon: tabRoot.isEditing ? "󰆓" : "󰐕"
                                colorRole: "primary"
                                enabled: newKey.text.length > 0 && newExpr.text.length > 0
                                onClicked: {
                                    if (!newKey.text || !newExpr.text) return

                                    var keySpec = tabRoot.selectedMods.length > 0
                                        ? (tabRoot.selectedMods.join(" + ") + " + " + newKey.text)
                                        : newKey.text

                                    var extraFlags = tabRoot.labelsToFlags(tabRoot.selectedExtraFlags)

                                    var b = {
                                        keySpec: keySpec,
                                        dispatcherExpr: newExpr.text,
                                        description: newDescription.text || "",
                                        mouse: tabRoot.formMouse,
                                        locked: tabRoot.formLocked,
                                        repeating: tabRoot.formRepeating,
                                        extraFlags: extraFlags,
                                        enabled: true
                                    }

                                    if (tabRoot.isEditing) {
                                        b.enabled = tabRoot.editingOriginalBind.enabled !== false

                                        var arr = tabRoot.bindList.slice()
                                        var editIdx = tabRoot.editingIndex
                                        var dupIdx2 = tabRoot.findKeySpecIndex(keySpec, editIdx)
                                        if (dupIdx2 !== -1) {
                                            tabRoot.removeBindLine(arr[dupIdx2])
                                            arr.splice(dupIdx2, 1)
                                            if (dupIdx2 < editIdx) editIdx -= 1
                                        }
                                        arr[editIdx] = b
                                        tabRoot.commitBindList(arr)

                                        if (tabRoot.editingOriginalBind.keySpec !== keySpec)
                                            tabRoot.removeBindLine(tabRoot.editingOriginalBind)

                                        if (b.enabled === false) tabRoot.removeBindLine(b)
                                        else tabRoot.applyBind(b)

                                        tabRoot.editingIndex = -1
                                        tabRoot.editingOriginalBind = null
                                        quickAddToast.show("تم حفظ التعديل: " + keySpec)
                                    } else {
                                        var existingIdx = tabRoot.findKeySpecIndex(keySpec, -1)
                                        var arr2 = tabRoot.bindList.slice()
                                        if (existingIdx !== -1) arr2[existingIdx] = b
                                        else arr2.push(b)
                                        tabRoot.commitBindList(arr2)
                                        tabRoot.applyBind(b)
                                        quickAddToast.show("تمت إضافة الاختصار: " + keySpec)
                                    }

                                    tabRoot.clearForm()
                                }
                            }

                            ActionButton {
                                visible: tabRoot.isEditing
                                label: "إلغاء"
                                icon: "󰅖"
                                colorRole: "error"
                                onClicked: tabRoot.cancelEdit()
                            }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }
}