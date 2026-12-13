//HyprlandConfig.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io


Singleton {
    id: root


    readonly property bool ready: fileView.loaded


    FileView {
        id: fileView
        path: Quickshell.env("HOME") + "/.config/quickshell/hyprland-settings.json"
        watchChanges: true
        printErrors: true


        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: function(error) { writeAdapter() }


        JsonAdapter {
            id: adapter


            property int hyprRounding: 16
            property bool hyprBorderEnabled: true
            property int hyprBorderSize: 2
            property int hyprGapsIn: 4
            property int hyprGapsOut: 8
            property int hyprGapsWorkspaces: 0
            property int hyprFloatGaps: -1
            property bool hyprBorderColorsEnabled: true
            property string hyprBorderColorModeActive: "custom"
            property string hyprBorderColorModeInactive: "preset"
            property string hyprBorderColorActive: "#51e413"
            property string hyprBorderColorInactive: "#eab308"
            property int hyprResizeCorner: 0
            property bool hyprResizeOnBorder: true
            property int hyprExtendBorderGrabArea: 15
            property bool hyprHoverIconOnBorder: true
            property bool hyprAllowTearing: false
            property bool hyprNoFocusFallback: false
            property bool hyprSnapEnabled: false
            property int hyprSnapWindowGap: 10
            property int hyprSnapMonitorGap: 10
            property bool hyprSnapBorderOverlap: false
            property bool hyprSnapRespectGaps: false


            property real hyprRoundingPower: 2.0
            property bool hyprShadow: true
            property int hyprShadowRange: 30
            property int hyprShadowRenderPower: 2
            property bool hyprShadowSharp: false
            property string hyprShadowColorActive: "#1a1a1a"
            property int hyprShadowOpacity: 93
            property bool hyprShadowColorInactiveEnabled: false
            property string hyprShadowColorInactive: "#1a1a1a"
            property int hyprShadowOffsetX: 0
            property int hyprShadowOffsetY: 0
            property bool hyprBlur: true
            property int hyprBlurSize: 6
            property int hyprBlurPasses: 2
            property bool hyprBlurWallpaper: true
            property real hyprBlurContrast: 0.8916
            property real hyprBlurBrightness: 0.8172
            property real hyprBlurVibrancy: 0.1696
            property real hyprBlurVibrancyDarkness: 0.0
            property real hyprBlurNoise: 0.0117
            property bool hyprBlurXray: false
            property bool hyprBlurIgnoreOpacity: true
            property bool hyprBlurSpecial: false
            property bool hyprBlurPopups: false
            property real hyprBlurPopupsIgnoreAlpha: 0.2
            property bool hyprBlurInputMethods: false
            property real hyprOpacityActive: 1.0
            property real hyprOpacityInactive: 0.9
            property real hyprFullscreenOpacity: 1.0
            property bool hyprDimInactive: false
            property real hyprDimStrength: 0.1
            property real hyprDimSpecial: 0.2
            property real hyprDimAround: 0.4
            property bool hyprBorderPartOfWindow: true


            property bool hyprAnimations: true
            property real hyprAnimSpeed: 3.0
            property string hyprAnimStyle: "slide"
            property bool hyprAnimFirstLaunch: true
            property string hyprBezierCurvesJson: "[]"
            property string hyprAnimCategoriesJson: "[]"


            property string hyprLayout: "dwindle"
            property bool hyprDwindlePseudo: false
            property bool hyprDwindlePreserveSplit: true
            property bool hyprDwindleForce: false
            property bool hyprDwindleSmartSplit: false
            property bool hyprDwindleSmartResizing: true
            property bool hyprDwindlePreciseMouseMove: false
            property bool hyprDwindleUseActiveForSplits: true
            property real hyprDwindleSplitWidthMultiplier: 1.0
            property real hyprDwindleDefaultSplitRatio: 1.0
            property int hyprDwindleSplitBias: 0
            property string hyprMasterSide: "left"
            property real hyprMasterScale: 0.55
            property bool hyprMasterNewOnTop: false
            property bool hyprMasterAllowSmallSplit: false
            property string hyprMasterNewOnActive: "none"
            property bool hyprMasterDropAtCursor: true
            property bool hyprMasterAlwaysKeepPosition: false
            property bool hyprMasterFocusOnClose: false
            property int hyprMasterSlaveCountCenter: 2
            property string hyprMasterCenterFallback: "left"
            property real hyprScrollColumnWidth: 0.5
            property bool hyprScrollCyclize: false
            property bool hyprScrollIndicator: true
            property bool hyprMonocleMinimize: true
            property bool hyprMonocleFullscreen: false
            property real hyprMonocleScale: 1.0


            property real hyprMouseSensitivity: 0.0
            property bool hyprNaturalScroll: false
            property bool hyprFollowMouse: true
            property bool hyprDisableWhileTyping: true
            property bool hyprHideCursor: false
            property bool hyprCursorNoHardware: false
            property bool hyprCursorNoWarps: false
            property int hyprCursorInactiveTimeout: 0
            property bool hyprXwaylandForceZeroScaling: false
            property bool hyprXwaylandNearestNeighbor: false
            property string hyprAccelProfile: ""
            property bool hyprForceNoAccel: false
            property bool hyprLeftHanded: false
            property string hyprScrollMethod: "2fg"
            property int hyprFollowMouseMode: 1
            property real hyprFollowMouseThreshold: 0.0
            property bool hyprMouseRefocus: true
            property int hyprFloatSwitchOverrideFocus: 1
            property bool hyprSpecialFallthrough: false
            property int hyprOffWindowAxisEvents: 1
            property bool hyprTapToClick: true
            property bool hyprTapAndDrag: true
            property bool hyprDragLock: false
            property bool hyprTouchpadNaturalScroll: false
            property bool hyprClickfingerBehavior: false
            property bool hyprMiddleButtonEmulation: false
            property real hyprScrollFactor: 1.0
            property bool hyprCursorPersistentWarps: false
            property bool hyprCursorWarpOnWorkspaceChange: false
            property real hyprCursorZoomFactor: 1.0
            property bool hyprCursorHideOnTouch: true
            property bool hyprCursorNoBreakFsVrr: false
            property int hyprCursorMinRefreshRate: 24


            property bool hyprGestures: true
            property bool hyprSwipeInvert: true
            property int hyprSwipeFingers: 3
            property bool hyprSwipeWrap: true
            property bool hyprScrollWorkspace: true
            property int hyprSwipeDistance: 300
            property bool hyprSwipeTouch: false
            property int hyprSwipeMinSpeed: 30
            property real hyprSwipeCancelRatio: 0.5
            property bool hyprSwipeCreateNew: true
            property bool hyprSwipeForever: false
            property bool hyprSwipeDirectionLock: true
            property int hyprSwipeDirectionLockThreshold: 10
            property string hyprGesturesJson: "[]"


            // ✅ جديد — تبويب "الاختصارات" (KeyBinds): تخزين قائمة الربط
            // (bind/bindl/bindr/binde...) كـ JSON محلي، بنفس نمط hyprGesturesJson
            property string hyprKeybindsJson: "[]"


            property bool hyprGroupInsertAfterCurrent: true
            property bool hyprGroupFocusRemovedWindow: true
            property bool hyprGroupMergeOnDrag: true
            property bool hyprGroupMergeGroupbar: true
            property bool hyprGroupbarEnabled: true
            property int hyprGroupbarHeight: 14
            property int hyprGroupbarFontSize: 8
            property bool hyprGroupbarGradients: true


            property bool hyprVRR: false
            property int hyprVRRMode: 0
            property bool hyprVfr: true
            property bool hyprNoBorderFullscreen: true
            property bool hyprDamageTracking: true
            property bool hyprIgnoreLid: false
            property int hyprFocusOnClose: 0
            property bool hyprFocusOnActivate: false
            property int hyprOnFocusUnderFullscreen: 2
            // ✅ إصلاح: هذا المفتاح bool حقيقي في v0.56.2 (true/false أو
            // 0/1) وليس متغيراً رقمياً متعدد المستويات — القيم 2 و3 كانت
            // تُسبّب "boolean type requires a bool, or 0/1"
            property bool hyprExitRetainsFullscreen: false
            property bool hyprMouseMoveDpms: true
            property bool hyprKeyPressDpms: false
            property bool hyprAnimateManualResizes: false
            property bool hyprAnimateMouseDragging: true
            property bool hyprMiddleClickPaste: true
            property bool hyprCloseSpecialOnEmpty: true
            property bool hyprAlwaysFollowDnd: true
            property bool hyprLayersHogFocus: false
            property bool hyprEnableSwallow: false
            property string hyprSwallowRegex: ""
            property string hyprSwallowExceptionRegex: ""
            property bool hyprDisableLogo: false
            property bool hyprDisableSplash: false
            property bool hyprDisableAutoreload: false
            property bool hyprEnableAnrDialog: true
            property int hyprAnrMissedPings: 1
            property int hyprRenderUnfocusedFps: 15
            property bool hyprSessionLockXray: false
            property bool hyprAllowSessionLockRestore: false
            property int hyprInitialWorkspaceTracking: 1
            property int hyprLockdeadScreenDelay: 1000
            property bool hyprMiscBackgroundColorEnabled: false
            property string hyprMiscBackgroundColor: "#111111"


            property int hyprDragIntoGroup: 1
            property bool hyprMergeFloatedIntoTiledGroupbar: false
            property bool hyprGroupOnMoveToWorkspace: false
            property int hyprGroupbarIndicatorHeight: 3
            property bool hyprGroupbarRenderTitles: true
            property bool hyprGroupbarStacking: false
            property bool hyprGroupbarScrolling: true
            property string hyprGroupbarTextColor: "#ffffff"
            property string hyprGroupbarColorActive: "#51e413"
            property string hyprGroupbarColorInactive: "#555555"
            property string hyprGroupbarColorLockedActive: "#f59e0b"
            property string hyprGroupbarColorLockedInactive: "#7c5c20"
                    }
    }


    property alias hyprRounding: adapter.hyprRounding
    property alias hyprBorderEnabled: adapter.hyprBorderEnabled
    property alias hyprBorderSize: adapter.hyprBorderSize
    property alias hyprGapsIn: adapter.hyprGapsIn
    property alias hyprGapsOut: adapter.hyprGapsOut
    property alias hyprGapsWorkspaces: adapter.hyprGapsWorkspaces
    property alias hyprFloatGaps: adapter.hyprFloatGaps
    property alias hyprBorderColorsEnabled: adapter.hyprBorderColorsEnabled
    property alias hyprBorderColorModeActive: adapter.hyprBorderColorModeActive
    property alias hyprBorderColorModeInactive: adapter.hyprBorderColorModeInactive
    property alias hyprBorderColorActive: adapter.hyprBorderColorActive
    property alias hyprBorderColorInactive: adapter.hyprBorderColorInactive
    property alias hyprResizeCorner: adapter.hyprResizeCorner
    property alias hyprResizeOnBorder: adapter.hyprResizeOnBorder
    property alias hyprExtendBorderGrabArea: adapter.hyprExtendBorderGrabArea
    property alias hyprHoverIconOnBorder: adapter.hyprHoverIconOnBorder
    property alias hyprAllowTearing: adapter.hyprAllowTearing
    property alias hyprNoFocusFallback: adapter.hyprNoFocusFallback
    property alias hyprSnapEnabled: adapter.hyprSnapEnabled
    property alias hyprSnapWindowGap: adapter.hyprSnapWindowGap
    property alias hyprSnapMonitorGap: adapter.hyprSnapMonitorGap
    property alias hyprSnapBorderOverlap: adapter.hyprSnapBorderOverlap
    property alias hyprSnapRespectGaps: adapter.hyprSnapRespectGaps


    property alias hyprRoundingPower: adapter.hyprRoundingPower
    property alias hyprShadow: adapter.hyprShadow
    property alias hyprShadowRange: adapter.hyprShadowRange
    property alias hyprShadowRenderPower: adapter.hyprShadowRenderPower
    property alias hyprShadowSharp: adapter.hyprShadowSharp
    property alias hyprShadowColorActive: adapter.hyprShadowColorActive
    property alias hyprShadowOpacity: adapter.hyprShadowOpacity
    property alias hyprShadowColorInactiveEnabled: adapter.hyprShadowColorInactiveEnabled
    property alias hyprShadowColorInactive: adapter.hyprShadowColorInactive
    property alias hyprShadowOffsetX: adapter.hyprShadowOffsetX
    property alias hyprShadowOffsetY: adapter.hyprShadowOffsetY
    property alias hyprBlur: adapter.hyprBlur
    property alias hyprBlurSize: adapter.hyprBlurSize
    property alias hyprBlurPasses: adapter.hyprBlurPasses
    property alias hyprBlurWallpaper: adapter.hyprBlurWallpaper
    property alias hyprBlurContrast: adapter.hyprBlurContrast
    property alias hyprBlurBrightness: adapter.hyprBlurBrightness
    property alias hyprBlurVibrancy: adapter.hyprBlurVibrancy
    property alias hyprBlurVibrancyDarkness: adapter.hyprBlurVibrancyDarkness
    property alias hyprBlurNoise: adapter.hyprBlurNoise
    property alias hyprBlurXray: adapter.hyprBlurXray
    property alias hyprBlurIgnoreOpacity: adapter.hyprBlurIgnoreOpacity
    property alias hyprBlurSpecial: adapter.hyprBlurSpecial
    property alias hyprBlurPopups: adapter.hyprBlurPopups
    property alias hyprBlurPopupsIgnoreAlpha: adapter.hyprBlurPopupsIgnoreAlpha
    property alias hyprBlurInputMethods: adapter.hyprBlurInputMethods
    property alias hyprOpacityActive: adapter.hyprOpacityActive
    property alias hyprOpacityInactive: adapter.hyprOpacityInactive
    property alias hyprFullscreenOpacity: adapter.hyprFullscreenOpacity
    property alias hyprDimInactive: adapter.hyprDimInactive
    property alias hyprDimStrength: adapter.hyprDimStrength
    property alias hyprDimSpecial: adapter.hyprDimSpecial
    property alias hyprDimAround: adapter.hyprDimAround
    property alias hyprBorderPartOfWindow: adapter.hyprBorderPartOfWindow


    property alias hyprAnimations: adapter.hyprAnimations
    property alias hyprAnimSpeed: adapter.hyprAnimSpeed
    property alias hyprAnimStyle: adapter.hyprAnimStyle
    property alias hyprAnimFirstLaunch: adapter.hyprAnimFirstLaunch
    property alias hyprBezierCurvesJson: adapter.hyprBezierCurvesJson
    property alias hyprAnimCategoriesJson: adapter.hyprAnimCategoriesJson


    property alias hyprLayout: adapter.hyprLayout
    property alias hyprDwindlePseudo: adapter.hyprDwindlePseudo
    property alias hyprDwindlePreserveSplit: adapter.hyprDwindlePreserveSplit
    property alias hyprDwindleForce: adapter.hyprDwindleForce
    property alias hyprDwindleSmartSplit: adapter.hyprDwindleSmartSplit
    property alias hyprDwindleSmartResizing: adapter.hyprDwindleSmartResizing
    property alias hyprDwindlePreciseMouseMove: adapter.hyprDwindlePreciseMouseMove
    property alias hyprDwindleUseActiveForSplits: adapter.hyprDwindleUseActiveForSplits
    property alias hyprDwindleSplitWidthMultiplier: adapter.hyprDwindleSplitWidthMultiplier
    property alias hyprDwindleDefaultSplitRatio: adapter.hyprDwindleDefaultSplitRatio
    property alias hyprDwindleSplitBias: adapter.hyprDwindleSplitBias
    property alias hyprMasterSide: adapter.hyprMasterSide
    property alias hyprMasterScale: adapter.hyprMasterScale
    property alias hyprMasterNewOnTop: adapter.hyprMasterNewOnTop
    property alias hyprMasterAllowSmallSplit: adapter.hyprMasterAllowSmallSplit
    property alias hyprMasterNewOnActive: adapter.hyprMasterNewOnActive
    property alias hyprMasterDropAtCursor: adapter.hyprMasterDropAtCursor
    property alias hyprMasterAlwaysKeepPosition: adapter.hyprMasterAlwaysKeepPosition
    property alias hyprMasterFocusOnClose: adapter.hyprMasterFocusOnClose
    property alias hyprMasterSlaveCountCenter: adapter.hyprMasterSlaveCountCenter
    property alias hyprMasterCenterFallback: adapter.hyprMasterCenterFallback
    property alias hyprScrollColumnWidth: adapter.hyprScrollColumnWidth
    property alias hyprScrollCyclize: adapter.hyprScrollCyclize
    property alias hyprScrollIndicator: adapter.hyprScrollIndicator
    property alias hyprMonocleMinimize: adapter.hyprMonocleMinimize
    property alias hyprMonocleFullscreen: adapter.hyprMonocleFullscreen
    property alias hyprMonocleScale: adapter.hyprMonocleScale


    property alias hyprMouseSensitivity: adapter.hyprMouseSensitivity
    property alias hyprNaturalScroll: adapter.hyprNaturalScroll
    property alias hyprFollowMouse: adapter.hyprFollowMouse
    property alias hyprDisableWhileTyping: adapter.hyprDisableWhileTyping
    property alias hyprHideCursor: adapter.hyprHideCursor
    property alias hyprCursorNoHardware: adapter.hyprCursorNoHardware
    property alias hyprCursorNoWarps: adapter.hyprCursorNoWarps
    property alias hyprCursorInactiveTimeout: adapter.hyprCursorInactiveTimeout
    property alias hyprXwaylandForceZeroScaling: adapter.hyprXwaylandForceZeroScaling
    property alias hyprXwaylandNearestNeighbor: adapter.hyprXwaylandNearestNeighbor
    property alias hyprAccelProfile: adapter.hyprAccelProfile
    property alias hyprForceNoAccel: adapter.hyprForceNoAccel
    property alias hyprLeftHanded: adapter.hyprLeftHanded
    property alias hyprScrollMethod: adapter.hyprScrollMethod
    property alias hyprFollowMouseMode: adapter.hyprFollowMouseMode
    property alias hyprFollowMouseThreshold: adapter.hyprFollowMouseThreshold
    property alias hyprMouseRefocus: adapter.hyprMouseRefocus
    property alias hyprFloatSwitchOverrideFocus: adapter.hyprFloatSwitchOverrideFocus
    property alias hyprSpecialFallthrough: adapter.hyprSpecialFallthrough
    property alias hyprOffWindowAxisEvents: adapter.hyprOffWindowAxisEvents
    property alias hyprTapToClick: adapter.hyprTapToClick
    property alias hyprTapAndDrag: adapter.hyprTapAndDrag
    property alias hyprDragLock: adapter.hyprDragLock
    property alias hyprTouchpadNaturalScroll: adapter.hyprTouchpadNaturalScroll
    property alias hyprClickfingerBehavior: adapter.hyprClickfingerBehavior
    property alias hyprMiddleButtonEmulation: adapter.hyprMiddleButtonEmulation
    property alias hyprScrollFactor: adapter.hyprScrollFactor
    property alias hyprCursorPersistentWarps: adapter.hyprCursorPersistentWarps
    property alias hyprCursorWarpOnWorkspaceChange: adapter.hyprCursorWarpOnWorkspaceChange
    property alias hyprCursorZoomFactor: adapter.hyprCursorZoomFactor
    property alias hyprCursorHideOnTouch: adapter.hyprCursorHideOnTouch
    property alias hyprCursorNoBreakFsVrr: adapter.hyprCursorNoBreakFsVrr
    property alias hyprCursorMinRefreshRate: adapter.hyprCursorMinRefreshRate


    property alias hyprGestures: adapter.hyprGestures
    property alias hyprSwipeInvert: adapter.hyprSwipeInvert
    property alias hyprSwipeFingers: adapter.hyprSwipeFingers
    property alias hyprSwipeWrap: adapter.hyprSwipeWrap
    property alias hyprScrollWorkspace: adapter.hyprScrollWorkspace
    property alias hyprSwipeDistance: adapter.hyprSwipeDistance
    property alias hyprSwipeTouch: adapter.hyprSwipeTouch
    property alias hyprSwipeMinSpeed: adapter.hyprSwipeMinSpeed
    property alias hyprSwipeCancelRatio: adapter.hyprSwipeCancelRatio
    property alias hyprSwipeCreateNew: adapter.hyprSwipeCreateNew
    property alias hyprSwipeForever: adapter.hyprSwipeForever
    property alias hyprSwipeDirectionLock: adapter.hyprSwipeDirectionLock
    property alias hyprSwipeDirectionLockThreshold: adapter.hyprSwipeDirectionLockThreshold
    property alias hyprGesturesJson: adapter.hyprGesturesJson


    // ✅ جديد — alias لتبويب "الاختصارات" (KeyBinds)
    property alias hyprKeybindsJson: adapter.hyprKeybindsJson


    property alias hyprGroupInsertAfterCurrent: adapter.hyprGroupInsertAfterCurrent
    property alias hyprGroupFocusRemovedWindow: adapter.hyprGroupFocusRemovedWindow
    property alias hyprGroupMergeOnDrag: adapter.hyprGroupMergeOnDrag
    property alias hyprGroupMergeGroupbar: adapter.hyprGroupMergeGroupbar
    property alias hyprGroupbarEnabled: adapter.hyprGroupbarEnabled
    property alias hyprGroupbarHeight: adapter.hyprGroupbarHeight
    property alias hyprGroupbarFontSize: adapter.hyprGroupbarFontSize
    property alias hyprGroupbarGradients: adapter.hyprGroupbarGradients


    property alias hyprVRR: adapter.hyprVRR
    property alias hyprVRRMode: adapter.hyprVRRMode
    property alias hyprVfr: adapter.hyprVfr
    property alias hyprNoBorderFullscreen: adapter.hyprNoBorderFullscreen
    property alias hyprDamageTracking: adapter.hyprDamageTracking
    property alias hyprIgnoreLid: adapter.hyprIgnoreLid
    property alias hyprFocusOnClose: adapter.hyprFocusOnClose
    property alias hyprFocusOnActivate: adapter.hyprFocusOnActivate
    property alias hyprOnFocusUnderFullscreen: adapter.hyprOnFocusUnderFullscreen
    property alias hyprExitRetainsFullscreen: adapter.hyprExitRetainsFullscreen
    property alias hyprMouseMoveDpms: adapter.hyprMouseMoveDpms
    property alias hyprKeyPressDpms: adapter.hyprKeyPressDpms
    property alias hyprAnimateManualResizes: adapter.hyprAnimateManualResizes
    property alias hyprAnimateMouseDragging: adapter.hyprAnimateMouseDragging
    property alias hyprMiddleClickPaste: adapter.hyprMiddleClickPaste
    property alias hyprCloseSpecialOnEmpty: adapter.hyprCloseSpecialOnEmpty
    property alias hyprAlwaysFollowDnd: adapter.hyprAlwaysFollowDnd
    property alias hyprLayersHogFocus: adapter.hyprLayersHogFocus
    property alias hyprEnableSwallow: adapter.hyprEnableSwallow
    property alias hyprSwallowRegex: adapter.hyprSwallowRegex
    property alias hyprSwallowExceptionRegex: adapter.hyprSwallowExceptionRegex
    property alias hyprDisableLogo: adapter.hyprDisableLogo
    property alias hyprDisableSplash: adapter.hyprDisableSplash
    property alias hyprDisableAutoreload: adapter.hyprDisableAutoreload
    property alias hyprEnableAnrDialog: adapter.hyprEnableAnrDialog
    property alias hyprAnrMissedPings: adapter.hyprAnrMissedPings
    property alias hyprRenderUnfocusedFps: adapter.hyprRenderUnfocusedFps
    property alias hyprSessionLockXray: adapter.hyprSessionLockXray
    property alias hyprAllowSessionLockRestore: adapter.hyprAllowSessionLockRestore
    property alias hyprInitialWorkspaceTracking: adapter.hyprInitialWorkspaceTracking
    property alias hyprLockdeadScreenDelay: adapter.hyprLockdeadScreenDelay
    property alias hyprMiscBackgroundColorEnabled: adapter.hyprMiscBackgroundColorEnabled
    property alias hyprMiscBackgroundColor: adapter.hyprMiscBackgroundColor


    property alias hyprDragIntoGroup: adapter.hyprDragIntoGroup
    property alias hyprMergeFloatedIntoTiledGroupbar: adapter.hyprMergeFloatedIntoTiledGroupbar
    property alias hyprGroupOnMoveToWorkspace: adapter.hyprGroupOnMoveToWorkspace
    property alias hyprGroupbarIndicatorHeight: adapter.hyprGroupbarIndicatorHeight
    property alias hyprGroupbarRenderTitles: adapter.hyprGroupbarRenderTitles
    property alias hyprGroupbarStacking: adapter.hyprGroupbarStacking
    property alias hyprGroupbarScrolling: adapter.hyprGroupbarScrolling
    property alias hyprGroupbarTextColor: adapter.hyprGroupbarTextColor
    property alias hyprGroupbarColorActive: adapter.hyprGroupbarColorActive
    property alias hyprGroupbarColorInactive: adapter.hyprGroupbarColorInactive
    property alias hyprGroupbarColorLockedActive: adapter.hyprGroupbarColorLockedActive
    property alias hyprGroupbarColorLockedInactive: adapter.hyprGroupbarColorLockedInactive


    function resetToDefaults() {
        adapter.hyprRounding = 8
        adapter.hyprBorderEnabled = true
        adapter.hyprBorderSize = 2
        adapter.hyprGapsIn = 5
        adapter.hyprGapsOut = 10
        adapter.hyprGapsWorkspaces = 0
        adapter.hyprFloatGaps = -1
        adapter.hyprBorderColorsEnabled = false
        adapter.hyprBorderColorModeActive = "auto"
        adapter.hyprBorderColorModeInactive = "auto"
        adapter.hyprBorderColorActive = "#ffffff"
        adapter.hyprBorderColorInactive = "#444444"
        adapter.hyprResizeCorner = 0
        adapter.hyprResizeOnBorder = false
        adapter.hyprExtendBorderGrabArea = 15
        adapter.hyprHoverIconOnBorder = true
        adapter.hyprAllowTearing = false
        adapter.hyprNoFocusFallback = false
        adapter.hyprSnapEnabled = false
        adapter.hyprSnapWindowGap = 10
        adapter.hyprSnapMonitorGap = 10
        adapter.hyprSnapBorderOverlap = false
        adapter.hyprSnapRespectGaps = false
        adapter.hyprRoundingPower = 2.0
        adapter.hyprShadow = true
        adapter.hyprShadowRange = 30
        adapter.hyprShadowRenderPower = 2
        adapter.hyprShadowSharp = false
        adapter.hyprShadowColorActive = "#1a1a1a"
        adapter.hyprShadowOpacity = 93
        adapter.hyprShadowColorInactiveEnabled = false
        adapter.hyprShadowColorInactive = "#1a1a1a"
        adapter.hyprShadowOffsetX = 0
        adapter.hyprShadowOffsetY = 0
        adapter.hyprBlur = true
        adapter.hyprBlurSize = 6
        adapter.hyprBlurPasses = 2
        adapter.hyprBlurWallpaper = true
        adapter.hyprBlurContrast = 0.8916
        adapter.hyprBlurBrightness = 0.8172
        adapter.hyprBlurVibrancy = 0.1696
        adapter.hyprBlurVibrancyDarkness = 0.0
        adapter.hyprBlurNoise = 0.0117
        adapter.hyprBlurXray = false
        adapter.hyprBlurIgnoreOpacity = true
        adapter.hyprBlurSpecial = false
        adapter.hyprBlurPopups = false
        adapter.hyprBlurPopupsIgnoreAlpha = 0.2
        adapter.hyprBlurInputMethods = false
        adapter.hyprOpacityActive = 1.0
        adapter.hyprOpacityInactive = 0.9
        adapter.hyprFullscreenOpacity = 1.0
        adapter.hyprDimInactive = false
        adapter.hyprDimStrength = 0.1
        adapter.hyprDimSpecial = 0.2
        adapter.hyprDimAround = 0.4
        adapter.hyprBorderPartOfWindow = true
        adapter.hyprAnimations = true
        adapter.hyprAnimSpeed = 3.0
        adapter.hyprAnimStyle = "default"
        adapter.hyprAnimFirstLaunch = true
        adapter.hyprBezierCurvesJson = "[]"
        adapter.hyprAnimCategoriesJson = "[]"
        adapter.hyprLayout = "dwindle"
        adapter.hyprDwindlePseudo = false
        adapter.hyprDwindlePreserveSplit = true
        adapter.hyprDwindleForce = false
        adapter.hyprDwindleSmartSplit = false
        adapter.hyprDwindleSmartResizing = true
        adapter.hyprDwindlePreciseMouseMove = false
        adapter.hyprDwindleUseActiveForSplits = true
        adapter.hyprDwindleSplitWidthMultiplier = 1.0
        adapter.hyprDwindleDefaultSplitRatio = 1.0
        adapter.hyprDwindleSplitBias = 0
        adapter.hyprMasterSide = "left"
        adapter.hyprMasterScale = 0.55
        adapter.hyprMasterNewOnTop = false
        adapter.hyprMasterAllowSmallSplit = false
        adapter.hyprMasterNewOnActive = "none"
        adapter.hyprMasterDropAtCursor = true
        adapter.hyprMasterAlwaysKeepPosition = false
        adapter.hyprMasterFocusOnClose = false
        adapter.hyprMasterSlaveCountCenter = 2
        adapter.hyprMasterCenterFallback = "left"
        adapter.hyprScrollColumnWidth = 0.5
        adapter.hyprScrollCyclize = false
        adapter.hyprScrollIndicator = true
        adapter.hyprMonocleMinimize = true
        adapter.hyprMonocleFullscreen = false
        adapter.hyprMonocleScale = 1.0
        adapter.hyprMouseSensitivity = 0.0
        adapter.hyprNaturalScroll = false
        adapter.hyprFollowMouse = true
        adapter.hyprDisableWhileTyping = true
        adapter.hyprHideCursor = false
        adapter.hyprCursorNoHardware = false
        adapter.hyprCursorNoWarps = false
        adapter.hyprCursorInactiveTimeout = 0
        adapter.hyprXwaylandForceZeroScaling = false
        adapter.hyprXwaylandNearestNeighbor = false
        adapter.hyprAccelProfile = ""
        adapter.hyprForceNoAccel = false
        adapter.hyprLeftHanded = false
        adapter.hyprScrollMethod = "2fg"
        adapter.hyprFollowMouseMode = 1
        adapter.hyprFollowMouseThreshold = 0.0
        adapter.hyprMouseRefocus = true
        adapter.hyprFloatSwitchOverrideFocus = 1
        adapter.hyprSpecialFallthrough = false
        adapter.hyprOffWindowAxisEvents = 1
        adapter.hyprTapToClick = true
        adapter.hyprTapAndDrag = true
        adapter.hyprDragLock = false
        adapter.hyprTouchpadNaturalScroll = false
        adapter.hyprClickfingerBehavior = false
        adapter.hyprMiddleButtonEmulation = false
        adapter.hyprScrollFactor = 1.0
        adapter.hyprCursorPersistentWarps = false
        adapter.hyprCursorWarpOnWorkspaceChange = false
        adapter.hyprCursorZoomFactor = 1.0
        adapter.hyprCursorHideOnTouch = true
        adapter.hyprCursorNoBreakFsVrr = false
        adapter.hyprCursorMinRefreshRate = 24
        adapter.hyprGestures = true
        adapter.hyprSwipeInvert = true
        adapter.hyprSwipeFingers = 3
        adapter.hyprSwipeWrap = true
        adapter.hyprScrollWorkspace = true
        adapter.hyprSwipeDistance = 300
        adapter.hyprSwipeTouch = false
        adapter.hyprSwipeMinSpeed = 30
        adapter.hyprSwipeCancelRatio = 0.5
        adapter.hyprSwipeCreateNew = true
        adapter.hyprSwipeForever = false
        adapter.hyprSwipeDirectionLock = true
        adapter.hyprSwipeDirectionLockThreshold = 10
        adapter.hyprGesturesJson = "[]"
        // ✅ جديد — إعادة تعيين اختصارات المفاتيح المخصصة
        adapter.hyprKeybindsJson = "[]"
        adapter.hyprGroupInsertAfterCurrent = true
        adapter.hyprGroupFocusRemovedWindow = true
        adapter.hyprGroupMergeOnDrag = true
        adapter.hyprGroupMergeGroupbar = true
        adapter.hyprGroupbarEnabled = true
        adapter.hyprGroupbarHeight = 14
        adapter.hyprGroupbarFontSize = 8
        adapter.hyprGroupbarGradients = true
        adapter.hyprVRR = false
        adapter.hyprVRRMode = 0
        adapter.hyprVfr = true
        adapter.hyprNoBorderFullscreen = true
        adapter.hyprDamageTracking = true
        adapter.hyprIgnoreLid = false
        adapter.hyprFocusOnClose = 0
        adapter.hyprFocusOnActivate = false
        adapter.hyprOnFocusUnderFullscreen = 2
        adapter.hyprExitRetainsFullscreen = false
        adapter.hyprMouseMoveDpms = true
        adapter.hyprKeyPressDpms = false
        adapter.hyprAnimateManualResizes = false
        adapter.hyprAnimateMouseDragging = true
        adapter.hyprMiddleClickPaste = true
        adapter.hyprCloseSpecialOnEmpty = true
        adapter.hyprAlwaysFollowDnd = true
        adapter.hyprLayersHogFocus = false
        adapter.hyprEnableSwallow = false
        adapter.hyprSwallowRegex = ""
        adapter.hyprSwallowExceptionRegex = ""
        adapter.hyprDisableLogo = false
        adapter.hyprDisableSplash = false
        adapter.hyprDisableAutoreload = false
        adapter.hyprEnableAnrDialog = true
        adapter.hyprAnrMissedPings = 1
        adapter.hyprRenderUnfocusedFps = 15
        adapter.hyprSessionLockXray = false
        adapter.hyprAllowSessionLockRestore = false
        adapter.hyprInitialWorkspaceTracking = 1
        adapter.hyprLockdeadScreenDelay = 1000
        adapter.hyprMiscBackgroundColorEnabled = false
        adapter.hyprMiscBackgroundColor = "#111111"
        adapter.hyprDragIntoGroup = 1
        adapter.hyprMergeFloatedIntoTiledGroupbar = false
        adapter.hyprGroupOnMoveToWorkspace = false
        adapter.hyprGroupbarIndicatorHeight = 3
        adapter.hyprGroupbarRenderTitles = true
        adapter.hyprGroupbarStacking = false
        adapter.hyprGroupbarScrolling = true
        adapter.hyprGroupbarTextColor = "#ffffff"
        adapter.hyprGroupbarColorActive = "#51e413"
        adapter.hyprGroupbarColorInactive = "#555555"
        adapter.hyprGroupbarColorLockedActive = "#f59e0b"
        adapter.hyprGroupbarColorLockedInactive = "#7c5c20"
        fileView.writeAdapter()
    }


    function forceSaveNow() {
        fileView.writeAdapter()
    }
}