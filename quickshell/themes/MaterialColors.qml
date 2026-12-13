// MaterialColors.qml
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.components.Settings.Wallpaper


Singleton {
    id: m3colors


    property bool ready: false
    property bool isDark: SettingsManager.themeIsDark
    onIsDarkChanged: {
        SettingsManager.themeIsDark = isDark
        _applyPalette()
    }

    property string themeName: isDark ? "colorsDark" : "colorsLight"
    property string filePath: Quickshell.env("HOME") + "/.config/quickshell/themes/" + themeName + ".json"
    property alias colors: colorsJsonAdapter

    // ── نسخة احتياطية من آخر ألوان Matugen المحمّلة من الملف ──
    property var _matugenCache: ({})

    // ── ألوان الباليت المخصص (light / dark) ──
    property var _customDark:  null
    property var _customLight: null

    // ✅ [1] حفظ اللون المخصص بشكل دائم عبر SettingsManager
    property string savedCustomColor: SettingsManager.customThemeColor
    onSavedCustomColorChanged: SettingsManager.customThemeColor = savedCustomColor


    function toggleTheme() {
        isDark = !isDark
        Quickshell.execDetached([
            "gsettings", "set",
            "org.gnome.desktop.interface",
            "color-scheme",
            isDark ? "prefer-dark" : "prefer-light"
        ])
    }


    Connections {
        target: StaticPalettes
        function onSelectedPaletteChanged() { m3colors._applyPalette() }
    }



    // ══════════════════════════════════════════════════════════════
    // ── Custom Color – M3 Tonal Palette Generator ──
    // ══════════════════════════════════════════════════════════════


    function setCustomColor(hexOrColor) {
        var c = (typeof hexOrColor === "string") ? Qt.color(hexOrColor) : hexOrColor
        if (!c.valid) return
        var hsl = _rgbToHsl(c.r, c.g, c.b)
        _customLight = _buildM3Palette(hsl.h, hsl.s, false)
        _customDark  = _buildM3Palette(hsl.h, hsl.s, true)
        savedCustomColor = c.toString()  // ✅ [3] حفظ اللون
        if (StaticPalettes.selectedPalette === "custom")
            _applyPalette()
    }


    // ── تحويل RGB → HSL ──
    function _rgbToHsl(r, g, b) {
        var max = Math.max(r, g, b), min = Math.min(r, g, b)
        var h = 0, s = 0, l = (max + min) / 2
        if (max !== min) {
            var d = max - min
            s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
            switch (max) {
                case r: h = ((g - b) / d + (g < b ? 6 : 0)) / 6; break
                case g: h = ((b - r) / d + 2) / 6;               break
                case b: h = ((r - g) / d + 4) / 6;               break
            }
        }
        return { h: h, s: s, l: l }
    }


    // ── تحويل HSL → Hex ──
    function _hsl(h, s, l) {
        h = ((h % 1) + 1) % 1
        if      (l >= 0.96 || l <= 0.04) s = Math.min(s, 0.15)
        else if (l >= 0.90 || l <= 0.10) s = Math.min(s, 0.35)
        else if (l >= 0.82 || l <= 0.18) s = Math.min(s, 0.55)


        if (s === 0) {
            var v = Math.round(l * 255)
            var hex = v.toString(16)
            if (hex.length === 1) hex = "0" + hex
            return "#" + hex + hex + hex
        }
        function h2rgb(p, q, t) {
            t = ((t % 1) + 1) % 1
            if (t < 1/6) return p + (q - p) * 6 * t
            if (t < 1/2) return q
            if (t < 2/3) return p + (q - p) * (2/3 - t) * 6
            return p
        }
        var q = l < 0.5 ? l * (1 + s) : l + s - l * s
        var p = 2 * l - q
        var r = h2rgb(p, q, h + 1/3)
        var g = h2rgb(p, q, h)
        var b = h2rgb(p, q, h - 1/3)
        function toHex(x) { return ("0" + Math.round(x * 255).toString(16)).slice(-2) }
        return "#" + toHex(r) + toHex(g) + toHex(b)
    }


    // ── بناء كامل توكنات M3 من هيو وتشبع المصدر ──
    function _buildM3Palette(srcH, srcS, dark) {
        var pH = srcH
        var sH = srcH + (30  / 360)
        var tH = srcH + (60  / 360)
        var nH = srcH


        var pS  = Math.min(srcS,        0.92)
        var sS  = Math.min(srcS * 0.40, 0.40)
        var tS  = Math.min(srcS * 0.50, 0.50)
        var nS  = Math.min(srcS * 0.06, 0.06)
        var nvS = Math.min(srcS * 0.12, 0.12)


        var _h = m3colors._hsl


        var T = {
            0:   0.00,  4:  0.04,  6:  0.06, 10:  0.09,
            12:  0.11, 17:  0.16, 20:  0.18, 22:  0.20,
            24:  0.22, 25:  0.23, 30:  0.27, 40:  0.36,
            50:  0.50, 60:  0.60, 70:  0.69, 80:  0.78,
            87:  0.85, 90:  0.88, 92:  0.91, 94:  0.93,
            95:  0.94, 96:  0.96, 98:  0.97, 99:  0.98,
            100: 1.00
        }


        var err = dark ? {
            error: "#ffb4ab", on_error: "#690005",
            error_container: "#93000a", on_error_container: "#ffdad6"
        } : {
            error: "#ba1a1a", on_error: "#ffffff",
            error_container: "#ffdad6", on_error_container: "#410002"
        }


        if (dark) {
            return {
                primary:                    _h(pH, pS, T[80]),
                on_primary:                 _h(pH, pS, T[20]),
                primary_container:          _h(pH, pS, T[30]),
                on_primary_container:       _h(pH, pS, T[90]),
                secondary:                  _h(sH, sS, T[80]),
                on_secondary:               _h(sH, sS, T[20]),
                secondary_container:        _h(sH, sS, T[30]),
                on_secondary_container:     _h(sH, sS, T[90]),
                tertiary:                   _h(tH, tS, T[80]),
                on_tertiary:                _h(tH, tS, T[20]),
                tertiary_container:         _h(tH, tS, T[30]),
                on_tertiary_container:      _h(tH, tS, T[90]),
                error:                      err.error,
                on_error:                   err.on_error,
                error_container:            err.error_container,
                on_error_container:         err.on_error_container,
                background:                 _h(nH, nS, T[6]),
                on_background:              _h(nH, nS, T[90]),
                surface:                    _h(nH, nS, T[6]),
                on_surface:                 _h(nH, nS, T[90]),
                surface_variant:            _h(nH, nvS, T[30]),
                on_surface_variant:         _h(nH, nvS, T[80]),
                outline:                    _h(nH, nvS, T[60]),
                outline_variant:            _h(nH, nvS, T[30]),
                inverse_surface:            _h(nH, nS, T[90]),
                inverse_on_surface:         _h(nH, nS, T[20]),
                inverse_primary:            _h(pH, pS, T[40]),
                surface_tint:               _h(pH, pS, T[80]),
                surface_dim:                _h(nH, nS, T[6]),
                surface_bright:             _h(nH, nS, T[24]),
                surface_container_lowest:   _h(nH, nS, T[4]),
                surface_container_low:      _h(nH, nS, T[10]),
                surface_container:          _h(nH, nS, T[12]),
                surface_container_high:     _h(nH, nS, T[17]),
                surface_container_highest:  _h(nH, nS, T[22]),
                scrim:                      "#000000",
                shadow:                     "#000000",
                source_color:               _h(pH, pS, T[40]),
                primary_fixed:              _h(pH, pS, T[90]),
                primary_fixed_dim:          _h(pH, pS, T[80]),
                on_primary_fixed:           _h(pH, pS, T[10]),
                on_primary_fixed_variant:   _h(pH, pS, T[30]),
                secondary_fixed:            _h(sH, sS, T[90]),
                secondary_fixed_dim:        _h(sH, sS, T[80]),
                on_secondary_fixed:         _h(sH, sS, T[10]),
                on_secondary_fixed_variant: _h(sH, sS, T[30]),
                tertiary_fixed:             _h(tH, tS, T[90]),
                tertiary_fixed_dim:         _h(tH, tS, T[80]),
                on_tertiary_fixed:          _h(tH, tS, T[10]),
                on_tertiary_fixed_variant:  _h(tH, tS, T[30]),
            }
        } else {
            return {
                primary:                    _h(pH, pS, T[40]),
                on_primary:                 _h(pH, pS, T[100]),
                primary_container:          _h(pH, pS, T[90]),
                on_primary_container:       _h(pH, pS, T[10]),
                secondary:                  _h(sH, sS, T[40]),
                on_secondary:               _h(sH, sS, T[100]),
                secondary_container:        _h(sH, sS, T[90]),
                on_secondary_container:     _h(sH, sS, T[10]),
                tertiary:                   _h(tH, tS, T[40]),
                on_tertiary:                _h(tH, tS, T[100]),
                tertiary_container:         _h(tH, tS, T[90]),
                on_tertiary_container:      _h(tH, tS, T[10]),
                error:                      err.error,
                on_error:                   err.on_error,
                error_container:            err.error_container,
                on_error_container:         err.on_error_container,
                background:                 _h(nH, nS, T[99]),
                on_background:              _h(nH, nS, T[10]),
                surface:                    _h(nH, nS, T[99]),
                on_surface:                 _h(nH, nS, T[10]),
                surface_variant:            _h(nH, nvS, T[90]),
                on_surface_variant:         _h(nH, nvS, T[30]),
                outline:                    _h(nH, nvS, T[50]),
                outline_variant:            _h(nH, nvS, T[80]),
                inverse_surface:            _h(nH, nS, T[20]),
                inverse_on_surface:         _h(nH, nS, T[95]),
                inverse_primary:            _h(pH, pS, T[80]),
                surface_tint:               _h(pH, pS, T[40]),
                surface_dim:                _h(nH, nS, T[87]),
                surface_bright:             _h(nH, nS, T[98]),
                surface_container_lowest:   _h(nH, nS, T[100]),
                surface_container_low:      _h(nH, nS, T[96]),
                surface_container:          _h(nH, nS, T[94]),
                surface_container_high:     _h(nH, nS, T[92]),
                surface_container_highest:  _h(nH, nS, T[90]),
                scrim:                      "#000000",
                shadow:                     "#000000",
                source_color:               _h(pH, pS, T[40]),
                primary_fixed:              _h(pH, pS, T[90]),
                primary_fixed_dim:          _h(pH, pS, T[80]),
                on_primary_fixed:           _h(pH, pS, T[10]),
                on_primary_fixed_variant:   _h(pH, pS, T[30]),
                secondary_fixed:            _h(sH, sS, T[90]),
                secondary_fixed_dim:        _h(sH, sS, T[80]),
                on_secondary_fixed:         _h(sH, sS, T[10]),
                on_secondary_fixed_variant: _h(sH, sS, T[30]),
                tertiary_fixed:             _h(tH, tS, T[90]),
                tertiary_fixed_dim:         _h(tH, tS, T[80]),
                on_tertiary_fixed:          _h(tH, tS, T[10]),
                on_tertiary_fixed_variant:  _h(tH, tS, T[30]),
            }
        }
    }


    function _cacheMatugen() {
        const a = colorsJsonAdapter
        _matugenCache = {
            primary:                    a.primary,
            on_primary:                 a.on_primary,
            primary_container:          a.primary_container,
            on_primary_container:       a.on_primary_container,
            secondary:                  a.secondary,
            on_secondary:               a.on_secondary,
            secondary_container:        a.secondary_container,
            on_secondary_container:     a.on_secondary_container,
            tertiary:                   a.tertiary,
            on_tertiary:                a.on_tertiary,
            tertiary_container:         a.tertiary_container,
            on_tertiary_container:      a.on_tertiary_container,
            error:                      a.error,
            on_error:                   a.on_error,
            error_container:            a.error_container,
            on_error_container:         a.on_error_container,
            background:                 a.background,
            on_background:              a.on_background,
            surface:                    a.surface,
            on_surface:                 a.on_surface,
            surface_variant:            a.surface_variant,
            on_surface_variant:         a.on_surface_variant,
            outline:                    a.outline,
            outline_variant:            a.outline_variant,
            inverse_surface:            a.inverse_surface,
            inverse_on_surface:         a.inverse_on_surface,
            inverse_primary:            a.inverse_primary,
            surface_tint:               a.surface_tint,
            surface_dim:                a.surface_dim,
            surface_bright:             a.surface_bright,
            surface_container_lowest:   a.surface_container_lowest,
            surface_container_low:      a.surface_container_low,
            surface_container:          a.surface_container,
            surface_container_high:     a.surface_container_high,
            surface_container_highest:  a.surface_container_highest,
            scrim:                      a.scrim,
            shadow:                     a.shadow,
            source_color:               a.source_color,
            primary_fixed:              a.primary_fixed,
            primary_fixed_dim:          a.primary_fixed_dim,
            on_primary_fixed:           a.on_primary_fixed,
            on_primary_fixed_variant:   a.on_primary_fixed_variant,
            secondary_fixed:            a.secondary_fixed,
            secondary_fixed_dim:        a.secondary_fixed_dim,
            on_secondary_fixed:         a.on_secondary_fixed,
            on_secondary_fixed_variant: a.on_secondary_fixed_variant,
            tertiary_fixed:             a.tertiary_fixed,
            tertiary_fixed_dim:         a.tertiary_fixed_dim,
            on_tertiary_fixed:          a.on_tertiary_fixed,
            on_tertiary_fixed_variant:  a.on_tertiary_fixed_variant,
        }
    }


    function _writeToAdapter(p) {
        const a = colorsJsonAdapter
        a.primary                    = p.primary
        a.on_primary                 = p.on_primary
        a.primary_container          = p.primary_container
        a.on_primary_container       = p.on_primary_container
        a.secondary                  = p.secondary
        a.on_secondary               = p.on_secondary
        a.secondary_container        = p.secondary_container
        a.on_secondary_container     = p.on_secondary_container
        a.tertiary                   = p.tertiary
        a.on_tertiary                = p.on_tertiary
        a.tertiary_container         = p.tertiary_container
        a.on_tertiary_container      = p.on_tertiary_container
        a.error                      = p.error
        a.on_error                   = p.on_error
        a.error_container            = p.error_container
        a.on_error_container         = p.on_error_container
        a.background                 = p.background
        a.on_background              = p.on_background
        a.surface                    = p.surface
        a.on_surface                 = p.on_surface
        a.surface_variant            = p.surface_variant
        a.on_surface_variant         = p.on_surface_variant
        a.outline                    = p.outline
        a.outline_variant            = p.outline_variant
        a.inverse_surface            = p.inverse_surface
        a.inverse_on_surface         = p.inverse_on_surface
        a.inverse_primary            = p.inverse_primary
        a.surface_tint               = p.surface_tint
        a.surface_dim                = p.surface_dim
        a.surface_bright             = p.surface_bright
        a.surface_container_lowest   = p.surface_container_lowest
        a.surface_container_low      = p.surface_container_low
        a.surface_container          = p.surface_container
        a.surface_container_high     = p.surface_container_high
        a.surface_container_highest  = p.surface_container_highest
        a.scrim                      = p.scrim
        a.shadow                     = p.shadow
        a.source_color               = p.source_color
        a.primary_fixed              = p.primary_fixed
        a.primary_fixed_dim          = p.primary_fixed_dim
        a.on_primary_fixed           = p.on_primary_fixed
        a.on_primary_fixed_variant   = p.on_primary_fixed_variant
        a.secondary_fixed            = p.secondary_fixed
        a.secondary_fixed_dim        = p.secondary_fixed_dim
        a.on_secondary_fixed         = p.on_secondary_fixed
        a.on_secondary_fixed_variant = p.on_secondary_fixed_variant
        a.tertiary_fixed             = p.tertiary_fixed
        a.tertiary_fixed_dim         = p.tertiary_fixed_dim
        a.on_tertiary_fixed          = p.on_tertiary_fixed
        a.on_tertiary_fixed_variant  = p.on_tertiary_fixed_variant
    }


    function _applyPalette() {
        const id = StaticPalettes.selectedPalette


        // ── ديناميكي (Matugen) ──
        if (id === "") {
            if (Object.keys(_matugenCache).length > 0)
                _writeToAdapter(_matugenCache)
            return
        }


        // ── مخصص (Custom Color) ──
        if (id === "custom") {
            const p = isDark ? _customDark : _customLight
            if (p) _writeToAdapter(p)
            return
        }


        // ── باليت ثابت من StaticPalettes ──
        const p = StaticPalettes.getPalette(id, isDark)
        if (!p) return
        _writeToAdapter(p)
    }


    FileView {
        id: colorsFileView
        path: m3colors.filePath
        watchChanges: true
        onLoaded: {
            m3colors.ready = true
            m3colors._cacheMatugen()
            const sel = StaticPalettes.selectedPalette
            // ✅ [4] استعادة اللون المخصص عند بدء التشغيل
            if (sel === "custom" && m3colors.savedCustomColor !== "") {
                m3colors.setCustomColor(m3colors.savedCustomColor)
            } else if (sel !== "" && sel !== "custom") {
                m3colors._applyPalette()
            }
            // Matugen (sel === ""): JsonAdapter يقرأ الملف مباشرة، لا حاجة لشيء
        }
        onFileChanged: colorsFileView.reload()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                console.warn("MaterialColors: colors.json not found")
            else
                console.error("MaterialColors: failed to load colors.json:", error)
        }


        JsonAdapter {
            id: colorsJsonAdapter


            property string background:                 "#131313"
            property string error:                      "#ffb4ab"
            property string error_container:            "#93000a"
            property string inverse_on_surface:         "#303030"
            property string inverse_primary:            "#00677f"
            property string inverse_surface:            "#e2e2e2"
            property string on_background:              "#e2e2e2"
            property string on_error:                   "#690005"
            property string on_error_container:         "#ffdad6"
            property string on_primary:                 "#003543"
            property string on_primary_container:       "#b7eaff"
            property string on_primary_fixed:           "#001f28"
            property string on_primary_fixed_variant:   "#004e60"
            property string on_secondary:               "#1e333b"
            property string on_secondary_container:     "#cfe6f1"
            property string on_secondary_fixed:         "#071e26"
            property string on_secondary_fixed_variant: "#344a52"
            property string on_surface:                 "#e2e2e2"
            property string on_surface_variant:         "#c6c6c6"
            property string on_tertiary:                "#2c2e4d"
            property string on_tertiary_container:      "#e0e0ff"
            property string on_tertiary_fixed:          "#171937"
            property string on_tertiary_fixed_variant:  "#424465"
            property string outline:                    "#919191"
            property string outline_variant:            "#474747"
            property string primary:                    "#5cd5fb"
            property string primary_container:          "#004e60"
            property string primary_fixed:              "#b7eaff"
            property string primary_fixed_dim:          "#5cd5fb"
            property string scrim:                      "#000000"
            property string secondary:                  "#b3cad4"
            property string secondary_container:        "#344a52"
            property string secondary_fixed:            "#cfe6f1"
            property string secondary_fixed_dim:        "#b3cad4"
            property string shadow:                     "#000000"
            property string source_color:               "#829aa4"
            property string surface:                    "#131313"
            property string surface_bright:             "#393939"
            property string surface_container:          "#1f1f1f"
            property string surface_container_high:     "#2a2a2a"
            property string surface_container_highest:  "#353535"
            property string surface_container_low:      "#1b1b1b"
            property string surface_container_lowest:   "#0e0e0e"
            property string surface_dim:                "#131313"
            property string surface_tint:               "#5cd5fb"
            property string surface_variant:            "#474747"
            property string tertiary:                   "#c3c3eb"
            property string tertiary_container:         "#424465"
            property string tertiary_fixed:             "#e0e0ff"
            property string tertiary_fixed_dim:         "#c3c3eb"
        }
    }


    function reload() { colorsFileView.reload() }
}