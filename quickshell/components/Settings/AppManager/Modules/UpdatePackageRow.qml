// UpdatePackageRow.qml — M3 Expressive (محتوى بطاقة لـ SegmentedList.itemContent)
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.themes 1.0
import qs.modules

Item {
    id: row

    // ── تُحقن تلقائياً من SegmentedList ──
    property var  itemData:   null
    property int  itemIndex:  0
    property bool isSelected: false
    property bool isHovered:  false

    // ── مشتقة من البيانات ──
    readonly property string pkgName:    itemData ? itemData.name : ""
    readonly property string pkgTitle:   itemData ? (itemData.title || itemData.name) : ""
    readonly property string pkgCurrent: itemData ? itemData.currentVersion : ""
    readonly property string pkgNew:     itemData ? itemData.newVersion : ""
    readonly property string pkgRepo:    itemData ? (itemData.repo ?? "pacman") : "pacman"
    readonly property real   pkgSize:    itemData ? (itemData.size || 0) : 0
    readonly property bool   isFlatpak:  pkgRepo === "flatpak"

    readonly property var  op:          UpdatesService.pkgOps[pkgName]
    readonly property bool pkgUpdating: !!op && op.status === "running"
    readonly property real pkgProgress: op ? (op.progress ?? 0) : 0.0

    readonly property bool hovered: isHovered || updOneM.containsMouse

    signal updateOne()
    onUpdateOne: UpdatesService.updateSelected([pkgName])

    RowLayout {
        anchors.fill:        parent
        anchors.leftMargin:  16
        anchors.rightMargin: 12
        spacing: 14

        // ── مربع التحديد: دائرة ← مربع مستدير عند التحديد (shape morph) ──
        Rectangle {
            id: checkBox
            Layout.preferredWidth: 26; Layout.preferredHeight: 26
            radius: row.isSelected ? 9 : 13
            color:        row.isSelected ? Theme.m3_primary : "transparent"
            border.color: row.isSelected ? Theme.m3_primary : Qt.alpha(Theme.m3_outline, 0.6)
            border.width: row.isSelected ? 0 : 2
            scale: row.isHovered && !row.isSelected ? 1.1 : 1.0

            Behavior on radius       { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.1 } }
            Behavior on scale        { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.001 } }
            Behavior on color        { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            MaterialSymbol {
                anchors.centerIn: parent
                icon: "check"
                size: 18
                iconWeight: 700
                color: Theme.m3_onPrimary
                opacity: row.isSelected ? 1 : 0
                scale:   row.isSelected ? 1 : 0.2
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Behavior on scale   { SpringAnimation { spring: 5; damping: 0.35; epsilon: 0.001 } }
            }
        }

        // ── حاوية أيقونة الحزمة: تتحول من دائرة إلى مربع مستدير ──
        Rectangle {
            id: iconBg
            Layout.preferredWidth: 48; Layout.preferredHeight: 48
            radius: (row.hovered || row.isSelected || row.pkgUpdating) ? 16 : 24
            color: row.isFlatpak
                ? Qt.alpha(Theme.m3_primary, 0.18)
                : row.pkgRepo === "aur"
                    ? Qt.alpha(Theme.m3_tertiaryContainer,  0.85)
                    : (row.pkgRepo === "extra" || row.pkgRepo === "core" || row.pkgRepo === "pacman")
                        ? Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                        : row.pkgRepo === "multilib"
                            ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
                            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
            Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.1 } }
            Behavior on color  { ColorAnimation { duration: 180 } }

            MaterialSymbol {
                anchors.centerIn: parent
                icon: row.isFlatpak               ? "apps"
                    : row.pkgRepo === "aur"       ? "deployed_code"
                    : row.pkgRepo === "extra"     ? "extension"
                    : row.pkgRepo === "core"      ? "memory"
                    : row.pkgRepo === "multilib"  ? "layers"
                    : row.pkgRepo === "community" ? "groups"
                    : "package_2"
                size: 24
                filled: true
                color: row.isFlatpak              ? Theme.m3_primary
                     : row.pkgRepo === "aur"      ? Theme.m3_onTertiaryContainer
                     : (row.pkgRepo === "extra" || row.pkgRepo === "core" || row.pkgRepo === "pacman")
                                                  ? Theme.m3_onSecondaryContainer
                     : row.pkgRepo === "multilib" ? Theme.m3_onPrimaryContainer
                     : Theme.m3_onSurfaceVariant
                opacity: row.pkgUpdating ? 0.0 : 1.0
                Behavior on opacity { NumberAnimation { duration: 180 } }
            }

            CircularProgressRing {
                anchors.fill: parent
                visible: row.pkgUpdating
                progress: row.pkgProgress
                strokeWidth: 3
                strokeMargin: 2
                ringColor: Theme.m3_tertiary
                trackColor: Qt.alpha(Theme.m3_tertiary, 0.18)

                RotationAnimation on rotation {
                    running: row.pkgUpdating && row.pkgProgress <= 0.04
                    from: 0; to: 360
                    duration: 800
                    loops: Animation.Infinite
                }
            }

            Text {
                anchors.centerIn: parent
                visible: row.pkgUpdating && row.pkgProgress > 0.04
                text: Math.round(row.pkgProgress * 100) + "%"
                font.pixelSize: 10; font.weight: Font.Black
                color: Theme.m3_tertiary
            }
        }

        // ── معلومات الحزمة ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            RowLayout {
                spacing: 8; Layout.fillWidth: true

                Text {
                    text: row.pkgTitle
                    font.pixelSize: 14; font.weight: Font.Bold
                    color: row.pkgUpdating || row.hovered
                        ? Theme.m3_tertiary
                        : row.isSelected ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Rectangle {
                    Layout.preferredHeight: 20; radius: 10
                    Layout.preferredWidth: repoBadgeTxt.implicitWidth + 16
                    color: row.isFlatpak
                        ? Qt.alpha(Theme.m3_primary, 0.18)
                        : row.pkgRepo === "aur"
                            ? Qt.alpha(Theme.m3_tertiaryContainer,  0.95)
                            : (row.pkgRepo === "extra" || row.pkgRepo === "core" || row.pkgRepo === "pacman")
                                ? Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.95)
                    Text {
                        id: repoBadgeTxt
                        anchors.centerIn: parent
                        text: row.pkgRepo
                        font.pixelSize: 9; font.weight: Font.Black
                        font.capitalization: Font.AllUppercase
                        color: row.isFlatpak
                            ? Theme.m3_primary
                            : row.pkgRepo === "aur"
                                ? Theme.m3_onTertiaryContainer
                                : (row.pkgRepo === "extra" || row.pkgRepo === "core" || row.pkgRepo === "pacman")
                                    ? Theme.m3_onSecondaryContainer
                                    : Theme.m3_onSurfaceVariant
                    }
                }
            }

            RowLayout {
                spacing: 6

                Text {
                    text: row.pkgCurrent
                    font.pixelSize: 11; font.strikeout: true
                    color: Qt.alpha(row.isSelected ? Theme.m3_onPrimaryContainer
                                                   : Theme.m3_onSurfaceVariant, 0.55)
                }

                MaterialSymbol {
                    icon: LayoutMirroring.enabled ? "arrow_back" : "arrow_forward"
                    size: 14
                    color: Qt.alpha(Theme.m3_tertiary, 0.9)
                }

                Rectangle {
                    Layout.preferredHeight: 20; radius: 10
                    Layout.preferredWidth: newVerTxt.implicitWidth + 14
                    color: Theme.m3_tertiaryContainer
                    Text {
                        id: newVerTxt
                        anchors.centerIn: parent
                        text: row.pkgNew
                        font.pixelSize: 11; font.weight: Font.Bold
                        color: Theme.m3_onTertiaryContainer
                    }
                }

                // ── حجم التنزيل ──
                Rectangle {
                    visible: row.pkgSize > 0
                    Layout.preferredHeight: 20; radius: 10
                    Layout.preferredWidth: sizeRow.implicitWidth + 14
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.95)

                    RowLayout {
                        id: sizeRow
                        anchors.centerIn: parent
                        spacing: 3
                        MaterialSymbol { icon: "download"; size: 12; color: Theme.m3_onSurfaceVariant }
                        Text {
                            text: UpdatesService.formatSize(row.pkgSize)
                            font.pixelSize: 10; font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                        }
                    }
                }

                // ── معرّف Flatpak (يُخفي اللاحقة //stable) ──
                Text {
                    visible: row.isFlatpak
                    text: row.pkgName.replace(/\/\/stable$/, "")
                    font.pixelSize: 10
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.6)
                    elide: Text.ElideMiddle
                    Layout.fillWidth: true
                }
            }

            // شريط التقدم الخطي
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: row.pkgUpdating ? 8 : 0
                clip: true
                Behavior on Layout.preferredHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                ProgressBar {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    value: Math.max(0.02, row.pkgProgress)
                    barHeight: 4
                    gapSize: 4
                    barColor: Theme.m3_tertiary
                    trackColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.14)
                    opacity: row.pkgUpdating ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }
            }
        }

        // ── زر التحديث الفردي (tonal): يظهر عند التمرير، ويتحول شكله عند الضغط ──
        Rectangle {
            Layout.preferredHeight: 38
            Layout.preferredWidth: installChipRow.implicitWidth + 22
            radius: updOneM.pressed ? 12 : 19
            transformOrigin: Item.Right
            visible: opacity > 0
            opacity: !row.pkgUpdating && row.hovered ? 1 : 0
            scale: updOneM.pressed ? 0.92 : row.hovered ? 1.0 : 0.6
            color: updOneM.containsMouse
                ? Theme.m3_tertiaryContainer
                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.95)

            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on scale   { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.001 } }
            Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
            Behavior on color   { ColorAnimation { duration: 140 } }

            RowLayout {
                id: installChipRow
                anchors.centerIn: parent; spacing: 6

                MaterialSymbol {
                    icon: "system_update_alt"; size: 18
                    color: updOneM.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                }
                Text {
                    text: "تحديث"
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: updOneM.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                    Behavior on color { ColorAnimation { duration: 140 } }
                }
            }

            MouseArea {
                id: updOneM
                anchors.fill: parent
                hoverEnabled: true
                enabled: !row.pkgUpdating && !UpdatesService.updating
                cursorShape: Qt.PointingHandCursor
                onClicked: row.updateOne()
            }
        }

        // ── حالة جارٍ التحديث ──
        RowLayout {
            spacing: 6
            visible: row.pkgUpdating
            opacity: row.pkgUpdating ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 180 } }

            MaterialSymbol {
                id: syncIcon
                icon: "sync"; size: 18
                color: Theme.m3_tertiary
                RotationAnimator {
                    target: syncIcon
                    running: row.pkgUpdating
                    from: 0; to: 360; duration: 1000
                    loops: Animation.Infinite
                }
            }
            Text {
                text: "جارٍ…"
                font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_tertiary
            }
        }
    }
}