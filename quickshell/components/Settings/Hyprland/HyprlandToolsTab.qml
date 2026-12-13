// components/Settings/Hyprland/HyprlandToolsTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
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

    property bool resetBusy: false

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
            // 1) أدوات التطبيق والمزامنة (Apply & Reload Tools)
            // =================================================================
            ContentCard {
                cardTitle: "أدوات التطبيق والمزامنة"
                cardSubtitle: "دفع التغييرات إلى main.lua وإعادة تحميل إعدادات Hyprland"
                cardIcon: "build"
                cardBadge: "مزامنة"
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── تلميح آلية الحفظ ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: hintRow.implicitHeight + 16
                    radius: 16
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.36)
                    border.color: Qt.alpha(Theme.m3_primary, 0.24)
                    border.width: 1

                    RowLayout {
                        id: hintRow
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8
                        MaterialSymbol { icon: "info"; size: 17; filled: true; color: Theme.m3_primary }
                        Text {
                            text: "تُحفظ الإعدادات تلقائياً في hyprland-settings.json وتُكتب إلى main.lua عند تعديلها."
                            font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                }

                // ── زر تطبيق جميع الإعدادات ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 68
                    radius: applyM.pressed ? 14 : 20
                    color: applyM.pressed
                           ? Qt.alpha(Theme.m3_primary, 0.24)
                           : (applyM.containsMouse ? Qt.alpha(Theme.m3_primary, 0.16) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52))
                    border.color: applyM.containsMouse ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: applyM.containsMouse ? 1.5 : 1
                    scale: applyM.pressed ? 0.98 : 1.0

                    Behavior on color        { ColorAnimation  { duration: 150 } }
                    Behavior on border.color { ColorAnimation  { duration: 150 } }
                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 44; height: 44; radius: 15
                            color: Qt.alpha(Theme.m3_primary, 0.16)
                            border.color: Qt.alpha(Theme.m3_primary, 0.30); border.width: 1
                            MaterialSymbol { anchors.centerIn: parent; icon: "done_all"; size: 21; iconWeight: 600; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "تطبيق جميع الإعدادات"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                            Text {
                                text: "يعيد كتابة كل القيم المحفوظة في JSON إلى main.lua دفعة واحدة"
                                font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            }
                        }

                        MaterialSymbol {
                            icon: LayoutMirroring.enabled ? "chevron_left" : "chevron_right"
                            size: 20
                            color: Theme.m3_primary
                        }
                    }

                    MouseArea {
                        id: applyM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            tabRoot.controller.applyAll()
                            toolToast.show("تمت كتابة وتطبيق جميع الإعدادات على main.lua بنجاح", Theme.m3_primary)
                        }
                    }
                }

                // ── زر إعادة تحميل Hyprland ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 68
                    radius: reloadM.pressed ? 14 : 20
                    color: reloadM.pressed
                           ? Qt.alpha(Theme.m3_secondary, 0.24)
                           : (reloadM.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.16) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52))
                    border.color: reloadM.containsMouse ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: reloadM.containsMouse ? 1.5 : 1
                    scale: reloadM.pressed ? 0.98 : 1.0

                    Behavior on color        { ColorAnimation  { duration: 150 } }
                    Behavior on border.color { ColorAnimation  { duration: 150 } }
                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 44; height: 44; radius: 15
                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                            border.color: Qt.alpha(Theme.m3_secondary, 0.30); border.width: 1
                            MaterialSymbol { anchors.centerIn: parent; icon: "refresh"; size: 21; iconWeight: 600; color: Theme.m3_secondary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "إعادة تحميل Hyprland"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                            Text {
                                text: "يشغّل hyprctl reload لتحديث حالة النظام من ملف الإعدادات الحالي"
                                font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            }
                        }

                        MaterialSymbol {
                            icon: LayoutMirroring.enabled ? "chevron_left" : "chevron_right"
                            size: 20
                            color: Theme.m3_secondary
                        }
                    }

                    MouseArea {
                        id: reloadM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            tabRoot.controller.reload()
                            toolToast.show("تمت إعادة تحميل Hyprland بنجاح", Theme.m3_secondary)
                        }
                    }
                }

                // ── شريط إشعارات الحالة الفوري (Toast Banner) ──
                Rectangle {
                    id: toolToast
                    property string message: ""
                    property color toastAccent: Theme.m3_primary

                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    Layout.maximumHeight: opacity > 0.01 ? (toastRow.implicitHeight + 14) : 0
                    radius: 14
                    color: Qt.alpha(toastAccent, 0.16)
                    border.color: Qt.alpha(toastAccent, 0.38)
                    border.width: 1
                    opacity: 0
                    clip: true

                    function show(msg, accent) {
                        message = msg
                        toastAccent = accent || Theme.m3_primary
                        opacity = 1
                        hideTimer.restart()
                    }

                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }
                    Behavior on Layout.maximumHeight { NumberAnimation { duration: Appearance.fast; easing.type: Easing.OutCubic } }
                    Timer { id: hideTimer; interval: 2800; onTriggered: toolToast.opacity = 0 }

                    RowLayout {
                        id: toastRow
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        anchors.topMargin: 7; anchors.bottomMargin: 7
                        spacing: 8
                        MaterialSymbol { icon: "check_circle"; size: 16; filled: true; color: toolToast.toastAccent }
                        Text {
                            text: toolToast.message
                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSurface
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // =================================================================
            // 2) النسخ الاحتياطي (Backup)
            // =================================================================
            ContentCard {
                cardTitle: "النسخ الاحتياطي"
                cardSubtitle: "حفظ نسخة أمان مؤرخة من ملفات الإعداد قبل التجارب الكبيرة"
                cardIcon: "backup"
                accentColor: Theme.m3_tertiary
                contentSpacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 68
                    radius: backupM.pressed ? 14 : 20
                    color: backupM.pressed
                           ? Qt.alpha(Theme.m3_tertiary, 0.24)
                           : (backupM.containsMouse ? Qt.alpha(Theme.m3_tertiary, 0.16) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52))
                    border.color: backupM.containsMouse ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: backupM.containsMouse ? 1.5 : 1
                    scale: backupM.pressed ? 0.98 : 1.0

                    Behavior on color        { ColorAnimation  { duration: 150 } }
                    Behavior on border.color { ColorAnimation  { duration: 150 } }
                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 44; height: 44; radius: 15
                            color: Qt.alpha(Theme.m3_tertiary, 0.16)
                            border.color: Qt.alpha(Theme.m3_tertiary, 0.30); border.width: 1
                            MaterialSymbol { anchors.centerIn: parent; icon: "save"; size: 21; filled: true; color: Theme.m3_tertiary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "إنشاء نسخة احتياطية الآن"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                            Text {
                                text: "يحفظ نسخة مؤرخة من main.lua وملف JSON للرجوع إليها في أي وقت"
                                font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            }
                        }

                        MaterialSymbol {
                            icon: LayoutMirroring.enabled ? "chevron_left" : "chevron_right"
                            size: 20
                            color: Theme.m3_tertiary
                        }
                    }

                    MouseArea {
                        id: backupM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            tabRoot.controller.backupHyprlandSettings()
                            toolToast.show("تم إنشاء نسخة احتياطية مؤرخة بنجاح", Theme.m3_tertiary)
                        }
                    }
                }
            }

            // =================================================================
            // 3) إعادة التعيين الآمنة (Safe Reset)
            // =================================================================
            ContentCard {
                cardTitle: "إعادة التعيين الآمنة"
                cardSubtitle: "مسح الإعدادات المخصصة والعودة إلى الإعدادات الافتراضية للنظام"
                cardIcon: "restart_alt"
                cardBadge: "إجراء حساس"
                accentColor: Theme.m3_error
                contentSpacing: 10

                // ── تنبيه قبل إعادة التعيين ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: resetHint.implicitHeight + 16
                    radius: 16
                    color: Qt.alpha(Theme.m3_errorContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_error, 0.30)
                    border.width: 1

                    RowLayout {
                        id: resetHint
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8
                        MaterialSymbol { icon: "warning"; size: 17; filled: true; color: Theme.m3_error }
                        Text {
                            text: "يعيد قيم HyprlandConfig إلى الافتراضي ويمسح محتوى main.lua (مع إنشاء نسخة احتياطية تلقائية قبل المسح)."
                            font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                }

                // ── زر إعادة التعيين ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 68
                    radius: resetBtnM.pressed ? 14 : 20
                    color: resetBtnM.pressed
                           ? Qt.alpha(Theme.m3_error, 0.24)
                           : (resetBtnM.containsMouse ? Qt.alpha(Theme.m3_error, 0.16) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52))
                    border.color: resetBtnM.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.35)
                    border.width: resetBtnM.containsMouse ? 1.5 : 1
                    scale: resetBtnM.pressed ? 0.98 : 1.0

                    Behavior on color        { ColorAnimation  { duration: 150 } }
                    Behavior on border.color { ColorAnimation  { duration: 150 } }
                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 44; height: 44; radius: 15
                            color: Qt.alpha(Theme.m3_error, 0.16)
                            border.color: Qt.alpha(Theme.m3_error, 0.32); border.width: 1
                            MaterialSymbol { anchors.centerIn: parent; icon: "delete_forever"; size: 21; filled: true; color: Theme.m3_error }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "إعادة تعيين إعدادات Hyprland"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_error }
                            Text {
                                text: "يمسح main.lua ويعيد JSON إلى القيم الافتراضية — يتطلب تأكيداً"
                                font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            }
                        }

                        MaterialSymbol {
                            icon: LayoutMirroring.enabled ? "chevron_left" : "chevron_right"
                            size: 20
                            color: Theme.m3_error
                        }
                    }

                    MouseArea {
                        id: resetBtnM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: resetDialog.open()
                    }
                }
            }

            Item { height: 22 }
        }
    }

    // =========================================================================
    // نافذة تأكيد إعادة التعيين (Material 3 Expressive Dialog)
    // =========================================================================
    Item {
        id: resetDialog
        anchors.fill: parent
        visible: opacity > 0
        opacity: 0
        z: 100

        function open() { opacity = 1 }
        function close() { opacity = 0 }

        Behavior on opacity { NumberAnimation { duration: 180 } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.58)
            MouseArea { anchors.fill: parent; onClicked: resetDialog.close() }
        }

        Rectangle {
            id: resetCard
            anchors.centerIn: parent
            width: Math.min(400, parent.width - 32)
            implicitHeight: dialogCol.implicitHeight + 44
            radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_error, 0.35)
            border.width: 1
            scale: resetDialog.opacity > 0 ? 1.0 : 0.90

            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.amplitude: 0.5 } }

            // إطار زجاجي داخلي رفيع
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 27
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, 0.06)
                border.width: 1
            }

            ColumnLayout {
                id: dialogCol
                anchors.fill: parent
                anchors.margins: 22
                spacing: 12

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 52; height: 52; radius: 18
                    color: Qt.alpha(Theme.m3_error, 0.16)
                    border.color: Qt.alpha(Theme.m3_error, 0.30); border.width: 1
                    MaterialSymbol { anchors.centerIn: parent; icon: "delete_forever"; size: 26; filled: true; color: Theme.m3_error }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "مسح إعدادات Hyprland؟"
                    font.pixelSize: 16
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }

                Text {
                    Layout.fillWidth: true
                    text: "سيتم إنشاء نسخة احتياطية أولاً، ثم حذف محتويات main.lua وإعادة ملف JSON إلى القيم الافتراضية. لا يمكن التراجع إلا باستعادة النسخة الاحتياطية."
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                }

                Item { height: 4 }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // زر إلغاء
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 44
                        radius: cancelM.pressed ? 14 : 22
                        color: cancelM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3); border.width: 1
                        scale: cancelM.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: "إلغاء"
                            font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                        }
                        MouseArea {
                            id: cancelM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: resetDialog.close()
                        }
                    }

                    // زر تأكيد المسح
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1.3
                        height: 44
                        radius: confirmM.pressed ? 14 : 22
                        color: confirmM.pressed ? Qt.alpha(Theme.m3_error, 0.85) : Theme.m3_error
                        scale: confirmM.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol { icon: "delete_sweep"; size: 17; filled: true; color: Theme.m3_onError }
                            Text {
                                text: "مسح وإعادة تعيين"
                                font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onError
                            }
                        }
                        MouseArea {
                            id: confirmM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                resetDialog.close()
                                tabRoot.resetBusy = true
                                tabRoot.controller.resetHyprlandSettings()
                                tabRoot.resetBusy = false
                                toolToast.show("تمت إعادة تعيين إعدادات Hyprland إلى الوضع الافتراضي", Theme.m3_error)
                            }
                        }
                    }
                }
            }
        }
    }
}