//Theme.qml
import QtQuick
import Quickshell
import Quickshell.Io
import QtCore
pragma Singleton

QtObject {
    id: themeManager

    


   // --- 1. الألوان الأساسية (Primary) ---
    readonly property color m3_primary: MaterialColors.colors.primary
    readonly property color m3_onPrimary: MaterialColors.colors.on_primary
    readonly property color m3_primaryContainer: MaterialColors.colors.primary_container
    readonly property color m3_onPrimaryContainer: MaterialColors.colors.on_primary_container
    readonly property color m3_inversePrimary: MaterialColors.colors.inverse_primary
    readonly property color m3_primaryFixed: MaterialColors.colors.primary_fixed
    readonly property color m3_onPrimaryFixed: MaterialColors.colors.on_primary_fixed
    readonly property color m3_primaryFixedDim: MaterialColors.colors.primary_fixed_dim
    readonly property color m3_onPrimaryFixedVariant: MaterialColors.colors.on_primary_fixed_variant

    // --- 2. الألوان الثانوية (Secondary) ---
    readonly property color m3_secondary: MaterialColors.colors.secondary
    readonly property color m3_onSecondary: MaterialColors.colors.on_secondary
    readonly property color m3_secondaryContainer: MaterialColors.colors.secondary_container
    readonly property color m3_onSecondaryContainer: MaterialColors.colors.on_secondary_container
    readonly property color m3_secondaryFixed: MaterialColors.colors.secondary_fixed
    readonly property color m3_onSecondaryFixed: MaterialColors.colors.on_secondary_fixed
    readonly property color m3_secondaryFixedDim: MaterialColors.colors.secondary_fixed_dim
    readonly property color m3_onSecondaryFixedVariant: MaterialColors.colors.on_secondary_fixed_variant

    // --- 3. الألوان الثالثة (Tertiary) ---
    readonly property color m3_tertiary: MaterialColors.colors.tertiary
    readonly property color m3_onTertiary: MaterialColors.colors.on_tertiary
    readonly property color m3_tertiaryContainer: MaterialColors.colors.tertiary_container
    readonly property color m3_onTertiaryContainer: MaterialColors.colors.on_tertiary_container
    readonly property color m3_tertiaryFixed: MaterialColors.colors.tertiary_fixed
    readonly property color m3_onTertiaryFixed: MaterialColors.colors.on_tertiary_fixed
    readonly property color m3_tertiaryFixedDim: MaterialColors.colors.tertiary_fixed_dim
    readonly property color m3_onTertiaryFixedVariant: MaterialColors.colors.on_tertiary_fixed_variant

    // --- 4. الأسطح والخلفيات (Surfaces & Background) ---
    readonly property color m3_background: MaterialColors.colors.background
    readonly property color m3_onBackground: MaterialColors.colors.on_background
    readonly property color m3_surface: MaterialColors.colors.surface
    readonly property color m3_onSurface: MaterialColors.colors.on_surface
    readonly property color m3_surfaceVariant: MaterialColors.colors.surface_variant
    readonly property color m3_onSurfaceVariant: MaterialColors.colors.on_surface_variant
    readonly property color m3_inverseSurface: MaterialColors.colors.inverse_surface
    readonly property color m3_inverseOnSurface: MaterialColors.colors.inverse_on_surface
    readonly property color m3_surfaceTint: MaterialColors.colors.surface_tint

    // --- 5. حاويات الأسطح (Surface Containers) ---
    readonly property color m3_surfaceContainerLowest: MaterialColors.colors.surface_container_lowest
    readonly property color m3_surfaceContainerLow: MaterialColors.colors.surface_container_low
    readonly property color m3_surfaceContainer: MaterialColors.colors.surface_container
    readonly property color m3_surfaceContainerHigh: MaterialColors.colors.surface_container_high
    readonly property color m3_surfaceContainerHighest: MaterialColors.colors.surface_container_highest
    readonly property color m3_surfaceBright: MaterialColors.colors.surface_bright
    readonly property color m3_surfaceDim: MaterialColors.colors.surface_dim

    // --- 6. الأخطاء (Error) ---
    readonly property color m3_error: MaterialColors.colors.error
    readonly property color m3_onError: MaterialColors.colors.on_error
    readonly property color m3_errorContainer: MaterialColors.colors.error_container
    readonly property color m3_onErrorContainer: MaterialColors.colors.on_error_container

    // --- 7. الخطوط والحدود (Outline) ---
    readonly property color m3_outline: MaterialColors.colors.outline
    readonly property color m3_outlineVariant: MaterialColors.colors.outline_variant

    // --- 8. ألوان إضافية ---
    readonly property color m3_scrim: MaterialColors.colors.scrim
    readonly property color m3_shadow: MaterialColors.colors.shadow
    readonly property color m3_sourceColor: MaterialColors.colors.source_color
}