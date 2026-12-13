// ContentCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules

Rectangle {
    id: root

    // ==========================================
    // 1. الخصائص الأساسية والمتوافقة عكسياً
    // ==========================================
    property string cardTitle: ""
    property string cardSubtitle: ""
    property string cardIcon: ""
    property string cardBadge: ""

    // فعّلها فقط للبطاقة التي تريدها أن تملأ الارتفاع المتبقي
    property bool fillContent: false

    // خصائص إضافية اختيارية بأسلوب M3 Expressive
    property bool collapsible: false
    property bool collapsed: false
    property bool elevated: false
    property color accentColor: Theme.m3_primary
    property int contentSpacing: 4

    default property alias content: cardCol.data

    // التحقق التلقائي مما إذا كانت الأيقونة اسم Material Symbol (حروف إنجليزية) أم رمز Nerd Font
    readonly property bool isMaterialSymbol: cardIcon !== "" && /^[a-z0-9_]+$/.test(cardIcon)

    // ثوابت فيزياء الحركة (M3 Expressive Spring Tokens)
    readonly property int springFast: 220
    readonly property int springMedium: 360

    Layout.fillWidth:    true
    Layout.fillHeight:   root.fillContent && !root.collapsed
    Layout.leftMargin:   60
    Layout.rightMargin:  60
    Layout.topMargin:    4
    Layout.bottomMargin: 4

    radius:       26
    color:        root.elevated
                  ? Theme.m3_surfaceContainer
                  : Qt.alpha(Theme.m3_surfaceContainerLow, 0.92)
    border.color: headerHover.containsMouse && root.collapsible
                  ? Qt.alpha(root.accentColor, 0.45)
                  : Qt.alpha(Theme.m3_outlineVariant, 0.36)
    border.width: 1
    clip:         true

    Behavior on border.color { ColorAnimation { duration: 180 } }
    Behavior on color        { ColorAnimation { duration: 180 } }

    // حساب الارتفاع الديناميكي مع الحفاظ على منع Binding Loop
    readonly property int headerTotalHeight: root.cardTitle !== ""
        ? (root.cardSubtitle !== "" ? 64 : 50)
        : 12

    implicitHeight: {
        if (root.collapsed && root.cardTitle !== "") return headerTotalHeight + 6
        if (root.fillContent) return 0
        return cardCol.implicitHeight + headerTotalHeight + 14
    }

    Behavior on implicitHeight {
        enabled: !root.fillContent
        NumberAnimation {
            duration: root.springMedium
            easing.type: Easing.OutBack
            easing.overshoot: 1.06
        }
    }

    // إطار داخلي زجاجي رفيع (Glass Rim Highlight) لإبراز العمق بدون تكلفة GPU إضافية
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, parent.radius - 1)
        color: "transparent"
        border.color: Qt.alpha(Theme.m3_onSurface, 0.05)
        border.width: 1
        z: 1
    }

    // ==========================================
    // 2. رأس البطاقة التعبيري (Expressive Header)
    // ==========================================
    Item {
        id: headerContainer
        visible: root.cardTitle !== ""
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.headerTotalHeight

        RowLayout {
            id: headerRow
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 10
            anchors.bottomMargin: 6
            spacing: 11

            // حاوية Squircle للأيقونة عند وجودها
            Rectangle {
                visible: root.cardIcon !== ""
                width: 32
                height: 32
                radius: 11
                color: Qt.alpha(root.accentColor, 0.14)
                border.color: Qt.alpha(root.accentColor, 0.22)
                border.width: 1

                MaterialSymbol {
                    visible: root.isMaterialSymbol
                    anchors.centerIn: parent
                    icon: root.cardIcon
                    size: 18
                    filled: true
                    iconWeight: 600
                    color: root.accentColor
                }

                Text {
                    visible: !root.isMaterialSymbol
                    anchors.centerIn: parent
                    text: root.cardIcon
                    font.pixelSize: 15
                    color: root.accentColor
                }
            }

            // العنوان والوصف الفرعي
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.cardTitle
                    font.pixelSize: 14
                    font.weight: Font.Black
                    color: root.accentColor
                    elide: Text.ElideRight
                }

                Text {
                    visible: root.cardSubtitle !== ""
                    Layout.fillWidth: true
                    text: root.cardSubtitle
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                }
            }

            // شارة معلومات اختيارية (Badge Pill)
            Rectangle {
                visible: root.cardBadge !== ""
                height: 22
                implicitWidth: badgeText.implicitWidth + 14
                radius: 11
                color: Qt.alpha(root.accentColor, 0.14)

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: root.cardBadge
                    font.pixelSize: 10
                    font.weight: Font.Black
                    color: root.accentColor
                }
            }

            // زر الطي والتوسيع عند تفعيل collapsible
            Rectangle {
                visible: root.collapsible
                width: 28
                height: 28
                radius: 14
                color: headerHover.containsMouse ? Qt.alpha(root.accentColor, 0.14) : "transparent"

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "expand_more"
                    size: 18
                    iconWeight: 600
                    color: Theme.m3_onSurfaceVariant
                    rotation: root.collapsed ? (LayoutMirroring.enabled ? 90 : -90) : 0
                    Behavior on rotation { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                }
            }
        }

        // خط فاصل متدرج ناعم أسفل رأس البطاقة
        Rectangle {
            visible: !root.collapsed
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, 0.18) }
                GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_outlineVariant, 0.18) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        MouseArea {
            id: headerHover
            anchors.fill: parent
            enabled: root.collapsible
            hoverEnabled: root.collapsible
            cursorShape: root.collapsible ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.collapsed = !root.collapsed
        }
    }

    // ==========================================
    // 3. حاوية المحتوى الداخلي (Content Column)
    // ==========================================
    ColumnLayout {
        id: cardCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: root.fillContent ? parent.bottom : undefined
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.bottomMargin: 14
        anchors.topMargin: root.headerTotalHeight + 4
        spacing: root.contentSpacing

        opacity: root.collapsed ? 0.0 : 1.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
}