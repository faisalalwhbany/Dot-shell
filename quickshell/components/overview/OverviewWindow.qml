import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "./common"
import qs.services
import qs.themes

Item {
    id: root

    property var  toplevel
    property var  windowData
    property var  monitorData
    property var  scale
    property var  availableWorkspaceWidth
    property var  availableWorkspaceHeight
    property bool restrictToWorkspace: true
    property real initX: Math.max(((windowData?.at[0] ?? 0) - (monitorData?.x ?? 0) - (monitorData?.reserved?.[0] ?? 0)) * root.scale, 0) + xOffset
    property real initY: Math.max(((windowData?.at[1] ?? 0) - (monitorData?.y ?? 0) - (monitorData?.reserved?.[1] ?? 0)) * root.scale, 0) + yOffset
    property real xOffset: 0
    property real yOffset: 0
    property int  widgetMonitorId: 0

    property var  targetWindowWidth:  (windowData?.size[0] ?? 100) * scale
    property var  targetWindowHeight: (windowData?.size[1] ?? 100) * scale
    property bool hovered: false
    property bool pressed: false

    property real iconToWindowRatio:            0.25
    property real xwaylandIndicatorToIconRatio: 0.35
    property real iconToWindowRatioCompact:     0.45

    property var  entry:    DesktopEntries.heuristicLookup(windowData?.class)
    property var  iconPath: Quickshell.iconPath(entry?.icon ?? windowData?.class ?? "application-x-executable", "image-missing")

    property bool compactMode:      (targetWindowHeight < 48) || (targetWindowWidth < 48)
    property bool indicateXWayland: windowData?.xwayland ?? false

    // ✅ انحناء زوايا ديناميكي متوافق مع حجم النافذة
    property real windowRadius: Math.max(12, 16 * root.scale)

    x:       initX
    y:       initY
    width:   Math.min((windowData?.size[0] ?? 100) * root.scale, availableWorkspaceWidth)
    height:  Math.min((windowData?.size[1] ?? 100) * root.scale, availableWorkspaceHeight)
    opacity: (windowData?.monitor ?? -1) == widgetMonitorId ? 1.0 : 0.35
    clip:    true

    // ✅ حركات Layout حريرية (OutQuint تعطي انزلاقاً أنعم بكثير من OutCubic)
    Behavior on x       { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
    Behavior on y       { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
    Behavior on width   { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
    Behavior on height  { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    // ── الحاوية الرئيسية (الإطار البصري) ────────────────────────────
    Rectangle {
        id: mainContainer
        anchors.fill: parent
        radius:       root.windowRadius
        color:        Theme.m3_surfaceContainerLow
        
        border.color: root.pressed ? Theme.m3_primary :
                      root.hovered ? Qt.alpha(Theme.m3_primary, 0.6) :
                      Qt.alpha(Theme.m3_outlineVariant, 0.3)
        border.width: root.hovered ? 2 : 1

        Behavior on border.color { ColorAnimation { duration: 200 } }
        Behavior on border.width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // ظل حيوي يرتفع عند التمرير
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        root.hovered || root.pressed
            shadowBlur:           root.pressed ? 0.4 : 1.2
            shadowVerticalOffset: root.pressed ? 1 : 4
            shadowColor:          Qt.rgba(0, 0, 0, root.pressed ? 0.15 : 0.25)
        }

        // ── معاينة النافذة الحية ──
        ScreencopyView {
            id:            windowPreview
            anchors.fill:  parent
            anchors.margins: mainContainer.border.width // إبقاء المعاينة داخل الإطار
            captureSource: GlobalStates.overviewOpen ? root.toplevel : null
            live:          true
        }

        // ── طبقة الـ scrim (للشاشات غير النشطة) ──
        Rectangle {
            anchors.fill: parent
            radius:       parent.radius
            color: (windowData?.monitor ?? -1) !== widgetMonitorId
                   ? Qt.alpha(Theme.m3_scrim, 0.40)
                   : "transparent"
            Behavior on color { ColorAnimation { duration: 250 } }
        }

        // ── طبقة التباين (تعتيم ذكي عند التمرير لإبراز الأيقونة) ──
        Rectangle {
            anchors.fill: parent
            radius:       parent.radius
            color:        root.hovered ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5) : "transparent"
            Behavior on color { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
        }
    }

    // ── محتوى: أيقونة + شارات ────────────────────────────
    Item {
        anchors.centerIn: parent

        // ✅ ارتداد M3 Expressive عند النقر أو التمرير
        scale: root.pressed ? 0.90 : (root.hovered ? 1.08 : 1.0)
        Behavior on scale {
            NumberAnimation {
                duration:         root.pressed ? 120 : 350
                easing.type:      root.pressed ? Easing.OutCubic : Easing.OutBack
                easing.overshoot: 1.5
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10

            // ── الأيقونة مع خلفية مدمجة ──
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                
                property real iconSize: Math.min(root.targetWindowWidth, root.targetWindowHeight)
                    * (root.compactMode ? root.iconToWindowRatioCompact : root.iconToWindowRatio)
                    / (root.monitorData?.scale ?? 1)

                // جعل الخلفية أكبر من الأيقونة بنسبة متناسقة
                width:  iconSize * 1.5
                height: iconSize * 1.5
                radius: width / 2 // شكل دائري مثالي
                
                color: root.hovered 
                       ? Qt.alpha(Theme.m3_primaryContainer, 0.9) 
                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.7)
                border.color: Qt.alpha(Theme.m3_primary, root.hovered ? 0.3 : 0.1)
                border.width: 1

                Behavior on color { ColorAnimation { duration: 250 } }

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled:        true
                    shadowBlur:           root.hovered ? 1.0 : 0.5
                    shadowVerticalOffset: root.hovered ? 4 : 2
                    shadowColor:          Qt.rgba(0, 0, 0, 0.2)
                }

                Image {
                    id:             windowIcon
                    anchors.centerIn: parent
                    width:          parent.iconSize
                    height:         parent.iconSize
                    source:         root.iconPath
                    sourceSize:     Qt.size(width, height)
                    smooth:         true
                    mipmap:         true
                }
            }

            // ── الشارات (Badges) مجمعة بشكل أنيق ──
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8
                visible: !root.compactMode && root.hovered
                opacity: root.hovered ? 1.0 : 0.0

                Behavior on opacity { NumberAnimation { duration: 200 } }

                // شارة XWayland
                Rectangle {
                    visible:      root.indicateXWayland
                    width:        xwaylandText.implicitWidth + 14
                    height:       xwaylandText.implicitHeight + 8
                    radius:       height / 2 // كبسولة M3
                    color:        Theme.m3_tertiaryContainer
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                    border.width: 1

                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5; shadowColor: Qt.rgba(0,0,0,0.15) }

                    Text {
                        id:               xwaylandText
                        anchors.centerIn: parent
                        text:             "XWayland"
                        font.pixelSize:   Math.max(9, windowIcon.width * root.xwaylandIndicatorToIconRatio * 0.45)
                        font.weight:      Font.Bold
                        color:            Theme.m3_onTertiaryContainer
                    }
                }

                // شارة اسم التطبيق
                Rectangle {
                    visible:     (root.entry?.name ?? "") !== ""
                    width:       appNameText.implicitWidth + 16
                    height:      appNameText.implicitHeight + 8
                    radius:      height / 2 // كبسولة M3
                    color:       Theme.m3_surfaceContainerHighest
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
                    border.width: 1

                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5; shadowColor: Qt.rgba(0,0,0,0.15) }

                    Text {
                        id:               appNameText
                        anchors.centerIn: parent
                        text:             root.entry?.name ?? ""
                        font.pixelSize:   Math.max(10, windowIcon.width * 0.20)
                        font.weight:      Font.DemiBold
                        color:            Theme.m3_onSurface
                        elide:            Text.ElideRight
                        maximumLineCount: 1
                    }
                }
            }
        }
    }
}