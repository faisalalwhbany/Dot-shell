// ExpandableCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.modules

Rectangle {
    id: root

    // ==========================================
    // 1. الخصائص الأساسية والمتوافقة عكسياً
    // ==========================================
    property string headerIcon: ""
    property string headerTitle: ""
    property string headerSubtitle: ""
    property string headerBadge: ""
    property bool expanded: false
    property bool useCustomHeader: false

    // خصائص تخصيص إضافية بأسلوب Material 3 Expressive
    property color accentColor: Theme.m3_primary
    property int contentSpacing: 12
    property int contentMargins: 18

    property Component customHeaderComponent: null
    default property alias content: expandedDetails.data

    signal toggled(bool expanded)

    readonly property bool isMaterialSymbol: headerIcon !== "" && /^[a-z0-9_]+$/.test(headerIcon)

    Layout.fillWidth: true
    Layout.bottomMargin: 8

    implicitHeight: cardContent.implicitHeight

    // تحول ديناميكي طفيف في الانحناء عند الضغط أو التوسيع
    radius: (!root.useCustomHeader && headerMouse.containsPress)
            ? 18
            : (root.expanded ? 26 : 22)
    clip: true

    scale: (!root.useCustomHeader && headerMouse.containsPress) ? 0.988 : 1.0

    color: root.expanded
        ? Qt.alpha(Theme.m3_primaryContainer, 0.28)
        : (headerMouse.containsMouse && !root.useCustomHeader
           ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42))

    border.color: root.expanded
        ? Qt.alpha(root.accentColor, 0.38)
        : (headerMouse.containsMouse && !root.useCustomHeader
           ? Qt.alpha(root.accentColor, 0.24)
           : Qt.alpha(Theme.m3_outlineVariant, 0.32))
    border.width: root.expanded ? 1.5 : 1

    Behavior on color        { ColorAnimation  { duration: 240 } }
    Behavior on border.color { ColorAnimation  { duration: 240 } }
    Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

    // إطار داخلي زجاجي رفيع (Glass Rim Highlight) لإبراز العمق
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, parent.radius - 1)
        color: "transparent"
        border.color: Qt.alpha(Theme.m3_onSurface, root.expanded ? 0.08 : 0.04)
        border.width: 1
        z: 2
    }

    ColumnLayout {
        id: cardContent
        anchors.fill: parent
        spacing: 0

        // ==========================================
        // ── الرأس الافتراضي (Expressive Default Header) ──
        // ==========================================
        Item {
            id: defaultHeader
            Layout.fillWidth: true
            Layout.preferredHeight: root.headerSubtitle !== "" ? 74 : 64
            visible: !root.useCustomHeader

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 14

                // حاوية Squircle للأيقونة
                Rectangle {
                    visible: root.headerIcon !== ""
                    width: 42
                    height: 42
                    radius: root.expanded ? 16 : 13
                    color: root.expanded
                        ? root.accentColor
                        : Qt.alpha(root.accentColor, 0.13)
                    border.color: Qt.alpha(root.accentColor, root.expanded ? 0.0 : 0.22)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 240 } }
                    Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }

                    MaterialSymbol {
                        visible: root.isMaterialSymbol
                        anchors.centerIn: parent
                        icon: root.headerIcon
                        size: 21
                        filled: root.expanded
                        iconWeight: root.expanded ? 600 : 500
                        color: root.expanded ? Theme.m3_onPrimary : root.accentColor
                        scale: root.expanded ? 1.08 : 1.0

                        Behavior on color { ColorAnimation  { duration: 240 } }
                        Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutBack } }
                    }

                    Text {
                        visible: !root.isMaterialSymbol
                        anchors.centerIn: parent
                        text: root.headerIcon
                        font.pixelSize: 20
                        color: root.expanded ? Theme.m3_onPrimary : root.accentColor
                        scale: root.expanded ? 1.08 : 1.0

                        Behavior on color { ColorAnimation  { duration: 240 } }
                        Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutBack } }
                    }
                }

                // العنوان والوصف الفرعي
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.headerTitle
                        font.pixelSize: 15
                        font.weight: root.expanded ? Font.Black : Font.Bold
                        color: root.expanded ? root.accentColor : Theme.m3_onSurface
                        elide: Text.ElideRight
                        Behavior on color { ColorAnimation { duration: 240 } }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.headerSubtitle
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.m3_onSurfaceVariant
                        visible: root.headerSubtitle !== ""
                        elide: Text.ElideRight
                    }
                }

                // شارة معلومات اختيارية (Badge Pill)
                Rectangle {
                    visible: root.headerBadge !== ""
                    height: 24
                    implicitWidth: badgeLbl.implicitWidth + 14
                    radius: 12
                    color: root.expanded
                        ? Qt.alpha(root.accentColor, 0.2)
                        : Qt.alpha(Theme.m3_onSurface, 0.08)
                    Behavior on color { ColorAnimation { duration: 220 } }

                    Text {
                        id: badgeLbl
                        anchors.centerIn: parent
                        text: root.headerBadge
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: root.expanded ? root.accentColor : Theme.m3_onSurfaceVariant
                    }
                }

                // زر السهم الدوار
                Rectangle {
                    width: 36
                    height: 36
                    radius: 18
                    color: root.expanded
                        ? Qt.alpha(root.accentColor, 0.16)
                        : (headerMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
                    Behavior on color { ColorAnimation { duration: 180 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "expand_more"
                        size: 20
                        iconWeight: 600
                        color: root.expanded ? root.accentColor : Theme.m3_onSurfaceVariant
                        rotation: root.expanded ? 180 : 0
                        Behavior on color    { ColorAnimation  { duration: 220 } }
                        Behavior on rotation { NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.amplitude: 0.4 } }
                    }
                }
            }

            MouseArea {
                id: headerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.expanded = !root.expanded
                    root.toggled(root.expanded)
                }
            }
        }

        // ==========================================
        // ── الرأس المخصص — يُنشأ من Component ──
        // ==========================================
        Loader {
            Layout.fillWidth: true
            visible: root.useCustomHeader
            sourceComponent: root.useCustomHeader ? root.customHeaderComponent : null
        }

        // خط فاصل متدرج ناعم يظهر عند التوسيع في الرأس الافتراضي
        Rectangle {
            visible: !root.useCustomHeader && root.expanded
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            height: 1
            opacity: root.expanded ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 220 } }

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, 0.25) }
                GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_outlineVariant, 0.2) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // ==========================================
        // ── المحتوى القابل للطي ──
        // ==========================================
        Item {
            Layout.fillWidth: true
            visible: root.expanded || Layout.preferredHeight > 0
            Layout.preferredHeight: root.expanded ? expandedDetails.implicitHeight + (root.useCustomHeader ? 12 : 24) : 0
            clip: true
            opacity: root.expanded ? 1.0 : 0.0

            Behavior on Layout.preferredHeight {
                NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.amplitude: 0.35 }
            }

            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: expandedDetails
                anchors.top: parent.top
                anchors.topMargin: root.useCustomHeader ? 0 : 10
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: root.useCustomHeader ? 0 : root.contentMargins
                anchors.rightMargin: root.useCustomHeader ? 0 : root.contentMargins
                spacing: root.contentSpacing
            }
        }
    }
}