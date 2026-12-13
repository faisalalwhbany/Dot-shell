// StatusBarIconStyles.qml
pragma Singleton
import QtQuick

QtObject {
    id: root

    // المعرّف الافتراضي عند عدم وجود إعداد محفوظ
    readonly property string defaultStyleId: "minimal"
    readonly property string defaultIconPack: "material"

    // ══════════ قائمة التصاميم المتاحة (جاهزة لواجهة الإعدادات) ══════════
    readonly property var presets: [
        {
            id: "minimal",
            nameAr: "بسيط",
            nameEn: "Minimal",
            descriptionAr: "التصميم النظيف الشفاف مع تأثير تمرير ناعم",
            previewIcon: "auto_awesome",

            // إعدادات Chip
            chipWidth: 22,
            chipHeight: 22,
            chipRadius: 11,
            chipBgOpacity: 0.0,
            chipOffBgOpacity: 0.0,
            chipHoverOpacity: 0.14,
            chipBorderWidth: 0,
            chipBorderOpacity: 0.0,
            chipScaleHover: 1.06,
            chipScalePress: 0.88,
            showAccentBar: false,

            // إعدادات Metric
            metricHeight: 22,
            metricRadius: 11,
            metricPaddingH: 8,
            metricSpacing: 3,
            metricBgOpacity: 0.0,
            metricHoverOpacity: 0.14,
            metricBorderWidth: 0,
            metricBorderOpacity: 0.0,

            // الأيقونة والنص
            iconSize: 16,
            iconWeight: 500,
            filledMode: "state",        // "state" | "always" | "never"
            fontSize: 11,
            fontWeight: Font.DemiBold,
            colorMode: "accent",        // "accent" | "monochrome" | "solid"

            // التخطيط والفاصل
            rowSpacing: 5,
            dividerStyle: "line",       // "line" | "dot" | "none"
            dividerHeight: 14,
            dividerOpacity: 0.25
        },
        {
            id: "m3_tonal",
            nameAr: "ماتيريال تونال",
            nameEn: "M3 Tonal",
            descriptionAr: "شرائح دائرية بخلفية لونية هادئة متناغمة مع الحالة",
            previewIcon: "palette",

            chipWidth: 24,
            chipHeight: 24,
            chipRadius: 12,
            chipBgOpacity: 0.16,
            chipOffBgOpacity: 0.06,
            chipHoverOpacity: 0.26,
            chipBorderWidth: 0,
            chipBorderOpacity: 0.0,
            chipScaleHover: 1.05,
            chipScalePress: 0.90,
            showAccentBar: false,

            metricHeight: 24,
            metricRadius: 12,
            metricPaddingH: 10,
            metricSpacing: 4,
            metricBgOpacity: 0.13,
            metricHoverOpacity: 0.22,
            metricBorderWidth: 0,
            metricBorderOpacity: 0.0,

            iconSize: 15,
            iconWeight: 500,
            filledMode: "state",
            fontSize: 11,
            fontWeight: Font.DemiBold,
            colorMode: "accent",

            rowSpacing: 5,
            dividerStyle: "line",
            dividerHeight: 14,
            dividerOpacity: 0.22
        },
        {
            id: "m3_expressive",
            nameAr: "ماتيريال تعبيري",
            nameEn: "M3 Expressive",
            descriptionAr: "حواف مربعة ناعمة (Squircle) ووزن أيقونات بارز وتفاعل حيوي",
            previewIcon: "shapes",

            chipWidth: 25,
            chipHeight: 24,
            chipRadius: 8,
            chipBgOpacity: 0.20,
            chipOffBgOpacity: 0.08,
            chipHoverOpacity: 0.30,
            chipBorderWidth: 1,
            chipBorderOpacity: 0.18,
            chipScaleHover: 1.09,
            chipScalePress: 0.86,
            showAccentBar: false,

            metricHeight: 24,
            metricRadius: 8,
            metricPaddingH: 10,
            metricSpacing: 4,
            metricBgOpacity: 0.16,
            metricHoverOpacity: 0.26,
            metricBorderWidth: 1,
            metricBorderOpacity: 0.14,

            iconSize: 16,
            iconWeight: 600,
            filledMode: "always",
            fontSize: 11,
            fontWeight: Font.Bold,
            colorMode: "accent",

            rowSpacing: 6,
            dividerStyle: "dot",
            dividerHeight: 4,
            dividerOpacity: 0.40
        },
        {
            id: "outlined",
            nameAr: "محدد بإطار",
            nameEn: "Outlined",
            descriptionAr: "إطار رفيع أنيق مع أيقونات مفرغة بدون امتلاء",
            previewIcon: "crop_square",

            chipWidth: 24,
            chipHeight: 24,
            chipRadius: 12,
            chipBgOpacity: 0.0,
            chipOffBgOpacity: 0.0,
            chipHoverOpacity: 0.12,
            chipBorderWidth: 1,
            chipBorderOpacity: 0.45,
            chipScaleHover: 1.05,
            chipScalePress: 0.90,
            showAccentBar: false,

            metricHeight: 24,
            metricRadius: 12,
            metricPaddingH: 10,
            metricSpacing: 4,
            metricBgOpacity: 0.0,
            metricHoverOpacity: 0.12,
            metricBorderWidth: 1,
            metricBorderOpacity: 0.35,

            iconSize: 15,
            iconWeight: 400,
            filledMode: "never",
            fontSize: 11,
            fontWeight: Font.Medium,
            colorMode: "accent",

            rowSpacing: 6,
            dividerStyle: "none",
            dividerHeight: 0,
            dividerOpacity: 0.0
        },
        {
            id: "pill_solid",
            nameAr: "كبسولات ممتلئة",
            nameEn: "Solid Pills",
            descriptionAr: "تباين عالٍ مع خلفية ملونة واضحة للعناصر النشطة",
            previewIcon: "pill",

            chipWidth: 24,
            chipHeight: 22,
            chipRadius: 11,
            chipBgOpacity: 0.92,
            chipOffBgOpacity: 0.10,
            chipHoverOpacity: 1.0,
            chipBorderWidth: 0,
            chipBorderOpacity: 0.0,
            chipScaleHover: 1.06,
            chipScalePress: 0.90,
            showAccentBar: false,

            metricHeight: 22,
            metricRadius: 11,
            metricPaddingH: 10,
            metricSpacing: 4,
            metricBgOpacity: 0.18,
            metricHoverOpacity: 0.28,
            metricBorderWidth: 0,
            metricBorderOpacity: 0.0,

            iconSize: 14,
            iconWeight: 600,
            filledMode: "always",
            fontSize: 11,
            fontWeight: Font.Bold,
            colorMode: "solid",

            rowSpacing: 6,
            dividerStyle: "line",
            dividerHeight: 12,
            dividerOpacity: 0.20
        },
        {
            id: "underline",
            nameAr: "مؤشر سفلي",
            nameEn: "Underline Accent",
            descriptionAr: "أيقونات نظيفة مع شريط سفلي صغير يبرز الحالة النشطة",
            previewIcon: "horizontal_rule",

            chipWidth: 22,
            chipHeight: 24,
            chipRadius: 6,
            chipBgOpacity: 0.0,
            chipOffBgOpacity: 0.0,
            chipHoverOpacity: 0.10,
            chipBorderWidth: 0,
            chipBorderOpacity: 0.0,
            chipScaleHover: 1.05,
            chipScalePress: 0.90,
            showAccentBar: true,

            metricHeight: 24,
            metricRadius: 6,
            metricPaddingH: 8,
            metricSpacing: 3,
            metricBgOpacity: 0.0,
            metricHoverOpacity: 0.10,
            metricBorderWidth: 0,
            metricBorderOpacity: 0.0,

            iconSize: 16,
            iconWeight: 500,
            filledMode: "state",
            fontSize: 11,
            fontWeight: Font.DemiBold,
            colorMode: "accent",

            rowSpacing: 5,
            dividerStyle: "line",
            dividerHeight: 14,
            dividerOpacity: 0.25
        },
        {
            id: "monochrome",
            nameAr: "أحادي اللون",
            nameEn: "Monochrome",
            descriptionAr: "مظهر هادئ بلون السطح مع إبراز حالات التنبيه والخطر فقط",
            previewIcon: "contrast",

            chipWidth: 22,
            chipHeight: 22,
            chipRadius: 11,
            chipBgOpacity: 0.0,
            chipOffBgOpacity: 0.0,
            chipHoverOpacity: 0.12,
            chipBorderWidth: 0,
            chipBorderOpacity: 0.0,
            chipScaleHover: 1.05,
            chipScalePress: 0.90,
            showAccentBar: false,

            metricHeight: 22,
            metricRadius: 11,
            metricPaddingH: 8,
            metricSpacing: 3,
            metricBgOpacity: 0.0,
            metricHoverOpacity: 0.12,
            metricBorderWidth: 0,
            metricBorderOpacity: 0.0,

            iconSize: 16,
            iconWeight: 450,
            filledMode: "state",
            fontSize: 11,
            fontWeight: Font.Medium,
            colorMode: "monochrome",

            rowSpacing: 5,
            dividerStyle: "dot",
            dividerHeight: 3,
            dividerOpacity: 0.35
        },
        {
            id: "compact_dot",
            nameAr: "مدمج نقطي",
            nameEn: "Compact",
            descriptionAr: "مقاسات أصغر وتباعد أضيق للأشرطة المزدحمة",
            previewIcon: "density_small",

            chipWidth: 19,
            chipHeight: 19,
            chipRadius: 9.5,
            chipBgOpacity: 0.10,
            chipOffBgOpacity: 0.0,
            chipHoverOpacity: 0.20,
            chipBorderWidth: 0,
            chipBorderOpacity: 0.0,
            chipScaleHover: 1.06,
            chipScalePress: 0.88,
            showAccentBar: false,

            metricHeight: 19,
            metricRadius: 9.5,
            metricPaddingH: 6,
            metricSpacing: 2,
            metricBgOpacity: 0.08,
            metricHoverOpacity: 0.18,
            metricBorderWidth: 0,
            metricBorderOpacity: 0.0,

            iconSize: 14,
            iconWeight: 500,
            filledMode: "state",
            fontSize: 10,
            fontWeight: Font.DemiBold,
            colorMode: "accent",

            rowSpacing: 3,
            dividerStyle: "dot",
            dividerHeight: 3,
            dividerOpacity: 0.30
        }
    ]

   

    readonly property var iconPacks: [
        {
            id: "material",
            nameAr: "ماتيريال",
            nameEn: "Material",
            descriptionAr: "أيقونات Material Symbols القياسية",
            previewIcon: "widgets"
        },
        {
            id: "ios",
            nameAr: "نمط iOS",
            nameEn: "iOS Capsule",
            descriptionAr: "بطارية أفقية بحشوة حية",
            previewIcon: "battery_horiz_075"
        },
        {
            id: "rings",
            nameAr: "حلقات دائرية",
            nameEn: "Progress Rings",
            descriptionAr: "حلقات تقدم دائرية للبطارية والصوت والسطوع",
            previewIcon: "donut_large"
        },
        {
            id: "bars",
            nameAr: "أشرطة عمودية",
            nameEn: "Level Bars",
            descriptionAr: "أعمدة متدرجة توضح النسبة بصرياً",
            previewIcon: "equalizer"
        },
        {
            id: "dots",
            nameAr: "نقاط متدرجة",
            nameEn: "Level Dots",
            descriptionAr: "نقاط دائرية تضيء تدريجياً حسب المستوى",
            previewIcon: "more_horiz"
        },
        {
            id: "capsule_bar",
            nameAr: "شريط أفقي",
            nameEn: "Mini Bar",
            descriptionAr: "شريط تقدم أفقي مدمج وأنيق",
            previewIcon: "linear_scale"
        },
        {
            id: "segments",
            nameAr: "مقاطع رقمية",
            nameEn: "Segmented",
            descriptionAr: "5 مقاطع متتابعة بأسلوب Nothing OS",
            previewIcon: "view_column"
        },
        {
            id: "gauge",
            nameAr: "مقياس قوسي",
            nameEn: "Arc Gauge",
            descriptionAr: "قوس نصف دائري يوضح النسبة بدقة",
            previewIcon: "speed"
        },
        {
            id: "nerd",
            nameAr: "أيقونات لينكس",
            nameEn: "Nerd Font",
            descriptionAr: "أيقونات Nerd Font الكلاسيكية الحادة",
            previewIcon: "terminal"
        },
        {
            id: "duo_ring",
            nameAr: "حلقة مزدوجة",
            nameEn: "Duo Ring",
            descriptionAr: "دمج البطارية والشبكة في حلقة واحدة مثل الوضع المطوي",
            previewIcon: "track_changes"
        },
    ]

    function getIconPack(packId) {
        for (let i = 0; i < iconPacks.length; i++) {
            if (iconPacks[i].id === packId)
                return iconPacks[i]
        }
        return iconPacks[0]
    }

    function nerdGlyph(materialIcon) {
        const map = {
            "lan": "󰈀", "wifi_off": "󰤭", "wifi_find": "󰤩",
            "wifi": "󰤨", "network_wifi_3_bar": "󰤥",
            "network_wifi_2_bar": "󰤢", "network_wifi_1_bar": "󰤟",
            "bluetooth_disabled": "󰂲", "bluetooth_connected": "󰂱", "bluetooth": "󰂯",
            "battery_full": "󰁹", "battery_charging_full": "󰂅",
            "battery_charging_90": "󰂋", "battery_charging_80": "󰂊",
            "battery_charging_60": "󰂉", "battery_charging_50": "󰂈",
            "battery_charging_30": "󰂇", "battery_charging_20": "󰂆",
            "battery_alert": "󰂃", "battery_6_bar": "󰂁", "battery_5_bar": "󰂀",
            "battery_4_bar": "󰁿", "battery_3_bar": "󰁽", "battery_2_bar": "󰁻", "battery_1_bar": "󰁺",
            "volume_off": "󰖁", "volume_mute": "󰕿", "volume_down": "󰖀", "volume_up": "󰕾",
            "brightness_low": "󰃞", "brightness_medium": "󰃟", "brightness_high": "󰃠",
            "screen_record": "󰑋", "flight": "󰀝", "bedtime": "󰖔",
            "do_not_disturb_on": "󰂛", "wifi_tethering": "󱜠",
            "eco": "󰌪", "bolt": "󱐋"
        }
        return map[materialIcon] ?? "󰀨"
    }

    // ══════════ دوال الاستعلام والربط ══════════

    function listIds() {
        return presets.map(p => p.id)
    }

    function getPreset(styleId) {
        for (let i = 0; i < presets.length; i++) {
            if (presets[i].id === styleId)
                return presets[i]
        }
        return presets[0]
    }

    function resolveFilled(preset, isOn) {
        if (!preset) return isOn
        if (preset.filledMode === "always") return true
        if (preset.filledMode === "never")  return false
        return isOn
    }

    function resolveChipBg(preset, on, onColor, hovered, onSurfaceVariant) {
        if (!preset) return "transparent"
        const baseColor = on ? onColor : onSurfaceVariant
        if (hovered) {
            return Qt.alpha(baseColor, preset.chipHoverOpacity)
        }
        const op = on ? preset.chipBgOpacity : preset.chipOffBgOpacity
        return op > 0 ? Qt.alpha(baseColor, op) : "transparent"
    }

    function resolveChipBorder(preset, on, onColor, outlineVariant) {
        if (!preset || preset.chipBorderWidth <= 0) return "transparent"
        const baseColor = on ? onColor : outlineVariant
        return Qt.alpha(baseColor, on ? preset.chipBorderOpacity : preset.chipBorderOpacity * 0.5)
    }

    function resolveChipIconColor(preset, on, onColor, onSurface, onSurfaceVariant, onPrimary, isAlert) {
        if (!on) return Qt.alpha(onSurfaceVariant, 0.5)
        if (!preset) return onColor
        if (preset.colorMode === "solid") {
            return onPrimary ?? "#FFFFFF"
        }
        if (preset.colorMode === "monochrome" && !isAlert) {
            return onSurface
        }
        return onColor
    }

    function resolveMetricBg(preset, tint, hovered) {
        if (!preset) return "transparent"
        const op = hovered ? preset.metricHoverOpacity : preset.metricBgOpacity
        return op > 0 ? Qt.alpha(tint, op) : "transparent"
    }

    function resolveMetricBorder(preset, tint) {
        if (!preset || preset.metricBorderWidth <= 0) return "transparent"
        return Qt.alpha(tint, preset.metricBorderOpacity)
    }

    function resolveMetricTint(preset, tint, onSurface, isAlert) {
        if (preset && preset.colorMode === "monochrome" && !isAlert) {
            return onSurface
        }
        return tint
    }
}