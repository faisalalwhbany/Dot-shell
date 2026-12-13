// ColorPickerPopup.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import qs.themes 1.0
import qs.modules

Rectangle {
    id: root

    // ══════════════════════════════════════
    // ── الخصائص العامة ──
    // ══════════════════════════════════════
    property color resultColor:  Qt.rgba(0, 0.5, 1, 1)
    property color initialColor: Qt.rgba(0, 0.5, 1, 1)
    property var   recentColors: []

    signal accepted(color pickedColor)
    signal cancelled()

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    property int    _inputMode:   0
    property real   _h:           0.6
    property real   _s:           1.0
    property real   _v:           1.0
    property real   _a:           1.0
    property bool   _harmonyOpen: true
    property bool   _tonalOpen:   false
    property string _copiedTag:   ""

    readonly property color _color:       Qt.hsva(_h, _s, _v, _a)
    readonly property color _colorOpaque: Qt.hsva(_h, _s, _v, 1.0)
    property bool _blockSync: false

    property bool isOpen: false

    // reparent إلى أعلى عنصر في الشجرة لضمان الظهور فوق كافة العناصر
    Component.onCompleted: {
        var topItem = parent
        while (topItem && topItem.parent) topItem = topItem.parent
        if (topItem) {
            parent = topItem
            width  = Qt.binding(function() { return parent.width  })
            height = Qt.binding(function() { return parent.height })
            x = 0
            y = 0
        }
    }

    color:   "transparent"
    visible: opacity > 0
    opacity: isOpen ? 1.0 : 0.0
    z:       120

    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

    Timer {
        id: copyResetTimer
        interval: 1500
        onTriggered: root._copiedTag = ""
    }

    // ══════════════════════════════════════
    // ── الدوال المساعدة ──
    // ══════════════════════════════════════
    function openWith(color) {
        initialColor = color
        var hsv = _rgbToHsv(color.r, color.g, color.b)
        _h = hsv.h; _s = hsv.s; _v = hsv.v; _a = color.a
        _inputMode = 0
        isOpen = true
    }

    function _closeDialog() { isOpen = false }

    function _applyChipColor(c) {
        var hsv = _rgbToHsv(c.r, c.g, c.b)
        _h = hsv.h; _s = hsv.s; _v = hsv.v
    }

    function _rgbToHsv(r, g, b) {
        var max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min
        var h = 0, s = max === 0 ? 0 : d / max, v = max
        if (d !== 0) {
            switch (max) {
                case r: h = ((g - b) / d + (g < b ? 6 : 0)) / 6; break
                case g: h = ((b - r) / d + 2) / 6; break
                case b: h = ((r - g) / d + 4) / 6; break
            }
        }
        return { h: h, s: s, v: v }
    }

    function _rgbToHsl(r, g, b) {
        var max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min
        var h = 0, s = 0, l = (max + min) / 2
        if (d !== 0) {
            s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
            switch (max) {
                case r: h = ((g - b) / d + (g < b ? 6 : 0)) / 6; break
                case g: h = ((b - r) / d + 2) / 6; break
                case b: h = ((r - g) / d + 4) / 6; break
            }
        }
        return { h: h, s: s, l: l }
    }

    function _hslToRgb(h, s, l) {
        if (s === 0) return { r: l, g: l, b: l }
        function hue2rgb(p, q, t) {
            if (t < 0) t += 1; if (t > 1) t -= 1
            if (t < 1 / 6) return p + (q - p) * 6 * t
            if (t < 1 / 2) return q
            if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6
            return p
        }
        var q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q
        return { r: hue2rgb(p, q, h + 1 / 3), g: hue2rgb(p, q, h), b: hue2rgb(p, q, h - 1 / 3) }
    }

    function _toHex(c) {
        return ("#" + ("0" + Math.round(c.r * 255).toString(16)).slice(-2)
                    + ("0" + Math.round(c.g * 255).toString(16)).slice(-2)
                    + ("0" + Math.round(c.b * 255).toString(16)).slice(-2)).toUpperCase()
    }

    function _toHexA(c) {
        return _toHex(c) + ("0" + Math.round(c.a * 255).toString(16)).slice(-2).toUpperCase()
    }

    function _toRgbStr(c) {
        return "rgb(%1, %2, %3)".arg(Math.round(c.r * 255)).arg(Math.round(c.g * 255)).arg(Math.round(c.b * 255))
    }

    function _toHslStr(c) {
        var hsl = _rgbToHsl(c.r, c.g, c.b)
        return "hsl(%1, %2%, %3%)".arg(Math.round(hsl.h * 360)).arg(Math.round(hsl.s * 100)).arg(Math.round(hsl.l * 100))
    }

    function _toCssStr(c) {
        if (_a < 1) {
            return "rgba(%1, %2, %3, %4)".arg(Math.round(c.r * 255)).arg(Math.round(c.g * 255)).arg(Math.round(c.b * 255)).arg(Math.round(_a * 100) / 100)
        }
        return _toHex(c).toLowerCase()
    }

    function _clamp01(v) { return Math.max(0, Math.min(1, v)) }
    function _clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
    function _luminance(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b }
    function _contrastRatio(c1, c2) { var l1 = _luminance(c1) + 0.05, l2 = _luminance(c2) + 0.05; return l1 > l2 ? l1 / l2 : l2 / l1 }
    function _wcagLevel(ratio) { if (ratio >= 7) return "AAA"; if (ratio >= 4.5) return "AA"; if (ratio >= 3) return "AA+"; return "Fail" }
    function _wcagColor(ratio) { if (ratio >= 4.5) return Theme.m3_primary; if (ratio >= 3) return "#f59e0b"; return Theme.m3_error }

    function _applyHex(text) {
        if (_blockSync) return
        var hex = text.trim().replace(/^#/, "")
        if (hex.length === 6 || hex.length === 8) {
            var c = Qt.color("#" + hex.substring(0, 6))
            if (c.valid) {
                var hsv = _rgbToHsv(c.r, c.g, c.b)
                _blockSync = true; _h = hsv.h; _s = hsv.s; _v = hsv.v
                if (hex.length === 8) _a = parseInt(hex.substring(6, 8), 16) / 255
                _blockSync = false
            }
        }
    }

    function _applyRGB(r, g, b) {
        if (_blockSync) return
        var hsv = _rgbToHsv(r / 255, g / 255, b / 255)
        _blockSync = true; _h = hsv.h; _s = hsv.s; _v = hsv.v; _blockSync = false
    }

    function _applyHSL(h, s, l) {
        if (_blockSync) return
        var rgb = _hslToRgb(h / 360, s / 100, l / 100)
        var hsv = _rgbToHsv(rgb.r, rgb.g, rgb.b)
        _blockSync = true; _h = hsv.h; _s = hsv.s; _v = hsv.v; _blockSync = false
    }

    function _copyText(text, tag) {
        Quickshell.execDetached(["wl-copy", text])
        _clipHelper.text = text; _clipHelper.selectAll(); _clipHelper.copy()
        if (tag) {
            _copiedTag = tag
            copyResetTimer.restart()
        }
    }

    function _harmonyColor(hueOffset, satMult, valMult) {
        var h = (_h + hueOffset) % 1.0; if (h < 0) h += 1.0
        return Qt.hsva(h, _clamp01(_s * satMult), _clamp01(_v * valMult), 1.0)
    }

    function _tonalColor(tonePct) {
        var hsl = _rgbToHsl(_colorOpaque.r, _colorOpaque.g, _colorOpaque.b)
        var newSat = hsl.s * (tonePct > 0.5 ? (1 - (tonePct - 0.5) * 1.2) : (0.3 + tonePct * 1.4))
        var rgb = _hslToRgb(hsl.h, _clamp01(newSat), tonePct)
        return Qt.rgba(rgb.r, rgb.g, rgb.b, 1.0)
    }

    on_ColorChanged: { if (!_blockSync) resultColor = _color }

    Shortcut {
        sequence: "Escape"; enabled: root.isOpen
        onActivated: { root.cancelled(); root._closeDialog() }
    }
    Shortcut {
        sequence: "Ctrl+C"; enabled: root.isOpen
        onActivated: root._copyText(root._toHex(root._color), "HEX")
    }

    TextEdit { id: _clipHelper; visible: false }

    // ══════════════════════════════════════
    // ── خلفية التعتيم (Scrim) ──
    // ══════════════════════════════════════
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.58)
        MouseArea {
            anchors.fill: parent
            onClicked: { root.cancelled(); root._closeDialog() }
        }
    }

    // ══════════════════════════════════════
    // ── الديالوج الرئيسي (Expressive Color Studio) ──
    // ══════════════════════════════════════
    Rectangle {
        id: _dialog
        width: 392
        height: Math.min(_flick.contentHeight, root.height - 48)
        anchors.centerIn: parent

        radius: 28
        color: Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(root._colorOpaque, 0.42)
        border.width: 1.5
        clip: true

        scale: root.isOpen ? 1.0 : 0.88
        Behavior on scale  { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
            color: "transparent"
            border.color: Qt.rgba(1, 1, 1, 0.08)
            border.width: 1
            z: 5
        }

        // منع إغلاق الديالوج عند الضغط داخله
        MouseArea { anchors.fill: parent }

        Flickable {
            id: _flick
            anchors.fill: parent
            contentWidth:  width
            contentHeight: _mainCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: _flick.contentHeight > _flick.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                width: 5
                contentItem: Rectangle {
                    radius: 2.5
                    color: Qt.alpha(root._colorOpaque, 0.45)
                }
                background: Rectangle { color: "transparent" }
            }

            ColumnLayout {
                id: _mainCol
                width: _flick.width
                spacing: 0

                // ════════════════════════════════
                // ── 1. بطاقة معاينة اللون الرئيسية (Hero Banner) ──
                // ════════════════════════════════
                Rectangle {
                    Layout.fillWidth: true
                    height: 108
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(root._colorOpaque, MaterialColors.isDark ? 0.32 : 0.2) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45) }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        // حاوية Squircle للون المعاينة
                        Rectangle {
                            width: 68; height: 68; radius: 22
                            color: root._color
                            border.color: Qt.rgba(1, 1, 1, 0.28)
                            border.width: 1.5
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: root._a < 1 ? root._toHexA(root._color) : root._toHex(root._color)
                                font.pixelSize: 21
                                font.weight: Font.Black
                                font.family: "monospace"
                                color: Theme.m3_onSurface
                            }

                            // شارات تباين WCAG
                            RowLayout {
                                spacing: 6
                                Repeater {
                                    model: [
                                        { bg: Qt.rgba(1, 1, 1, 1), isLightBg: true  },
                                        { bg: Qt.rgba(0, 0, 0, 1), isLightBg: false }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property real _ratio: root._contrastRatio(root._colorOpaque, modelData.bg)
                                        height: 22
                                        radius: 11
                                        implicitWidth: _wcRow.implicitWidth + 14
                                        color: Qt.alpha(root._wcagColor(_ratio), 0.16)
                                        border.color: Qt.alpha(root._wcagColor(_ratio), 0.45)
                                        border.width: 1

                                        RowLayout {
                                            id: _wcRow
                                            anchors.centerIn: parent
                                            spacing: 4
                                            Rectangle {
                                                width: 8; height: 8; radius: 4
                                                color: modelData.bg
                                                border.color: Qt.rgba(0.5, 0.5, 0.5, 0.5)
                                                border.width: 1
                                            }
                                            Text {
                                                text: root._wcagLevel(_ratio) + " (" + _ratio.toFixed(1) + ")"
                                                font.pixelSize: 9
                                                font.weight: Font.Black
                                                color: root._wcagColor(_ratio)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // زر الإغلاق التعبيري
                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            width: 36; height: 36
                            radius: _cHov.containsPress ? 10 : ( _cHov.containsMouse ? 14 : 18 )
                            scale: _cHov.containsPress ? 0.90 : 1.0
                            color: _cHov.containsMouse ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                            border.color: _cHov.containsMouse ? Qt.alpha(Theme.m3_error, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "close"
                                size: 18
                                rotation: _cHov.containsMouse ? 90 : 0
                                color: _cHov.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant
                                Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                            }

                            MouseArea {
                                id: _cHov
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.cancelled(); root._closeDialog() }
                            }
                        }
                    }
                }

                // ── 2. أزرار النسخ السريع (HEX / RGB / HSL / CSS) ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 10
                    spacing: 6

                    Repeater {
                        model: [
                            { label: "HEX", getVal: function() { return root._toHex(root._color) } },
                            { label: "RGB", getVal: function() { return root._toRgbStr(root._color) } },
                            { label: "HSL", getVal: function() { return root._toHslStr(root._color) } },
                            { label: "CSS", getVal: function() { return root._toCssStr(root._color) } }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCopied: root._copiedTag === modelData.label

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 32
                            radius: cpM.containsPress ? 9 : 16
                            scale: cpM.containsPress ? 0.94 : 1.0
                            color: isCopied
                                   ? Theme.m3_primary
                                   : (cpM.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7))
                            border.color: isCopied ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                MaterialSymbol {
                                    icon: isCopied ? "check" : "content_copy"
                                    size: 13
                                    color: isCopied ? Theme.m3_onPrimary : Theme.m3_primary
                                }
                                Text {
                                    text: isCopied ? root.tr("تم", "OK") : modelData.label
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: isCopied ? Theme.m3_onPrimary : Theme.m3_onSurface
                                }
                            }

                            MouseArea {
                                id: cpM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root._copyText(modelData.getVal(), modelData.label)
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 3. مربع التشبع والإضاءة (SV Canvas) ──
                // ════════════════════════════════
                Item {
                    id: _svBox
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 14
                    height: 220

                    Rectangle { anchors.fill: parent; radius: 22; color: Qt.hsva(root._h, 1, 1, 1) }
                    Rectangle {
                        anchors.fill: parent; radius: 22
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#ffffffff" }
                            GradientStop { position: 1.0; color: "#00ffffff" }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent; radius: 22
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: "#00000000" }
                            GradientStop { position: 1.0; color: "#ff000000" }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent; radius: 22
                        color: "transparent"
                        border.color: Qt.rgba(1, 1, 1, 0.16)
                        border.width: 1
                    }

                    // مؤشر الاختيار الدائري
                    Item {
                        width: 28; height: 28
                        x: root._clamp(root._s * _svBox.width - width / 2, 0, _svBox.width - width)
                        y: root._clamp((1 - root._v) * _svBox.height - height / 2, 0, _svBox.height - height)
                        scale: _svM.pressed ? 1.25 : 1.0
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        Rectangle {
                            anchors.centerIn: parent; width: 28; height: 28; radius: 14
                            color: "transparent"; border.color: "white"; border.width: 2.5
                        }
                        Rectangle {
                            anchors.centerIn: parent; width: 12; height: 12; radius: 6
                            color: root._colorOpaque; border.color: "white"; border.width: 1.5
                        }
                    }

                    MouseArea {
                        id: _svM
                        anchors.fill: parent
                        preventStealing: true
                        cursorShape: Qt.CrossCursor
                        onPressed:         (m) => { root._s = root._clamp01(m.x / width); root._v = root._clamp01(1 - m.y / height) }
                        onPositionChanged: (m) => { if (pressed) { root._s = root._clamp01(m.x / width); root._v = root._clamp01(1 - m.y / height) } }
                    }
                }

                // ════════════════════════════════
                // ── 4. شرائط درجة اللون (Hue) والشفافية (Alpha) ──
                // ════════════════════════════════
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 14
                    spacing: 10

                    // شريط درجة اللون (Hue)
                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Rectangle {
                            width: 24; height: 24; radius: 8
                            color: Qt.alpha(Theme.m3_primary, 0.15)
                            Text { anchors.centerIn: parent; text: "H"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_primary }
                        }

                        Item {
                            id: hueTrack
                            Layout.fillWidth: true
                            height: 32

                            Rectangle {
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                height: 14; radius: 7
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0 / 6; color: Qt.hsva(0 / 6, 1, 1, 1) }
                                    GradientStop { position: 1 / 6; color: Qt.hsva(1 / 6, 1, 1, 1) }
                                    GradientStop { position: 2 / 6; color: Qt.hsva(2 / 6, 1, 1, 1) }
                                    GradientStop { position: 3 / 6; color: Qt.hsva(3 / 6, 1, 1, 1) }
                                    GradientStop { position: 4 / 6; color: Qt.hsva(4 / 6, 1, 1, 1) }
                                    GradientStop { position: 5 / 6; color: Qt.hsva(5 / 6, 1, 1, 1) }
                                    GradientStop { position: 1.0;   color: Qt.hsva(1.0,   1, 1, 1) }
                                }
                            }

                            Rectangle {
                                width: 26; height: 26; radius: 13
                                anchors.verticalCenter: parent.verticalCenter
                                x: root._clamp(root._h * (parent.width - width), 0, parent.width - width)
                                color: Qt.hsva(root._h, 1, 1, 1)
                                border.color: "white"; border.width: 3
                                scale: hueMouse.pressed ? 0.9 : 1.0
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            }

                            MouseArea {
                                id: hueMouse; anchors.fill: parent; preventStealing: true; cursorShape: Qt.PointingHandCursor
                                onPressed:         (m) => root._h = root._clamp01(m.x / width)
                                onPositionChanged: (m) => { if (pressed) root._h = root._clamp01(m.x / width) }
                            }
                        }
                    }

                    // شريط الشفافية (Alpha)
                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Rectangle {
                            width: 24; height: 24; radius: 8
                            color: Qt.alpha(Theme.m3_secondary, 0.15)
                            Text { anchors.centerIn: parent; text: "A"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_secondary }
                        }

                        Item {
                            id: alphaTrack
                            Layout.fillWidth: true
                            height: 32

                            Rectangle {
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                height: 14; radius: 7; clip: true
                                Row {
                                    Repeater {
                                        model: 24
                                        delegate: Rectangle {
                                            required property int index
                                            width: 14; height: 14
                                            color: index % 2 === 0 ? "#b8b8b8" : "#ececec"
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                height: 14; radius: 7
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: Qt.rgba(root._color.r, root._color.g, root._color.b, 0) }
                                    GradientStop { position: 1.0; color: Qt.rgba(root._color.r, root._color.g, root._color.b, 1) }
                                }
                            }

                            Rectangle {
                                width: 26; height: 26; radius: 13
                                anchors.verticalCenter: parent.verticalCenter
                                x: root._clamp(root._a * (parent.width - width), 0, parent.width - width)
                                color: root._colorOpaque
                                border.color: "white"; border.width: 3
                                scale: alphaMouse.pressed ? 0.9 : 1.0
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            }

                            MouseArea {
                                id: alphaMouse; anchors.fill: parent; preventStealing: true; cursorShape: Qt.PointingHandCursor
                                onPressed:         (m) => root._a = root._clamp01(m.x / width)
                                onPositionChanged: (m) => { if (pressed) root._a = root._clamp01(m.x / width) }
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 5. مقارنة اللون القديم / الجديد ──
                // ════════════════════════════════
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 12
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 46; radius: 16
                        color: root.initialColor
                        border.color: Qt.rgba(1, 1, 1, 0.2); border.width: 1

                        ColumnLayout {
                            anchors.centerIn: parent; spacing: 1
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.tr("السابق", "Previous")
                                font.pixelSize: 9; font.weight: Font.Black
                                color: root._luminance(root.initialColor) > 0.5 ? Qt.rgba(0, 0, 0, 0.65) : Qt.rgba(1, 1, 1, 0.75)
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root._toHex(root.initialColor)
                                font.pixelSize: 10; font.family: "monospace"; font.weight: Font.Bold
                                color: root._luminance(root.initialColor) > 0.5 ? Qt.rgba(0, 0, 0, 0.85) : Qt.rgba(1, 1, 1, 0.95)
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.openWith(root.initialColor)
                        }
                    }

                    MaterialSymbol {
                        icon: root.isRtl ? "arrow_back" : "arrow_forward"
                        size: 18
                        color: Theme.m3_onSurfaceVariant
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 46; radius: 16
                        color: root._color
                        border.color: Theme.m3_primary; border.width: 1.5

                        ColumnLayout {
                            anchors.centerIn: parent; spacing: 1
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.tr("الجديد", "Current")
                                font.pixelSize: 9; font.weight: Font.Black
                                color: root._luminance(root._color) > 0.5 ? Qt.rgba(0, 0, 0, 0.65) : Qt.rgba(1, 1, 1, 0.75)
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root._toHex(root._color)
                                font.pixelSize: 10; font.family: "monospace"; font.weight: Font.Bold
                                color: root._luminance(root._color) > 0.5 ? Qt.rgba(0, 0, 0, 0.85) : Qt.rgba(1, 1, 1, 0.95)
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 6. مبدّل أنماط الإدخال المنزلق (HEX / RGB / HSV / HSL) ──
                // ════════════════════════════════
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 12
                    height: 42; radius: 21
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    Rectangle {
                        readonly property real segW: (parent.width - 8) / 4
                        width: segW
                        height: parent.height - 6
                        radius: 18
                        y: 3
                        color: Theme.m3_secondaryContainer
                        border.color: Qt.alpha(Theme.m3_secondary, 0.4)
                        border.width: 1
                        x: root.isRtl
                           ? (parent.width - width - 3 - root._inputMode * (segW + 2))
                           : (3 + root._inputMode * (segW + 2))
                        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 0.45 } }
                    }

                    RowLayout {
                        anchors.fill: parent; anchors.margins: 3; spacing: 2
                        Repeater {
                            model: [
                                { label: "HEX", icon: "tag" },
                                { label: "RGB", icon: "palette" },
                                { label: "HSV", icon: "tonality" },
                                { label: "HSL", icon: "gradient" }
                            ]
                            delegate: Item {
                                required property var modelData
                                required property int index
                                readonly property bool active: root._inputMode === index

                                Layout.fillWidth: true; Layout.fillHeight: true
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 4
                                    MaterialSymbol {
                                        icon: modelData.icon; size: 14; filled: active
                                        color: active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 11
                                        font.weight: active ? Font.Black : Font.Bold
                                        color: active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: root._inputMode = index
                                }
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 7. حقول الإدخال الرقمية المباشرة ──
                // ════════════════════════════════
                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 10
                    height: 52

                    // وضع HEX
                    Rectangle {
                        anchors.fill: parent
                        visible: root._inputMode === 0
                        radius: 15
                        color: hexInp.activeFocus ? Theme.m3_surfaceContainerHighest : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                        border.color: hexInp.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: hexInp.activeFocus ? 1.5 : 1

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8
                            Text { text: "#"; font.pixelSize: 16; font.weight: Font.Black; color: Theme.m3_primary }
                            TextInput {
                                id: hexInp
                                Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.pixelSize: 15; font.weight: Font.Black; font.family: "monospace"
                                color: Theme.m3_onSurface
                                maximumLength: root._a < 1 ? 8 : 6
                                selectByMouse: true
                                text: root._a < 1 ? root._toHexA(root._color).substring(1) : root._toHex(root._color).substring(1)
                                onEditingFinished: root._applyHex(text)
                            }
                        }
                    }

                    // أوضاع القنوات الأربع (RGB / HSV / HSL)
                    RowLayout {
                        anchors.fill: parent
                        visible: root._inputMode > 0
                        spacing: 6

                        property var channelModel: {
                            if (root._inputMode === 1) {
                                return [
                                    { lbl: "R", val: Math.round(root._color.r * 255), max: 255, suf: "",  ch: 0 },
                                    { lbl: "G", val: Math.round(root._color.g * 255), max: 255, suf: "",  ch: 1 },
                                    { lbl: "B", val: Math.round(root._color.b * 255), max: 255, suf: "",  ch: 2 },
                                    { lbl: "A", val: Math.round(root._a * 255),       max: 255, suf: "",  ch: 3 }
                                ]
                            } else if (root._inputMode === 2) {
                                return [
                                    { lbl: "H", val: Math.round(root._h * 360), max: 360, suf: "°", ch: 0 },
                                    { lbl: "S", val: Math.round(root._s * 100), max: 100, suf: "%", ch: 1 },
                                    { lbl: "V", val: Math.round(root._v * 100), max: 100, suf: "%", ch: 2 },
                                    { lbl: "A", val: Math.round(root._a * 100), max: 100, suf: "%", ch: 3 }
                                ]
                            } else {
                                var hsl = root._rgbToHsl(root._color.r, root._color.g, root._color.b)
                                return [
                                    { lbl: "H", val: Math.round(hsl.h * 360), max: 360, suf: "°", ch: 0 },
                                    { lbl: "S", val: Math.round(hsl.s * 100), max: 100, suf: "%", ch: 1 },
                                    { lbl: "L", val: Math.round(hsl.l * 100), max: 100, suf: "%", ch: 2 },
                                    { lbl: "A", val: Math.round(root._a * 100), max: 100, suf: "%", ch: 3 }
                                ]
                            }
                        }

                        Repeater {
                            model: parent.channelModel
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                height: 52; radius: 14
                                color: chInp.activeFocus ? Theme.m3_surfaceContainerHighest : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                                border.color: chInp.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                border.width: chInp.activeFocus ? 1.5 : 1

                                ColumnLayout {
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 0
                                    Text {
                                        text: modelData.lbl
                                        font.pixelSize: 9; font.weight: Font.Black
                                        color: chInp.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                        topPadding: 6
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        TextInput {
                                            id: chInp
                                            Layout.fillWidth: true
                                            font.pixelSize: 13; font.weight: Font.Black; font.family: "monospace"
                                            color: Theme.m3_onSurface
                                            selectByMouse: true
                                            bottomPadding: 6
                                            text: String(modelData.val)
                                            onEditingFinished: {
                                                var n = parseFloat(text)
                                                if (isNaN(n)) return
                                                n = root._clamp(n, 0, modelData.max)
                                                if (root._inputMode === 1) {
                                                    if (modelData.ch === 0) root._applyRGB(n, Math.round(root._color.g * 255), Math.round(root._color.b * 255))
                                                    else if (modelData.ch === 1) root._applyRGB(Math.round(root._color.r * 255), n, Math.round(root._color.b * 255))
                                                    else if (modelData.ch === 2) root._applyRGB(Math.round(root._color.r * 255), Math.round(root._color.g * 255), n)
                                                    else root._a = root._clamp01(n / 255)
                                                } else if (root._inputMode === 2) {
                                                    if (modelData.ch === 0) root._h = root._clamp01(n / 360)
                                                    else if (modelData.ch === 1) root._s = root._clamp01(n / 100)
                                                    else if (modelData.ch === 2) root._v = root._clamp01(n / 100)
                                                    else root._a = root._clamp01(n / 100)
                                                } else {
                                                    var hsl = root._rgbToHsl(root._color.r, root._color.g, root._color.b)
                                                    if (modelData.ch === 0) root._applyHSL(n, Math.round(hsl.s * 100), Math.round(hsl.l * 100))
                                                    else if (modelData.ch === 1) root._applyHSL(Math.round(hsl.h * 360), n, Math.round(hsl.l * 100))
                                                    else if (modelData.ch === 2) root._applyHSL(Math.round(hsl.h * 360), Math.round(hsl.s * 100), n)
                                                    else root._a = root._clamp01(n / 100)
                                                }
                                            }
                                        }
                                        Text {
                                            visible: modelData.suf !== ""
                                            text: modelData.suf
                                            font.pixelSize: 10; font.weight: Font.Bold
                                            color: Theme.m3_onSurfaceVariant
                                            bottomPadding: 6
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 8. التناغمات اللونية (Color Harmonies) ──
                // ════════════════════════════════
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 14
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 12
                        color: _harmHov.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent"
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 8
                            MaterialSymbol { icon: root._harmonyOpen ? "expand_more" : "chevron_right"; size: 17; color: Theme.m3_primary }
                            Text { text: root.tr("التناغمات اللونية", "Color Harmonies"); font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        }
                        MouseArea { id: _harmHov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root._harmonyOpen = !root._harmonyOpen }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 7
                        visible: root._harmonyOpen

                        Repeater {
                            model: [
                                { key: "Complementary", offsets: [0.5] },
                                { key: "Analogous",     offsets: [-0.083, 0.083] },
                                { key: "Triadic",       offsets: [1 / 3, 2 / 3] },
                                { key: "Split-Comp",    offsets: [5 / 12, 7 / 12] },
                                { key: "Tetradic",      offsets: [0.25, 0.5, 0.75] }
                            ]
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true; spacing: 8

                                Text {
                                    text: modelData.key
                                    font.pixelSize: 10; font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.preferredWidth: 88
                                }

                                // اللون الأساسي
                                Rectangle {
                                    width: 32; height: 32; radius: 11
                                    color: root._colorOpaque
                                    border.color: Qt.rgba(1, 1, 1, 0.25); border.width: 1
                                }

                                // الألوان المتناغمة
                                Repeater {
                                    model: modelData.offsets
                                    delegate: Rectangle {
                                        required property real modelData
                                        readonly property color hClr: root._harmonyColor(modelData, 1.0, 1.0)
                                        width: 32; height: 32; radius: 11
                                        color: hClr
                                        border.color: Qt.rgba(1, 1, 1, 0.22); border.width: 1
                                        scale: hChipM.containsPress ? 0.88 : (hChipM.containsMouse ? 1.1 : 1.0)
                                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        ToolTip.visible: hChipM.containsMouse
                                        ToolTip.delay: 350
                                        ToolTip.text: root._toHex(hClr)

                                        MouseArea {
                                            id: hChipM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: root._applyChipColor(hClr)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 9. لوحة الدرجات اللونية (M3 Tonal Palette) ──
                // ════════════════════════════════
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 8
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 12
                        color: _tonHov.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent"
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 8
                            MaterialSymbol { icon: root._tonalOpen ? "expand_more" : "chevron_right"; size: 17; color: Theme.m3_primary }
                            Text { text: root.tr("لوحة الدرجات اللونية", "M3 Tonal Palette"); font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        }
                        MouseArea { id: _tonHov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root._tonalOpen = !root._tonalOpen }
                    }

                    Row {
                        Layout.fillWidth: true; height: 48; spacing: 0
                        visible: root._tonalOpen

                        Repeater {
                            model: [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
                            delegate: Item {
                                required property real modelData
                                required property int  index
                                width: (_dialog.width - 32) / 11; height: 48
                                readonly property color toneColor: root._tonalColor(modelData)
                                readonly property int   toneVal:   Math.round(modelData * 100)

                                Rectangle {
                                    anchors.fill: parent; color: parent.toneColor
                                    topLeftRadius:     index === 0  ? 14 : 0
                                    bottomLeftRadius:  index === 0  ? 14 : 0
                                    topRightRadius:    index === 10 ? 14 : 0
                                    bottomRightRadius: index === 10 ? 14 : 0
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottomMargin: 4
                                    text: parent.toneVal
                                    font.pixelSize: 8; font.weight: Font.Black
                                    color: Qt.alpha(root._luminance(parent.toneColor) > 0.5 ? "black" : "white", 0.7)
                                }
                                MouseArea {
                                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    ToolTip.visible: containsMouse; ToolTip.delay: 350
                                    ToolTip.text: root._toHex(parent.toneColor) + " • Tone " + parent.toneVal
                                    onClicked: root._applyChipColor(parent.toneColor)
                                }
                            }
                        }
                    }
                }

                // ════════════════════════════════
                // ── 10. الألوان الأخيرة ──
                // ════════════════════════════════
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 12
                    spacing: 8
                    visible: root.recentColors.length > 0

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: root.tr("الألوان الأخيرة", "Recent Colors"); font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSurfaceVariant; Layout.fillWidth: true }
                        Text { text: root.recentColors.length + "/6"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                    }

                    Row {
                        spacing: 8
                        Repeater {
                            model: root.recentColors.slice(0, 6)
                            delegate: Rectangle {
                                required property var modelData
                                width: 34; height: 34; radius: 11
                                color: modelData; border.color: Qt.rgba(1, 1, 1, 0.22); border.width: 1
                                scale: _rh.pressed ? 0.88 : (_rh.containsMouse ? 1.1 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                ToolTip.visible: _rh.containsMouse; ToolTip.delay: 350; ToolTip.text: root._toHex(modelData)
                                MouseArea {
                                    id: _rh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root._applyChipColor(modelData)
                                        root._a = modelData.a
                                    }
                                }
                            }
                        }
                    }
                }

                // فاصل
                Rectangle {
                    Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 14
                    height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                }

                // ════════════════════════════════
                // ── 11. أزرار التأكيد والإلغاء ──
                // ════════════════════════════════
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16
                    Layout.topMargin: 12; Layout.bottomMargin: 16
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 46
                        radius: _cm.containsPress ? 12 : 23
                        scale: _cm.containsPress ? 0.95 : 1.0
                        color: _cm.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: root.tr("إلغاء", "Cancel")
                            font.pixelSize: 13; font.weight: Font.Bold
                            color: Theme.m3_onSurface
                        }
                        MouseArea {
                            id: _cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.cancelled(); root._closeDialog() }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 46
                        radius: _om.containsPress ? 12 : 23
                        scale: _om.containsPress ? 0.95 : 1.0
                        color: _om.containsPress ? Qt.darker(root._colorOpaque, 1.18) : (_om.containsMouse ? Qt.darker(root._colorOpaque, 1.06) : root._colorOpaque)
                        border.color: Qt.rgba(1, 1, 1, 0.25); border.width: 1

                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: "check"
                                size: 17
                                iconWeight: 700
                                color: root._luminance(root._colorOpaque) > 0.5 ? Qt.rgba(0, 0, 0, 0.88) : Qt.rgba(1, 1, 1, 0.95)
                            }
                            Text {
                                text: root.tr("تأكيد", "Apply")
                                font.pixelSize: 13; font.weight: Font.Black
                                color: root._luminance(root._colorOpaque) > 0.5 ? Qt.rgba(0, 0, 0, 0.88) : Qt.rgba(1, 1, 1, 0.95)
                            }
                        }

                        MouseArea {
                            id: _om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var arr = root.recentColors.slice()
                                arr = arr.filter(c => c.toString() !== root._color.toString())
                                arr.unshift(root._color)
                                if (arr.length > 6) arr = arr.slice(0, 6)
                                root.recentColors = arr
                                root.resultColor = root._color
                                root.accepted(root._color)
                                root._closeDialog()
                            }
                        }
                    }
                }
            }
        }
    }
}