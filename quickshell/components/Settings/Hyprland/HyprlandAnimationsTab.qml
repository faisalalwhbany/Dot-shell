// components/Settings/Hyprland/HyprlandAnimationsTab.qml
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

    property var categories: []
    property var previewCategory: null

    // تحكّم تفاعلي بالمعاينة الحية (لا يُخزَّن، لا يؤثر على الإعدادات الفعلية)
    property bool previewLoop: false
    property bool previewSlowMotion: false
    property real previewAngleValue: 0
    property int  previewDurationMs: 500

    // نتيجة واحدة مشتركة لمنع استدعاء AnimationCurves.allCurveNames() 66 مرة
    readonly property var curveNamesCache: AnimationCurves.allCurveNames()

    component StylePill: Rectangle {
        id: pill
        property string label: ""
        property string icon: ""
        property bool selected: false
        property color accentColor: Theme.m3_primary
        signal picked()

        height: 32
        radius: pillM.containsPress ? 10 : (selected ? 16 : 13)
        width: pillRow.implicitWidth + 22
        color: selected
               ? Qt.alpha(pill.accentColor, 0.20)
               : (pillM.containsMouse
                  ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                  : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
        border.color: selected ? pill.accentColor : Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: selected ? 1.5 : 1
        scale: pillM.containsPress ? 0.95 : 1.0

        Behavior on color        { ColorAnimation  { duration: 150 } }
        Behavior on border.color { ColorAnimation  { duration: 150 } }
        Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: 5

            MaterialSymbol {
                visible: pill.selected || pill.icon !== ""
                icon: pill.selected ? "check" : pill.icon
                size: 14
                filled: pill.selected
                iconWeight: pill.selected ? 700 : 400
                color: pill.selected ? pill.accentColor : Theme.m3_onSurfaceVariant
            }

            Text {
                text: pill.label
                font.pixelSize: 11
                font.weight: pill.selected ? Font.Black : Font.DemiBold
                color: pill.selected ? pill.accentColor : Theme.m3_onSurfaceVariant
            }
        }

        MouseArea {
            id: pillM
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.picked()
        }
    }

    // =========================================================================
    // الشجرة الرسمية الكاملة (33 فئة)
    // =========================================================================
    readonly property var defaultCategories: [
        { key: "windows",             label: "النوافذ (عام)",                 enabled: true,  speed: 7,  curve: "default", style: "slide",  styleParam: "" , styles: ["slide","popin","gnomed"] },
        { key: "windowsIn",           label: "فتح النافذة",                   enabled: true,  speed: 7,  curve: "default", style: "popin",  styleParam: "80", styles: ["slide","popin","gnomed"] },
        { key: "windowsOut",          label: "إغلاق النافذة",                 enabled: true,  speed: 7,  curve: "default", style: "popin",  styleParam: "80", styles: ["slide","popin","gnomed"] },
        { key: "windowsMove",         label: "تحريك · سحب · تغيير الحجم",     enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "layers",              label: "الطبقات (شريط · قوائم)",        enabled: true,  speed: 7,  curve: "default", style: "slide",  styleParam: "",  styles: ["slide","popin","fade"] },
        { key: "layersIn",            label: "ظهور الطبقة",                   enabled: true,  speed: 7,  curve: "default", style: "slide",  styleParam: "",  styles: ["slide","popin","fade"] },
        { key: "layersOut",           label: "اختفاء الطبقة",                 enabled: true,  speed: 7,  curve: "default", style: "slide",  styleParam: "",  styles: ["slide","popin","fade"] },
        { key: "fade",                label: "الشفافية العامة",               enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeIn",              label: "ظهور تدريجي (فتح)",             enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeOut",             label: "اختفاء تدريجي (إغلاق)",         enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeSwitch",          label: "تبديل التركيز وشفافيته",        enabled: true,  speed: 1,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeShadow",          label: "ظل تبديل التركيز",              enabled: true,  speed: 1,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeGlow",            label: "توهّج تبديل التركيز",           enabled: true,  speed: 1,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeDim",             label: "تعتيم النوافذ غير النشطة",      enabled: true,  speed: 10, curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeLayers",          label: "شفافية الطبقات (عام)",          enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeLayersIn",        label: "ظهور شفافية الطبقة",            enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeLayersOut",       label: "اختفاء شفافية الطبقة",          enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadePopups",          label: "شفافية القوائم المنبثقة (عام)", enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadePopupsIn",        label: "ظهور قائمة منبثقة",             enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadePopupsOut",       label: "اختفاء قائمة منبثقة",           enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "fadeDpms",            label: "شفافية عند تبديل DPMS",         enabled: true,  speed: 7,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "border",              label: "لون حدود التركيز",              enabled: true,  speed: 10, curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "borderangle",         label: "زاوية تدرج الحدود",             enabled: false, speed: 8,  curve: "default", style: "once",   styleParam: "",  styles: ["once","loop"] },
        { key: "shadowangle",         label: "زاوية تدرج الظل",               enabled: false, speed: 8,  curve: "default", style: "once",   styleParam: "",  styles: ["once","loop"] },
        { key: "glowangle",           label: "زاوية تدرج التوهّج",            enabled: false, speed: 8,  curve: "default", style: "once",   styleParam: "",  styles: ["once","loop"] },
        { key: "workspaces",          label: "مساحات العمل",                  enabled: true,  speed: 6,  curve: "default", style: "slide",  styleParam: "",  styles: ["slide","slidevert","fade","slidefade","slidefadevert"] },
        { key: "workspacesIn",        label: "دخول مساحة العمل",              enabled: true,  speed: 6,  curve: "default", style: "slide",  styleParam: "",  styles: ["slide","slidevert","fade","slidefade","slidefadevert"] },
        { key: "workspacesOut",       label: "خروج مساحة العمل",              enabled: true,  speed: 6,  curve: "default", style: "slide",  styleParam: "",  styles: ["slide","slidevert","fade","slidefade","slidefadevert"] },
        { key: "specialWorkspace",    label: "مساحة العمل الخاصة",            enabled: true,  speed: 5,  curve: "default", style: "slidevert", styleParam: "", styles: ["slide","slidevert","fade","slidefade","slidefadevert"] },
        { key: "specialWorkspaceIn",  label: "دخول مساحة العمل الخاصة",       enabled: true,  speed: 5,  curve: "default", style: "slidevert", styleParam: "", styles: ["slide","slidevert","fade","slidefade","slidefadevert"] },
        { key: "specialWorkspaceOut", label: "خروج مساحة العمل الخاصة",       enabled: true,  speed: 5,  curve: "default", style: "slidevert", styleParam: "", styles: ["slide","slidevert","fade","slidefade","slidefadevert"] },
        { key: "zoomFactor",          label: "تكبير الشاشة (Zoom)",           enabled: true,  speed: 5,  curve: "default", style: "",       styleParam: "",  styles: [] },
        { key: "monitorAdded",        label: "إضافة شاشة جديدة",              enabled: true,  speed: 5,  curve: "default", style: "",       styleParam: "",  styles: [] }
    ]

    function loadFromStore() {
        var loaded = []
        try { loaded = JSON.parse(HyprlandConfig.hyprAnimCategoriesJson) } catch (e) { loaded = [] }
        var byKey = {}
        for (var i = 0; i < loaded.length; i++) byKey[loaded[i].key] = loaded[i]

        var merged = []
        var addedNew = false
        for (var j = 0; j < tabRoot.defaultCategories.length; j++) {
            var def = tabRoot.defaultCategories[j]
            if (byKey[def.key]) merged.push(byKey[def.key])
            else { merged.push(def); addedNew = true }
        }
        tabRoot.categories = merged
        if (addedNew || merged.length !== loaded.length) tabRoot.saveCategories()

        if (tabRoot.categories.length > 0) tabRoot.previewCategory = tabRoot.categories[0]
    }

    function saveCategories() { HyprlandConfig.hyprAnimCategoriesJson = JSON.stringify(tabRoot.categories) }

    function categoryIndex(key) {
        for (var i = 0; i < tabRoot.categories.length; i++)
            if (tabRoot.categories[i].key === key) return i
        return -1
    }

    function styleParamKind(cat) {
        var isWorkspaceFamily = /workspace/i.test(cat.key)
        if (cat.style === "popin") return "percent"
        if (cat.style === "slide" || cat.style === "slidevert")
            return isWorkspaceFamily ? "percent" : (cat.style === "slide" ? "direction" : "none")
        if (cat.style === "slidefade" || cat.style === "slidefadevert") return "percent"
        return "none"
    }

    function styleChips(cat) {
        var isWorkspaceFamily = /workspace/i.test(cat.key)
        var chips = []
        for (var i = 0; i < cat.styles.length; i++) {
            var s = cat.styles[i]
            if (s === "slide" && !isWorkspaceFamily) {
                chips.push({ label: "Slide",       style: "slide", styleParam: "" })
                chips.push({ label: "Slide أعلى",  style: "slide", styleParam: "top" })
                chips.push({ label: "Slide أسفل",  style: "slide", styleParam: "bottom" })
                chips.push({ label: "Slide يسار",  style: "slide", styleParam: "left" })
                chips.push({ label: "Slide يمين",  style: "slide", styleParam: "right" })
            } else {
                chips.push({ label: s, style: s, styleParam: "" })
            }
        }
        return chips
    }

    function styleValueWithParam(cat) {
        if (!cat.style) return ""
        var kind = styleParamKind(cat)
        if (kind === "none" || !cat.styleParam || cat.styleParam === "") return cat.style
        return kind === "percent" ? (cat.style + " " + cat.styleParam + "%") : (cat.style + " " + cat.styleParam)
    }

    function categoryValueString(cat) {
        if (!cat.enabled) return cat.key + ",0"
        var curveField = AnimationCurves.curveTypeOf(cat.curve) + ":" + cat.curve
        var parts = [cat.key, "1", String(cat.speed), curveField]
        var styleVal = styleValueWithParam(cat)
        if (styleVal) parts.push(styleVal)
        return parts.join(",")
    }

    function previewLuaLine(cat) {
        if (!cat.enabled) return 'hl.animation({ leaf = "' + cat.key + '", enabled = false })'
        var fieldName = AnimationCurves.curveTypeOf(cat.curve) === "spring" ? "spring" : "bezier"
        var fields = ['leaf = "' + cat.key + '"', 'enabled = true', 'speed = ' + cat.speed, fieldName + ' = "' + cat.curve + '"']
        var styleVal = styleValueWithParam(cat)
        if (styleVal) fields.push('style = "' + styleVal + '"')
        return "hl.animation({ " + fields.join(", ") + " })"
    }

    function applyCategory(cat) {
        tabRoot.controller.hypr("animation", categoryValueString(cat))
    }

    function applyAllCategories() {
        for (var i = 0; i < tabRoot.categories.length; i++)
            applyCategory(tabRoot.categories[i])
    }

    function updateCategory(index, patch) {
        if (index < 0) return
        var c = Object.assign({}, tabRoot.categories[index], patch)
        if (patch.hasOwnProperty && patch.hasOwnProperty("style") && !patch.hasOwnProperty("styleParam"))
            c.styleParam = ""
        var arr = tabRoot.categories.slice()
        arr[index] = c
        tabRoot.categories = arr
        saveCategories()
        applyCategory(c)
        if (tabRoot.previewCategory && tabRoot.previewCategory.key === c.key)
            tabRoot.previewCategory = c
    }

    function bulkUpdateCategories(patchByKey) {
        var arr = tabRoot.categories.slice()
        var touched = []
        for (var i = 0; i < arr.length; i++) {
            var patch = patchByKey[arr[i].key]
            if (!patch) continue
            var c = Object.assign({}, arr[i], patch)
            if (patch.hasOwnProperty("style")) c.styleParam = patch.styleParam !== undefined ? patch.styleParam : ""
            arr[i] = c
            touched.push(c)
        }
        tabRoot.categories = arr
        saveCategories()
        for (var j = 0; j < touched.length; j++) applyCategory(touched[j])
        if (touched.length > 0) tabRoot.previewCategory = touched[0]
    }

    function applyQuickPreset(speed, style) {
        HyprlandConfig.hyprAnimSpeed = speed
        HyprlandConfig.hyprAnimStyle = style
        var effectiveStyle = style === "default" ? "" : style
        bulkUpdateCategories({
            "windows":     { enabled: true, speed: speed, curve: "default", style: effectiveStyle, styleParam: "" },
            "windowsOut":  { enabled: true, speed: speed, curve: "default", style: effectiveStyle, styleParam: "" },
            "windowsMove": { enabled: true, speed: speed, curve: "default", style: "",              styleParam: "" }
        })
    }

    function applyM3ExpressiveTheme() {
        for (var i = 0; i < AnimationCurves.m3ExpressiveCurves.length; i++)
            AnimationCurves.addCurveIfMissing(tabRoot.controller, AnimationCurves.m3ExpressiveCurves[i])

        bulkUpdateCategories({
            "windows":          { enabled: true, speed: 5.0, curve: "m3eDefaultSpatial", style: "slide",     styleParam: "bottom" },
            "windowsIn":        { enabled: true, speed: 3.5, curve: "m3eFastSpatial",    style: "popin",     styleParam: "80" },
            "windowsOut":       { enabled: true, speed: 3.5, curve: "m3eFastSpatial",    style: "popin",     styleParam: "80" },
            "windowsMove":      { enabled: true, speed: 5.0, curve: "m3eDefaultSpatial", style: "",          styleParam: "" },
            "border":           { enabled: true, speed: 5.0, curve: "m3eDefaultEffects", style: "",          styleParam: "" },
            "borderangle":      { enabled: true, speed: 6.5, curve: "m3eSlowSpatial",    style: "loop",      styleParam: "" },
            "fade":             { enabled: true, speed: 2.0, curve: "m3eDefaultEffects", style: "",          styleParam: "" },
            "fadeIn":           { enabled: true, speed: 1.5, curve: "m3eFastEffects",    style: "",          styleParam: "" },
            "fadeOut":          { enabled: true, speed: 1.5, curve: "m3eFastEffects",    style: "",          styleParam: "" },
            "fadeSwitch":       { enabled: true, speed: 1.5, curve: "m3eFastEffects",    style: "",          styleParam: "" },
            "fadeShadow":       { enabled: true, speed: 1.5, curve: "m3eFastEffects",    style: "",          styleParam: "" },
            "fadeDim":          { enabled: true, speed: 2.0, curve: "m3eDefaultEffects", style: "",          styleParam: "" },
            "layers":           { enabled: true, speed: 5.0, curve: "m3eDefaultSpatial", style: "slide",     styleParam: "" },
            "layersIn":         { enabled: true, speed: 3.5, curve: "m3eFastSpatial",    style: "slide",     styleParam: "" },
            "layersOut":        { enabled: true, speed: 3.5, curve: "m3eFastSpatial",    style: "slide",     styleParam: "" },
            "workspaces":       { enabled: true, speed: 6.5, curve: "m3eSlowSpatial",    style: "slidefade", styleParam: "35" },
            "workspacesIn":     { enabled: true, speed: 6.5, curve: "m3eSlowSpatial",    style: "slidefade", styleParam: "35" },
            "workspacesOut":    { enabled: true, speed: 6.5, curve: "m3eSlowSpatial",    style: "slidefade", styleParam: "35" },
            "specialWorkspace": { enabled: true, speed: 6.5, curve: "m3eSlowSpatial",    style: "slidevert", styleParam: "" }
        })

        HyprlandConfig.hyprAnimSpeed = 5.0
        HyprlandConfig.hyprAnimStyle = "slide"
        tabRoot.playPreview(tabRoot.categories[tabRoot.categoryIndex("windows")])
    }

    function playPreview(cat) {
        if (!cat || !cat.enabled) return
        tabRoot.previewCategory = cat

        var isWorkspace = /workspace/i.test(cat.key)
        var isAngle = /angle/i.test(cat.key)
        var isBorderColor = cat.key === "border"
        var isFadeOnly = /^fade/i.test(cat.key) && !isAngle
        var isOut = /out/i.test(cat.key) || cat.key === "fadeOut" || cat.key === "windowsOut" || cat.key === "layersOut"

        var style = (cat.style || "").toLowerCase()
        var styleParam = (cat.styleParam || "").toLowerCase()
        var isSlideStyle = (style === "slide" || style === "slidevert" ||
                            style === "slidefade" || style === "slidefadevert")

        var dur = Math.max(150, Math.min(2600, cat.speed * 140))
        if (tabRoot.previewSlowMotion) dur = Math.round(dur * 2.2)
        tabRoot.previewDurationMs = dur

        previewAnim.stop()
        previewAnim.curvePoints = AnimationCurves.resolveCurvePoints(cat.curve)
        previewAnim.duration = dur
        previewAnim.loops = tabRoot.previewLoop ? Animation.Infinite : 1

        if (isAngle) previewAnim.mode = "angle"
        else if (isBorderColor) previewAnim.mode = "border"
        else if (isFadeOnly) previewAnim.mode = "fade"
        else if (isWorkspace || isSlideStyle) previewAnim.mode = "duo"
        else previewAnim.mode = "window"

        var pStartScale = 1.0, pEndScale = 1.0
        var pStartX = 0, pEndX = 0
        var pStartY = 0, pEndY = 0
        var pStartOpacity = 0.0, pEndOpacity = 1.0

        var percent = 20
        if (styleParam && !isNaN(parseFloat(styleParam))) {
            percent = parseFloat(styleParam)
        }

        if (style === "popin") {
            var scaleVal = Math.max(0.0, Math.min(1.0, percent / 100.0))
            if (isOut) {
                pStartScale = 1.0; pEndScale = scaleVal
                pStartOpacity = 1.0; pEndOpacity = 0.0
            } else {
                pStartScale = scaleVal; pEndScale = 1.0
                pStartOpacity = 0.0; pEndOpacity = 1.0
            }
        } else if (style === "gnomed") {
            if (isOut) {
                pStartScale = 1.0; pEndScale = 0.55
                pStartY = 0; pEndY = 14
                pStartOpacity = 1.0; pEndOpacity = 0.0
            } else {
                pStartScale = 0.55; pEndScale = 1.0
                pStartY = 14; pEndY = 0
                pStartOpacity = 0.0; pEndOpacity = 1.0
            }
        } else if (isSlideStyle) {
            var magX = 0, magY = 0
            if (isWorkspace || style === "slidevert" || style === "slidefadevert") {
                magY = 60
                if (styleParam === "bottom") magY = -60
                else if (styleParam === "top") magY = 60
            } else {
                if (styleParam === "top") magY = -50
                else if (styleParam === "bottom") magY = 50
                else if (styleParam === "left") magX = -50
                else if (styleParam === "right") magX = 50
                else magY = 40
            }

            if (isOut) {
                pStartX = 0; pEndX = magX
                pStartY = 0; pEndY = magY
                pStartOpacity = 1.0
                pEndOpacity = (style === "slidefade" || style === "slidefadevert") ? 0.0 : 1.0
            } else {
                pStartX = magX; pEndX = 0
                pStartY = magY; pEndY = 0
                pStartOpacity = 0.0
                pEndOpacity = 1.0
            }

            if (style === "fade") {
                pStartX = 0; pEndX = 0; pStartY = 0; pEndY = 0; pStartScale = 1; pEndScale = 1
                if (isOut) { pStartOpacity = 1.0; pEndOpacity = 0.0 }
                else { pStartOpacity = 0.0; pEndOpacity = 1.0 }
            }
        } else if (isFadeOnly) {
            pStartX = 0; pEndX = 0; pStartY = 0; pEndY = 0; pStartScale = 1.0; pEndScale = 1.0
            if (isOut) { pStartOpacity = 1.0; pEndOpacity = 0.0 }
            else { pStartOpacity = 0.0; pEndOpacity = 1.0 }
        } else {
            if (isOut) { pStartScale = 1.0; pEndScale = 0.93; pStartOpacity = 1.0; pEndOpacity = 0.0 }
            else { pStartScale = 0.93; pEndScale = 1.0; pStartOpacity = 0.0; pEndOpacity = 1.0 }
        }

        previewAnim.startScale = pStartScale
        previewAnim.endScale = pEndScale
        previewAnim.startX = pStartX
        previewAnim.endX = pEndX
        previewAnim.startY = pStartY
        previewAnim.endY = pEndY
        previewAnim.startOpacity = pStartOpacity
        previewAnim.endOpacity = pEndOpacity
        previewAnim.angleSweep = (cat.style === "loop") ? 720 : 360

        previewAnim.restart()
    }

    function openCurveEditor(curve, index) {
        curveEditor.loadFromCurve(curve || null, curve ? index : -1)
        curveEditorOverlay.visible = true
    }

    Component.onCompleted: loadFromStore()

    // =========================================================================
    // محرر Bezier البصري كطبقة عائمة فوق التبويب بأكمله
    // =========================================================================
    Item {
        id: curveEditorOverlay
        anchors.fill: parent
        visible: false
        z: 99

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent; onClicked: curveEditorOverlay.visible = false }
        }

        BezierCurveEditor {
            id: curveEditor
            anchors.centerIn: parent
            maxHeight: curveEditorOverlay.height - 48
            controller: tabRoot.controller
            onRequestClose: curveEditorOverlay.visible = false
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
            // 1) القسم العام والإعداد السريع (General & Quick Motion)
            // =================================================================
            ContentCard {
                cardTitle: "الحركة والانتقالات"
                cardSubtitle: "التحكم العام في محرك الحركة والانتقالات لـ Hyprland"
                cardIcon: "animation"
                cardBadge: HyprlandConfig.hyprAnimations ? "ON" : "OFF"
                elevated: true
                accentColor: HyprlandConfig.hyprAnimations ? Theme.m3_primary : Theme.m3_outline
                contentSpacing: 10

                SwitchOption {
                    title: "تأثيرات الحركة"
                    description: "animations:enabled — تعطيلها يوقف كل الأنيميشن فوراً"
                    icon: "󰑣"
                    checked: HyprlandConfig.hyprAnimations
                    onToggled: function(v) {
                        HyprlandConfig.hyprAnimations = v
                        tabRoot.controller.hypr("animations:enabled", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "أنيميشن الإقلاع الأول"
                    description: "animations:first_launch_animation"
                    icon: "󰸉"
                    checked: HyprlandConfig.hyprAnimFirstLaunch
                    enabled: HyprlandConfig.hyprAnimations
                    onToggled: function(v) {
                        HyprlandConfig.hyprAnimFirstLaunch = v
                        tabRoot.controller.hypr("animations:first_launch_animation", v ? "true" : "false")
                    }
                }

                ExpandableCard {
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    headerIcon: "󰓅"
                    headerTitle: "إعداد سريع للنوافذ"
                    headerSubtitle: HyprlandConfig.hyprAnimSpeed.toFixed(1) + "× · " + HyprlandConfig.hyprAnimStyle
                    opacity: HyprlandConfig.hyprAnimations ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    Item { height: 4 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        // صندوق تلميح الإعداد السريع
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: quickHintRow.implicitHeight + 16
                            radius: 16
                            color: Qt.alpha(Theme.m3_primary, 0.10)
                            border.color: Qt.alpha(Theme.m3_primary, 0.22)
                            border.width: 1

                            RowLayout {
                                id: quickHintRow
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                MaterialSymbol {
                                    icon: "bolt"
                                    size: 16
                                    filled: true
                                    color: Theme.m3_primary
                                }

                                Text {
                                    text: "يضبط windows/windowsOut/windowsMove فوراً — لتخصيص باقي الـ 33 فئة استخدم بطاقة \"شجرة الحركة الكاملة\" أدناه"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        // بطاقة السلايدر Expressive للسرعة
                        Rectangle {
                            Layout.fillWidth: true
                            height: 70
                            radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 12

                                Rectangle {
                                    width: 38; height: 38; radius: 13
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "speed"
                                        size: 19
                                        filled: true
                                        color: Theme.m3_primary
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "السرعة العامة للنوافذ"
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                            Layout.fillWidth: true
                                        }
                                        Rectangle {
                                            height: 22
                                            implicitWidth: _qSpdVal.implicitWidth + 12
                                            radius: 11
                                            color: Theme.m3_primaryContainer
                                            Text {
                                                id: _qSpdVal
                                                anchors.centerIn: parent
                                                text: HyprlandConfig.hyprAnimSpeed.toFixed(1) + "×"
                                                font.pixelSize: 11
                                                font.weight: Font.Black
                                                color: Theme.m3_onPrimaryContainer
                                            }
                                        }
                                    }
                                    StyleSlider {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 32
                                        size: "s"; from: 0; to: 100; stepSize: 1
                                        value: (HyprlandConfig.hyprAnimSpeed - 1) / 9 * 100
                                        enabled: HyprlandConfig.hyprAnimations
                                        showToolTip: false; scrollEnabled: false
                                        onUserMoved: function(v) { HyprlandConfig.hyprAnimSpeed = parseFloat((1 + v/100*9).toFixed(1)) }
                                        onUserReleased: function(v) {
                                            tabRoot.applyQuickPreset(parseFloat((1 + v/100*9).toFixed(1)), HyprlandConfig.hyprAnimStyle)
                                        }
                                    }
                                }
                            }
                        }

                        VerticalOptions {
                            title: "النمط الافتراضي"
                            icon: "󰞸"
                            options: ["Default", "Slide", "Popin", "Fade"]
                            values: ["default", "slide", "popin", "fade"]
                            current: HyprlandConfig.hyprAnimStyle
                            enabled: HyprlandConfig.hyprAnimations
                            onPicked: function(v) { tabRoot.applyQuickPreset(HyprlandConfig.hyprAnimSpeed, v) }
                        }
                    }
                }
            }

            // =================================================================
            // 2) استوديو المعاينة الحية (Live Motion Studio)
            // =================================================================
            ContentCard {
                cardTitle: "استوديو المعاينة الحية"
                cardSubtitle: "محاكاة تفاعلية للإحساس الحركي مع تتبع زمني لمنحنى Bezier أو Spring"
                cardIcon: "play_circle"
                cardBadge: tabRoot.previewCategory ? tabRoot.previewCategory.key : ""
                accentColor: Theme.m3_tertiary
                contentSpacing: 10

                opacity: HyprlandConfig.hyprAnimations ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 10

                    // ── مسرح المعاينة (Preview Stage) ──
                    Rectangle {
                        id: previewStage
                        Layout.fillWidth: true
                        height: 152
                        radius: 22
                        clip: true
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.32)
                        border.width: 1

                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.36) }
                            GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.90) }
                            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.34) }
                        }

                        // هالات ضوئية لإبراز الشفافية والحركة
                        Rectangle {
                            width: 130; height: 130; radius: 65
                            x: 20; y: -25
                            color: Qt.alpha(Theme.m3_tertiary, 0.22)
                        }
                        Rectangle {
                            width: 110; height: 110; radius: 55
                            anchors.right: parent.right
                            anchors.rightMargin: 30
                            y: 45
                            color: Qt.alpha(Theme.m3_primary, 0.20)
                        }

                        // خلفية نقطية (Dot Grid)
                        Canvas {
                            anchors.fill: parent
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.fillStyle = Qt.alpha(Theme.m3_onSurface, 0.08)
                                for (var x = 12; x < width; x += 20) {
                                    for (var y = 12; y < height; y += 20) {
                                        ctx.beginPath()
                                        ctx.arc(x, y, 1.4, 0, Math.PI * 2)
                                        ctx.fill()
                                    }
                                }
                            }
                        }

                        // النافذة الوهمية القديمة (تظهر في وضع duo)
                        Rectangle {
                            id: mockWindowOld
                            visible: previewAnim.mode === "duo"
                            width: 132; height: 80
                            radius: 16
                            opacity: 0
                            border.color: Qt.alpha(Theme.m3_tertiary, 0.4)
                            border.width: 1
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.88) }
                                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.68) }
                            }

                            Rectangle {
                                width: parent.width; height: 20; radius: 8
                                color: Qt.alpha(Theme.m3_tertiary, 0.35)
                                anchors.top: parent.top
                            }
                        }

                        // النافذة الوهمية الرئيسية (بأسلوب Glassmorphism)
                        Rectangle {
                            id: mockWindow
                            width: 132; height: 80
                            radius: 16
                            anchors.centerIn: parent
                            opacity: 0
                            scale: 1

                            border.color: Qt.alpha(Theme.m3_primary, previewAnim.mode === "border" ? borderPulse.value : 0.65)
                            border.width: previewAnim.mode === "border" ? 2 + borderPulse.value * 3 : 1.5

                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.96) }
                                GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.78) }
                            }

                            Rectangle {
                                width: parent.width; height: 20
                                radius: 8
                                color: Qt.alpha(Theme.m3_primary, 0.35)
                                anchors.top: parent.top

                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter; spacing: 4
                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            width: 6; height: 6; radius: 3
                                            color: index === 0 ? Theme.m3_error : (index === 1 ? Theme.m3_secondary : Theme.m3_primary)
                                            opacity: 0.85
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 8
                                text: tabRoot.previewCategory ? tabRoot.previewCategory.label : ""
                                font.pixelSize: 10
                                font.weight: Font.Black
                                color: Theme.m3_onPrimaryContainer
                                wrapMode: Text.WordWrap
                                width: parent.width - 16
                                horizontalAlignment: Text.AlignHCenter
                            }

                            Rectangle {
                                id: angleDot
                                visible: previewAnim.mode === "angle"
                                width: 10; height: 10; radius: 5
                                color: Theme.m3_tertiary
                                border.color: Theme.m3_surface
                                border.width: 1.5
                                property real rad: tabRoot.previewAngleValue * Math.PI / 180
                                x: parent.width / 2 + Math.cos(rad) * (parent.width / 2 + 8) - width / 2
                                y: parent.height / 2 + Math.sin(rad) * (parent.height / 2 + 8) - height / 2
                            }

                            NumberAnimation { id: borderPulse; property: "value"; target: mockWindow }
                        }

                        // كبسولة معلومات المنحنى والمدة الزمنية
                        Rectangle {
                            anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 8
                            height: 24; radius: 12
                            width: durRow.implicitWidth + 16
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.32)
                            border.width: 1

                            RowLayout {
                                id: durRow
                                anchors.centerIn: parent
                                spacing: 4
                                MaterialSymbol { icon: "timer"; size: 13; color: Theme.m3_tertiary }
                                Text {
                                    text: tabRoot.previewDurationMs + " ms"
                                    font.pixelSize: 10
                                    font.family: "monospace"
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                }
                            }
                        }

                        // كبسولة السرعة والمنحنى أسفل المسرح
                        Rectangle {
                            visible: tabRoot.previewCategory !== null
                            anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.margins: 8
                            height: 22; radius: 11
                            width: infoPillTxt.implicitWidth + 16
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1

                            Text {
                                id: infoPillTxt
                                anchors.centerIn: parent
                                text: tabRoot.previewCategory
                                      ? (tabRoot.previewCategory.speed.toFixed(1) + "× · " + tabRoot.previewCategory.curve)
                                      : ""
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.m3_onSurfaceVariant
                            }
                        }
                    }

                    // ── بطاقة الرسم البياني للمنحنى ──
                    Rectangle {
                        width: 124
                        height: 152
                        radius: 22
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                MaterialSymbol { icon: "show_chart"; size: 14; color: Theme.m3_tertiary }
                                Text {
                                    text: "مسار الحركة"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.fillWidth: true
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 14
                                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.75)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                border.width: 1

                                Canvas {
                                    id: curveCanvas
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)

                                        ctx.strokeStyle = Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                        ctx.lineWidth = 1
                                        ctx.beginPath()
                                        ctx.moveTo(0, height/2); ctx.lineTo(width, height/2)
                                        ctx.moveTo(width/2, 0); ctx.lineTo(width/2, height)
                                        ctx.moveTo(0, 0); ctx.lineTo(0, height); ctx.lineTo(width, height)
                                        ctx.stroke()

                                        var pts = previewAnim.curvePoints
                                        if (!pts || pts.length < 6) return

                                        ctx.strokeStyle = Theme.m3_tertiary
                                        ctx.lineWidth = 2.5
                                        ctx.lineCap = "round"
                                        ctx.lineJoin = "round"
                                        ctx.beginPath()
                                        ctx.moveTo(0, height)
                                        for (var i = 0; i + 5 < pts.length; i += 6) {
                                            ctx.bezierCurveTo(
                                                pts[i]   * width, height - pts[i+1] * height,
                                                pts[i+2] * width, height - pts[i+3] * height,
                                                pts[i+4] * width, height - pts[i+5] * height
                                            )
                                        }
                                        ctx.stroke()

                                        if (previewAnim.running && previewAnim.timeProgress > 0) {
                                            var currentX = previewAnim.timeProgress * width
                                            ctx.strokeStyle = Qt.alpha(Theme.m3_primary, 0.85)
                                            ctx.lineWidth = 1.5
                                            ctx.beginPath()
                                            ctx.moveTo(currentX, 0)
                                            ctx.lineTo(currentX, height)
                                            ctx.stroke()

                                            ctx.fillStyle = Theme.m3_primary
                                            ctx.beginPath()
                                            ctx.arc(currentX, height, 2.8, 0, Math.PI * 2)
                                            ctx.fill()
                                        }
                                    }
                                    Connections {
                                        target: previewAnim
                                        function onCurvePointsChanged() { curveCanvas.requestPaint() }
                                        function onTimeProgressChanged() { curveCanvas.requestPaint() }
                                    }
                                    Component.onCompleted: requestPaint()
                                }
                            }
                        }
                    }
                }

                // ── شريط التحكم بالمعاينة (الفئة + أزرار التشغيل) ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    VerticalOptions {
                        Layout.fillWidth: true
                        title: "الفئة قيد المعاينة"
                        icon: "󰐊"
                        options: tabRoot.categories.map(function(c) { return c.label })
                        values: tabRoot.categories.map(function(c) { return c.key })
                        current: tabRoot.previewCategory ? tabRoot.previewCategory.key : ""
                        onPicked: function(v) {
                            var idx = tabRoot.categoryIndex(v)
                            if (idx !== -1) tabRoot.previewCategory = tabRoot.categories[idx]
                        }
                    }

                    // زر تكرار
                    Rectangle {
                        height: 44
                        radius: loopM.containsPress ? 12 : (tabRoot.previewLoop ? 22 : 16)
                        width: loopRow.implicitWidth + 24
                        color: tabRoot.previewLoop
                               ? Theme.m3_tertiaryContainer
                               : (loopM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                        border.color: tabRoot.previewLoop ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: tabRoot.previewLoop ? 1.5 : 1
                        scale: loopM.containsPress ? 0.95 : 1.0

                        Behavior on color        { ColorAnimation  { duration: 160 } }
                        Behavior on border.color { ColorAnimation  { duration: 160 } }
                        Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: loopRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: "repeat"
                                size: 17
                                filled: tabRoot.previewLoop
                                color: tabRoot.previewLoop ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                            }
                            Text {
                                text: "تكرار"
                                font.pixelSize: 12
                                font.weight: tabRoot.previewLoop ? Font.Black : Font.DemiBold
                                color: tabRoot.previewLoop ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: loopM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                tabRoot.previewLoop = !tabRoot.previewLoop
                                previewAnim.loops = tabRoot.previewLoop ? Animation.Infinite : 1
                            }
                        }
                    }

                    // زر حركة بطيئة
                    Rectangle {
                        height: 44
                        radius: slowM.containsPress ? 12 : (tabRoot.previewSlowMotion ? 22 : 16)
                        width: slowRow.implicitWidth + 24
                        color: tabRoot.previewSlowMotion
                               ? Theme.m3_tertiaryContainer
                               : (slowM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                        border.color: tabRoot.previewSlowMotion ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: tabRoot.previewSlowMotion ? 1.5 : 1
                        scale: slowM.containsPress ? 0.95 : 1.0

                        Behavior on color        { ColorAnimation  { duration: 160 } }
                        Behavior on border.color { ColorAnimation  { duration: 160 } }
                        Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: slowRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: "slow_motion_video"
                                size: 17
                                filled: tabRoot.previewSlowMotion
                                color: tabRoot.previewSlowMotion ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                            }
                            Text {
                                text: "بطيء"
                                font.pixelSize: 12
                                font.weight: tabRoot.previewSlowMotion ? Font.Black : Font.DemiBold
                                color: tabRoot.previewSlowMotion ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: slowM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tabRoot.previewSlowMotion = !tabRoot.previewSlowMotion
                        }
                    }

                    // زر التشغيل الرئيسي (Expressive Pill Button)
                    Rectangle {
                        height: 44
                        radius: playM.pressed ? 14 : 22
                        width: playRow.implicitWidth + 32
                        color: previewAnim.running
                               ? Theme.m3_errorContainer
                               : (playM.pressed ? Qt.alpha(Theme.m3_tertiary, 0.85) : Theme.m3_tertiary)
                        scale: playM.pressed ? 0.94 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 160 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: playRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: previewAnim.running ? "stop" : "play_arrow"
                                size: 19
                                filled: true
                                color: previewAnim.running ? Theme.m3_onErrorContainer : Theme.m3_onTertiary
                            }
                            Text {
                                text: previewAnim.running ? "إيقاف" : "تشغيل"
                                font.pixelSize: 12
                                font.weight: Font.Black
                                color: previewAnim.running ? Theme.m3_onErrorContainer : Theme.m3_onTertiary
                            }
                        }

                        MouseArea {
                            id: playM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: tabRoot.previewCategory !== null && HyprlandConfig.hyprAnimations
                            onClicked: previewAnim.running ? previewAnim.stop() : tabRoot.playPreview(tabRoot.previewCategory)
                        }
                    }
                }

                // ── منطق الحركة (SequentialAnimation) ──
                SequentialAnimation {
                    id: previewAnim
                    property var curvePoints: [0.05, 0.9, 0.1, 1.05, 1, 1]
                    property int duration: 500
                    property string mode: "window"

                    property real startScale: 1.0
                    property real endScale: 1.0
                    property real startX: 0
                    property real endX: 0
                    property real startY: 0
                    property real endY: 0
                    property real startOpacity: 0.0
                    property real endOpacity: 1.0

                    property real angleSweep: 360
                    property real timeProgress: 0

                    onStopped: timeProgress = 0

                    ScriptAction {
                        script: {
                            previewAnim.timeProgress = 0
                            mockWindow.opacity = previewAnim.startOpacity
                            mockWindow.scale = previewAnim.startScale
                            mockWindow.x = mockWindow.parent.width / 2 - mockWindow.width / 2 + previewAnim.startX
                            mockWindow.y = mockWindow.parent.height / 2 - mockWindow.height / 2 + previewAnim.startY

                            tabRoot.previewAngleValue = 0

                            if (previewAnim.mode === "duo") {
                                mockWindowOld.opacity = previewAnim.endOpacity
                                mockWindowOld.x = mockWindow.parent.width / 2 - mockWindowOld.width / 2 - previewAnim.endX
                                mockWindowOld.y = mockWindow.parent.height / 2 - mockWindowOld.height / 2 - previewAnim.endY
                            }
                        }
                    }

                    PauseAnimation { duration: 150 }

                    ParallelAnimation {
                        NumberAnimation { target: previewAnim; property: "timeProgress"; from: 0; to: 1; duration: previewAnim.duration }

                        NumberAnimation { target: mockWindow; property: "opacity"; to: previewAnim.endOpacity; duration: previewAnim.duration; easing.type: Easing.Bezier; easing.bezierCurve: previewAnim.curvePoints }
                        NumberAnimation { target: mockWindow; property: "scale"; to: previewAnim.endScale; duration: previewAnim.duration; easing.type: Easing.Bezier; easing.bezierCurve: previewAnim.curvePoints }
                        NumberAnimation { target: mockWindow; property: "x"; to: mockWindow.parent.width / 2 - mockWindow.width / 2 + previewAnim.endX; duration: previewAnim.duration; easing.type: Easing.Bezier; easing.bezierCurve: previewAnim.curvePoints }
                        NumberAnimation { target: mockWindow; property: "y"; to: mockWindow.parent.height / 2 - mockWindow.height / 2 + previewAnim.endY; duration: previewAnim.duration; easing.type: Easing.Bezier; easing.bezierCurve: previewAnim.curvePoints }

                        NumberAnimation { target: borderPulse; property: "value"; to: 1; duration: previewAnim.duration; easing.type: Easing.Bezier; easing.bezierCurve: previewAnim.curvePoints }
                        NumberAnimation { target: tabRoot; property: "previewAngleValue"; to: previewAnim.angleSweep; duration: previewAnim.duration; easing.type: Easing.Bezier; easing.bezierCurve: previewAnim.curvePoints }

                        NumberAnimation { target: mockWindowOld; property: "opacity"; to: previewAnim.startOpacity; duration: previewAnim.duration }
                        NumberAnimation { target: mockWindowOld; property: "x"; to: mockWindowOld.parent.width / 2 - mockWindowOld.width / 2 + previewAnim.startX; duration: previewAnim.duration }
                        NumberAnimation { target: mockWindowOld; property: "y"; to: mockWindowOld.parent.height / 2 - mockWindowOld.height / 2 + previewAnim.startY; duration: previewAnim.duration }
                    }

                    PauseAnimation { duration: 800 }

                    ParallelAnimation {
                        NumberAnimation { target: previewAnim; property: "timeProgress"; from: 1; to: 0; duration: Math.max(150, previewAnim.duration * 0.75) }

                        NumberAnimation { target: mockWindow; property: "opacity"; to: previewAnim.startOpacity; duration: Math.max(150, previewAnim.duration * 0.75) }
                        NumberAnimation { target: mockWindow; property: "scale"; to: previewAnim.startScale; duration: Math.max(150, previewAnim.duration * 0.75) }
                        NumberAnimation { target: mockWindow; property: "x"; to: mockWindow.parent.width / 2 - mockWindow.width / 2 + previewAnim.startX; duration: Math.max(150, previewAnim.duration * 0.75) }
                        NumberAnimation { target: mockWindow; property: "y"; to: mockWindow.parent.height / 2 - mockWindow.height / 2 + previewAnim.startY; duration: Math.max(150, previewAnim.duration * 0.75) }

                        NumberAnimation { target: borderPulse; property: "value"; to: 0; duration: Math.max(150, previewAnim.duration * 0.75) }
                        NumberAnimation { target: mockWindowOld; property: "opacity"; to: 0; duration: Math.max(150, previewAnim.duration * 0.75) }
                    }
                }
            }

            // =================================================================
            // 3) منحنيات مخصصة — Bezier + Spring (+ M3 Expressive)
            // =================================================================
            ContentCard {
                cardTitle: "منحنيات مخصصة (Bezier & Spring)"
                cardSubtitle: "34 قالباً جاهزاً أو صمّم منحنى Bezier خاصاً بك بالسحب المباشر"
                cardIcon: "gesture"
                cardBadge: AnimationCurves.bezierCurves.length + " مفعّل"
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── بطاقة تطبيق سمة Material 3 Expressive الشاملة ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 68
                    radius: 20
                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.42)
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.35)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_tertiary, 0.18)
                            border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                            border.width: 1
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "auto_awesome"
                                size: 20
                                filled: true
                                color: Theme.m3_tertiary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: "حركة Material 3 Expressive"
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                            Text {
                                text: "نوابض مكانية للحركة + منحنيات ناعمة للشفافية لكل الشجرة دفعة واحدة"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }

                        Rectangle {
                            height: 38
                            radius: m3M.pressed ? 12 : 19
                            width: m3Row.implicitWidth + 24
                            color: m3M.pressed ? Qt.alpha(Theme.m3_tertiary, 0.85) : Theme.m3_tertiary
                            scale: m3M.pressed ? 0.94 : 1.0

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: m3Row
                                anchors.centerIn: parent
                                spacing: 5
                                MaterialSymbol { icon: "check_circle"; size: 15; filled: true; color: Theme.m3_onTertiary }
                                Text { text: "تطبيق"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onTertiary }
                            }
                            MouseArea {
                                id: m3M
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tabRoot.applyM3ExpressiveTheme()
                            }
                        }
                    }
                }

                // ── بطاقة فتح المحرر البصري لمنحنى Bezier جديد ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 64
                    radius: 20
                    color: newCurveM.containsMouse
                           ? Qt.alpha(Theme.m3_primaryContainer, 0.65)
                           : Qt.alpha(Theme.m3_primaryContainer, 0.42)
                    border.color: Qt.alpha(Theme.m3_primary, 0.35)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: Appearance.fast } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_primary, 0.16)
                            border.color: Qt.alpha(Theme.m3_primary, 0.28)
                            border.width: 1
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "draw"
                                size: 20
                                filled: true
                                color: Theme.m3_primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: "محرر منحنى Bezier البصري"
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                            Text {
                                text: "اسحب نقطتي التحكم مباشرة على الرسم وشاهد المعاينة الحية"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }

                        Rectangle {
                            height: 36
                            radius: newCurveM.pressed ? 12 : 18
                            width: newCurveRow.implicitWidth + 22
                            color: Theme.m3_primary
                            scale: newCurveM.pressed ? 0.94 : 1.0

                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: newCurveRow
                                anchors.centerIn: parent
                                spacing: 5
                                MaterialSymbol { icon: "add"; size: 15; iconWeight: 700; color: Theme.m3_onPrimary }
                                Text { text: "منحنى جديد"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimary }
                            }
                            MouseArea {
                                id: newCurveM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tabRoot.openCurveEditor(null, -1)
                            }
                        }
                    }
                }

                // ── قائمة المنحنيات المفعّلة ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 6
                    visible: AnimationCurves.bezierCurves.length > 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        MaterialSymbol { icon: "polyline"; size: 16; color: Theme.m3_primary }
                        Text {
                            text: "منحنياتك المفعّلة"
                            font.pixelSize: 12
                            font.weight: Font.Black
                            color: Theme.m3_primary
                        }
                    }

                    Repeater {
                        model: AnimationCurves.bezierCurves
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            height: 46
                            radius: 15
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 8

                                Rectangle {
                                    width: 26; height: 26; radius: 9
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: modelData.type === "spring" ? "waves" : "timeline"
                                        size: 15
                                        color: Theme.m3_primary
                                    }
                                }

                                Text {
                                    text: modelData.name
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }

                                Text {
                                    text: modelData.type === "spring"
                                          ? ("mass " + modelData.mass + " · stiff " + modelData.stiffness + " · damp " + modelData.dampening)
                                          : (modelData.x1 + ", " + modelData.y1 + ", " + modelData.x2 + ", " + modelData.y2)
                                    font.pixelSize: 11
                                    font.family: "monospace"
                                    color: Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                // زر تعديل بصري لمنحنيات Bezier
                                Rectangle {
                                    visible: modelData.type !== "spring"
                                    width: 30; height: 30; radius: 15
                                    color: editRowM.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.25) : Theme.m3_secondaryContainer
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "edit"
                                        size: 15
                                        color: Theme.m3_onSecondaryContainer
                                    }
                                    MouseArea {
                                        id: editRowM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: tabRoot.openCurveEditor(modelData, index)
                                    }
                                }

                                // زر حذف
                                Rectangle {
                                    width: 30; height: 30; radius: 15
                                    color: delM.containsMouse ? Qt.alpha(Theme.m3_error, 0.25) : Qt.alpha(Theme.m3_errorContainer, 0.75)
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "delete"
                                        size: 15
                                        color: Theme.m3_onErrorContainer
                                    }
                                    MouseArea {
                                        id: delM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AnimationCurves.removeCurve(index)
                                    }
                                }
                            }
                        }
                    }

                    // خط فاصل
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        Layout.bottomMargin: 2
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 0.2; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                            GradientStop { position: 0.8; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }
                }

                // ── مجموعات القوالب الجاهزة ──
                Repeater {
                    model: AnimationCurves.curvePresetGroups
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        spacing: 6

                        Text {
                            text: modelData.title
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: modelData.items
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool added: AnimationCurves.bezierCurves.some(function(c) { return c.name === modelData.name })

                                    height: 32
                                    radius: presetM.containsPress ? 10 : (added ? 16 : 13)
                                    width: presetRow.implicitWidth + 20
                                    color: added
                                           ? Qt.alpha(Theme.m3_primary, 0.18)
                                           : (presetM.containsMouse
                                              ? Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                                              : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52))
                                    border.color: added ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                    border.width: added ? 1.5 : 1
                                    scale: presetM.containsPress ? 0.95 : 1.0

                                    Behavior on color  { ColorAnimation  { duration: 150 } }
                                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        id: presetRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol {
                                            icon: added ? "check" : (modelData.type === "spring" ? "waves" : "add")
                                            size: 13
                                            iconWeight: added ? 700 : 400
                                            color: added ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                        }
                                        Text {
                                            text: modelData.name
                                            font.pixelSize: 11
                                            font.weight: added ? Font.Black : Font.Medium
                                            color: added ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                        }
                                    }
                                    MouseArea {
                                        id: presetM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AnimationCurves.addCurveIfMissing(tabRoot.controller, modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                // خط فاصل
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    Layout.topMargin: 2
                    Layout.bottomMargin: 2
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.2; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 0.8; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // ── نموذج النوابض (Spring) اليدوي ──
                ExpandableCard {
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    headerIcon: "󰚟"
                    headerTitle: "إضافة نابض Spring يدوي"
                    headerSubtitle: "mass · stiffness · dampening"

                    Item { height: 4 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        M3TextField {
                            id: newSpringName
                            Layout.fillWidth: true
                            placeholderText: "اسم النابض (مثال: myCustomSpring)"
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            columnSpacing: 8
                            rowSpacing: 8

                            ColumnLayout {
                                spacing: 4
                                Text { text: "mass"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                M3SpinBox { id: newSpringMass; realFrom: 0.1; realTo: 10; realStepSize: 0.1; decimals: 2; realValue: 1 }
                            }
                            ColumnLayout {
                                spacing: 4
                                Text { text: "stiffness"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                M3SpinBox { id: newSpringStiff; realFrom: 1; realTo: 1000; realStepSize: 5; decimals: 0; realValue: 100 }
                            }
                            ColumnLayout {
                                spacing: 4
                                Text { text: "dampening"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                M3SpinBox { id: newSpringDamp; realFrom: 0; realTo: 200; realStepSize: 1; decimals: 0; realValue: 15 }
                            }
                        }

                        ActionButton {
                            label: "إضافة النابض"
                            icon: "󰐕"
                            colorRole: "primary"
                            onClicked: {
                                if (newSpringName.text.trim() === "") return
                                AnimationCurves.addCurveIfMissing(tabRoot.controller, {
                                    name: newSpringName.text.trim(),
                                    type: "spring",
                                    mass: newSpringMass.realValue,
                                    stiffness: newSpringStiff.realValue,
                                    dampening: newSpringDamp.realValue
                                })
                                newSpringName.text = ""
                                newSpringMass.resetTo(1); newSpringStiff.resetTo(100); newSpringDamp.resetTo(15)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 4) تخصيص شجرة الحركة الكاملة (33 فئة رسمية)
            // =================================================================
            ContentCard {
                cardTitle: "تخصيص شجرة الحركة الكاملة"
                cardSubtitle: "تُكتب في main.lua بصيغة hl.animation({...}) لكل فئة مستقلة"
                cardIcon: "account_tree"
                cardBadge: tabRoot.categories.length + " فئة"
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                opacity: HyprlandConfig.hyprAnimations ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                // ── بطاقة مزامنة وتطبيق الشجرة بالكامل ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    implicitHeight: syncBannerRow.implicitHeight + 20
                    radius: 20
                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.42)
                    border.color: Qt.alpha(Theme.m3_secondary, 0.32)
                    border.width: 1

                    RowLayout {
                        id: syncBannerRow
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: 10
                        anchors.bottomMargin: 10
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                            border.color: Qt.alpha(Theme.m3_secondary, 0.28)
                            border.width: 1

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "sync"
                                size: 20
                                filled: true
                                color: Theme.m3_secondary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: "مزامنة الشجرة مع النظام"
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }

                            Text {
                                text: "تُطبّق التغييرات لحظياً على Hyprland، ويمكنك إعادة دفع جميع الإعدادات دفعة واحدة"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }

                        Rectangle {
                            height: 38
                            radius: applyAllM.pressed ? 12 : 19
                            width: applyAllRow.implicitWidth + 24
                            color: applyAllM.pressed
                                   ? Qt.alpha(Theme.m3_secondary, 0.85)
                                   : Theme.m3_secondary
                            scale: applyAllM.pressed ? 0.94 : 1.0

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: applyAllRow
                                anchors.centerIn: parent
                                spacing: 5

                                MaterialSymbol {
                                    icon: "done_all"
                                    size: 16
                                    iconWeight: 700
                                    color: Theme.m3_onSecondary
                                }

                                Text {
                                    text: "تطبيق الكل"
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_onSecondary
                                }
                            }

                            MouseArea {
                                id: applyAllM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    AnimationCurves.applyAllCurves(tabRoot.controller)
                                    tabRoot.applyAllCategories()
                                }
                            }
                        }
                    }
                }

                // model بالعدد فقط لمنع هدم البطاقات الـ 33 عند أي تعديل
                Repeater {
                    model: tabRoot.categories.length
                    delegate: ExpandableCard {
                        id: catCard
                        required property int index
                        readonly property var modelData: tabRoot.categories[index]

                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        headerIcon: modelData.enabled ? "󰐊" : "󰐎"
                        headerTitle: modelData.label
                        headerSubtitle: modelData.enabled
                                        ? (modelData.speed.toFixed(1) + "× · " + modelData.curve + (modelData.style ? " · " + modelData.style + (modelData.styleParam ? " " + modelData.styleParam : "") : ""))
                                        : "معطّل"
                        opacity: modelData.enabled ? 1.0 : 0.52
                        Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                        Item { height: 4 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // ── شريط التفعيل وزر المعاينة الفورية ──
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                SwitchOption {
                                    Layout.fillWidth: true
                                    title: "تفعيل هذه الفئة"
                                    description: "leaf: " + catCard.modelData.key
                                    icon: "󰐊"
                                    checked: catCard.modelData.enabled
                                    onToggled: function(v) { tabRoot.updateCategory(catCard.index, { enabled: v }) }
                                }

                                Rectangle {
                                    height: 36
                                    radius: prevM.pressed ? 12 : 18
                                    width: prevRow.implicitWidth + 20
                                    visible: catCard.modelData.enabled
                                    color: prevM.containsMouse
                                           ? Theme.m3_tertiary
                                           : Theme.m3_tertiaryContainer
                                    scale: prevM.pressed ? 0.94 : 1.0

                                    Behavior on color  { ColorAnimation  { duration: 150 } }
                                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        id: prevRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        MaterialSymbol {
                                            icon: "play_arrow"
                                            size: 15
                                            filled: true
                                            color: prevM.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                        }
                                        Text {
                                            text: "معاينة"
                                            font.pixelSize: 11
                                            font.weight: Font.Black
                                            color: prevM.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                        }
                                    }

                                    MouseArea {
                                        id: prevM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: tabRoot.playPreview(catCard.modelData)
                                    }
                                }
                            }

                            // ── سلايدر السرعة الخاص بالفئة ──
                            Rectangle {
                                visible: catCard.modelData.enabled
                                Layout.fillWidth: true
                                height: 68
                                radius: 20
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 12

                                    Rectangle {
                                        width: 36; height: 36; radius: 12
                                        color: Qt.alpha(Theme.m3_secondary, 0.14)
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: "speed"
                                            size: 18
                                            filled: true
                                            color: Theme.m3_secondary
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text {
                                                text: "السرعة"
                                                font.pixelSize: 13
                                                font.weight: Font.Bold
                                                color: Theme.m3_onSurface
                                                Layout.fillWidth: true
                                            }
                                            Rectangle {
                                                height: 22
                                                implicitWidth: _catSpdVal.implicitWidth + 12
                                                radius: 11
                                                color: Theme.m3_secondaryContainer
                                                Text {
                                                    id: _catSpdVal
                                                    anchors.centerIn: parent
                                                    text: catCard.modelData.speed.toFixed(1) + "×"
                                                    font.pixelSize: 11
                                                    font.weight: Font.Black
                                                    color: Theme.m3_onSecondaryContainer
                                                }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 32
                                            size: "s"; from: 0; to: 100; stepSize: 1
                                            value: (catCard.modelData.speed - 0.5) / 19.5 * 100
                                            showToolTip: false; scrollEnabled: false
                                            onUserReleased: function(v) {
                                                let s = parseFloat((0.5 + v/100*19.5).toFixed(1))
                                                tabRoot.updateCategory(catCard.index, { speed: s })
                                            }
                                        }
                                    }
                                }
                            }

                            // ── اختيار منحنى الحركة + اختصار المحرر البصري ──
                            RowLayout {
                                Layout.fillWidth: true
                                visible: catCard.modelData.enabled
                                spacing: 8

                                VerticalOptions {
                                    Layout.fillWidth: true
                                    title: "منحنى الحركة (Bezier أو Spring)"
                                    icon: "󰽘"
                                    options: tabRoot.curveNamesCache
                                    values: tabRoot.curveNamesCache
                                    current: catCard.modelData.curve
                                    onPicked: function(v) { tabRoot.updateCategory(catCard.index, { curve: v }) }
                                }

                                Rectangle {
                                    id: quickEditBtn
                                    readonly property int curveIdx: AnimationCurves.indexOfCurve(catCard.modelData.curve)
                                    visible: AnimationCurves.curveTypeOf(catCard.modelData.curve) !== "spring" && curveIdx !== -1
                                    width: 40; height: 40; radius: 14
                                    color: quickEditM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                                    border.color: Qt.alpha(Theme.m3_secondary, 0.3)
                                    border.width: 1
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "edit"
                                        size: 17
                                        color: quickEditM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                    }

                                    MouseArea {
                                        id: quickEditM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (quickEditBtn.curveIdx !== -1)
                                                tabRoot.openCurveEditor(AnimationCurves.bezierCurves[quickEditBtn.curveIdx], quickEditBtn.curveIdx)
                                        }
                                    }
                                }
                            }

                            // ── النمط: أزرار موسّعة تشمل اتجاهات Slide الأربعة ──
                            Rectangle {
                                visible: catCard.modelData.enabled && catCard.modelData.styles.length > 0
                                Layout.fillWidth: true
                                implicitHeight: styleCol.implicitHeight + 20
                                radius: 20
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.36)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24)
                                border.width: 1

                                ColumnLayout {
                                    id: styleCol
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        MaterialSymbol { icon: "style"; size: 16; color: Theme.m3_secondary }
                                        Text {
                                            text: "النمط (Style)"
                                            font.pixelSize: 12
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Repeater {
                                            model: tabRoot.styleChips(catCard.modelData)
                                            delegate: StylePill {
                                                required property var modelData
                                                accentColor: Theme.m3_secondary
                                                label: modelData.label
                                                selected: catCard.modelData.style === modelData.style && (catCard.modelData.styleParam || "") === modelData.styleParam
                                                onPicked: tabRoot.updateCategory(catCard.index, { style: modelData.style, styleParam: modelData.styleParam })
                                            }
                                        }
                                    }
                                }
                            }

                            // ── نسبة% لأنماط popin / slidefade / slidefadevert ──
                            Rectangle {
                                visible: catCard.modelData.enabled && tabRoot.styleParamKind(catCard.modelData) === "percent"
                                Layout.fillWidth: true
                                implicitHeight: pctCol.implicitHeight + 20
                                radius: 20
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.36)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24)
                                border.width: 1

                                ColumnLayout {
                                    id: pctCol
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        MaterialSymbol { icon: "percent"; size: 15; color: Theme.m3_secondary }
                                        Text {
                                            text: "النسبة المئوية"
                                            font.pixelSize: 12
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                            Layout.fillWidth: true
                                        }
                                        Rectangle {
                                            height: 20
                                            implicitWidth: _pctBadge.implicitWidth + 10
                                            radius: 10
                                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                                            Text {
                                                id: _pctBadge
                                                anchors.centerIn: parent
                                                text: (catCard.modelData.styleParam || "—") + "%"
                                                font.pixelSize: 10
                                                font.weight: Font.Black
                                                color: Theme.m3_secondary
                                            }
                                        }
                                    }

                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Repeater {
                                            model: [50, 65, 80, 90, 100]
                                            delegate: StylePill {
                                                required property var modelData
                                                accentColor: Theme.m3_secondary
                                                label: modelData + "%"
                                                selected: catCard.modelData.styleParam === String(modelData)
                                                onPicked: tabRoot.updateCategory(catCard.index, { style: catCard.modelData.style, styleParam: String(modelData) })
                                            }
                                        }
                                        M3TextField {
                                            Layout.preferredWidth: 74
                                            placeholderText: "مخصّص"
                                            text: catCard.modelData.styleParam
                                            onEditingFinished: tabRoot.updateCategory(catCard.index, { style: catCard.modelData.style, styleParam: text })
                                        }
                                    }
                                }
                            }

                            // ── معاينة سطر Lua الناتج ──
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: luaRow.implicitHeight + 14
                                radius: 14
                                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.72)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                border.width: 1

                                RowLayout {
                                    id: luaRow
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    anchors.topMargin: 7
                                    anchors.bottomMargin: 7
                                    spacing: 8

                                    MaterialSymbol {
                                        icon: "code"
                                        size: 14
                                        color: Theme.m3_secondary
                                    }

                                    Text {
                                        text: tabRoot.previewLuaLine(catCard.modelData)
                                        font.pixelSize: 10
                                        font.family: "monospace"
                                        color: Qt.alpha(Theme.m3_onSurface, 0.65)
                                        wrapMode: Text.WrapAnywhere
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }
}