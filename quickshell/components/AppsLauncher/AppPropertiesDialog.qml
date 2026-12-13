
// AppPropertiesDialog.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes
import qs.services
import qs.Config
import qs.modules

Popup {
    id: root
    modal: true
    focus: true
    dim: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property var targetApp: null

    // عرض أكبر قليلاً لاستيعاب المساحات الجديدة
    width: 460
    height: contentColumn.implicitHeight + (Appearance.spacing.extraLarge * 2)
    anchors.centerIn: parent

    // هوامش داخلية سخية (سمة أساسية في M3 Expressive)
    padding: Appearance.spacing.extraLarge

    background: Rectangle {
        // زوايا كبيرة جداً للنافذة (Dialogs في M3 تستخدم 28dp عادة)
        radius: Appearance.rounding.extraLarge * 1.2 
        color: Theme.m3_surfaceContainerHigh //Theme.m3_surfaceContainer
        
        // إزالة الحدود (Borders) والاعتماد على الظلال السطحية
        layer.enabled: true
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Appearance.motion.defaultEffect.duration }
            NumberAnimation {
                property: "scale"; from: 0.85; to: 1.0 // تكبير مساحة الانطلاق لحركة أكثر وضوحاً
                duration: Appearance.motion.defaultSpatial.duration
                easing.type: Easing.OutBack // حركة ارتدادية خفيفة (Spring-like) مميزة بـ Expressive
                easing.overshoot: 0.5
            }
        }
    }

    exit: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Appearance.motion.fastEffect.duration }
            NumberAnimation { 
                property: "scale"; from: 1.0; to: 0.90 
                duration: Appearance.motion.fastEffect.duration 
                easing.type: Easing.InCubic
            }
        }
    }

    function _fmtCommand(app) {
        if (!app) return ""
        if (app.command && app.command.length > 0) return app.command.join(" ")
        if (app.execString) return app.execString
        return ""
    }

    function _usageCount(app) {
        if (!app || !app.id) return 0
        return LauncherUsageStore.counts[app.id]?.count || 0
    }

    function _lastUsed(app) {
        if (!app || !app.id) return 0
        return LauncherUsageStore.counts[app.id]?.last || 0
    }

    function _fmtDate(ts) {
        if (!ts || ts <= 0) return "لم يُستخدم بعد"
        const d = new Date(ts)
        return d.toLocaleDateString(Qt.locale("ar"), Locale.LongFormat) + " - " +
               d.toLocaleTimeString(Qt.locale("ar"), Locale.ShortFormat)
    }

    contentItem: ColumnLayout {
        id: contentColumn
        spacing: Appearance.spacing.extraLarge // مسافة أكبر بين الرأس والمحتوى

        // ── 1. الرأس المعبر (Hero Header) ──
        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.spacing.large

            // حاوية الأيقونة (شكل Squircle أو دائري بالكامل)
            Rectangle {
                width: 72
                height: 72
                radius: width / 2 // شكل دائري كامل لتباين أقوى
                color: Theme.m3_secondaryContainer

                AdaptiveIcon {
                    anchors.centerIn: parent
                    size: 48
                    iconItem: Image {
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        asynchronous: true
                        source: root.targetApp
                            ? Quickshell.iconPath(root.targetApp.icon, "application-x-executable")
                            : ""
                        onStatusChanged: if (status === Image.Error) source = Quickshell.iconPath("application-x-executable", "")
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.targetApp?.name || ""
                    color: Theme.m3_onSurface
                    font.pixelSize: Appearance.fontSize.extraLarge // خط أكبر
                    font.weight: Font.Black // وزن أثقل لتعزيز التسلسل الهرمي
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: root.targetApp?.comment || ""
                    visible: text !== ""
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: Appearance.fontSize.normal
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }

            // زر إغلاق علوي دائري مدمج (Icon Button)
            Rectangle {
                Layout.alignment: Qt.AlignTop
                width: 36
                height: 36
                radius: width / 2
                color: _closeMouse.containsMouse ? Theme.m3_surfaceContainerHighest : "transparent"
                Behavior on color { Appearance.ColorFast {} }

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    font.pixelSize: Appearance.fontSize.large
                    color: _closeMouse.containsMouse ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                    Behavior on color { Appearance.ColorFast {} }
                }

                MouseArea {
                    id: _closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }

        // ── 2. تجميع الخصائص داخل حاوية (Surface Grouping بدل الخطوط) ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: propertiesLayout.implicitHeight + (Appearance.spacing.large * 2)
            radius: Appearance.rounding.large
            color: Theme.m3_surfaceContainerLow // لون متباين بلطف عن الخلفية

            ColumnLayout {
                id: propertiesLayout
                anchors.fill: parent
                anchors.margins: Appearance.spacing.large
                spacing: Appearance.spacing.large

                component PropertyRow: RowLayout {
                    property string label: ""
                    property string value: ""
                    property bool copyable: false
                    Layout.fillWidth: true
                    spacing: Appearance.spacing.normal

                    // التسمية
                    Text {
                        Layout.preferredWidth: 120
                        Layout.alignment: Qt.AlignTop
                        text: label
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: Appearance.fontSize.small
                        font.weight: Font.DemiBold
                    }

                    // القيمة
                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        text: value !== "" ? value : "—"
                        color: Theme.m3_onSurface
                        font.pixelSize: Appearance.fontSize.normal
                        wrapMode: Text.WrapAnywhere
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }

                    // زر النسخ المعبر
                    Rectangle {
                        visible: copyable && value !== ""
                        Layout.alignment: Qt.AlignTop
                        width: 32
                        height: 32
                        radius: width / 2
                        color: _copyMouse.pressed ? Theme.m3_secondaryContainer 
                             : _copyMouse.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.5) 
                             : "transparent"
                        Behavior on color { Appearance.ColorFast {} }

                        Text {
                            anchors.centerIn: parent
                            text: "󰆏"
                            font.pixelSize: Appearance.fontSize.normal
                            color: _copyMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            id: _copyMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.clipboardText = value
                        }
                    }
                }

                PropertyRow { label: "المعرف"; value: root.targetApp?.id || ""; copyable: true }
                PropertyRow { label: "الأمر التنفيذي"; value: root._fmtCommand(root.targetApp); copyable: true }
                PropertyRow { label: "عدد الاستخدامات"; value: String(root._usageCount(root.targetApp)) }
                PropertyRow { label: "آخر استخدام"; value: root._fmtDate(root._lastUsed(root.targetApp)) }
                PropertyRow { label: "التصنيفات"; value: (root.targetApp?.categories || []).join("، ") }
            }
        }

        // ── 3. زر الإجراء الرئيسي (Primary Action Button) ──
        /*RowLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignRight

            Item { Layout.fillWidth: true }

            Rectangle {
                width: _closeTxt.implicitWidth + (Appearance.spacing.extraLarge * 2)
                height: 44 // أزرار M3 تكون أطول (عادة 40-48dp)
                radius: height / 2 // شكل كبسولة (Pill) دائري بالكامل
                
                // استخدام Primary للمسة دراماتيكية في Expressive
                color: _closeBtn.pressed ? Theme.m3_primary 
                     : _closeBtn.containsMouse ? Qt.darker(Theme.m3_primary, 1.1) 
                     : Theme.m3_primary
                
                scale: _closeBtn.pressed ? Appearance.pressScale : 1.0
                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.motion.fastSpatial.duration
                        easing.type: Easing.OutBack
                    }
                }
                Behavior on color { Appearance.ColorFast {} }

                Text {
                    id: _closeTxt
                    anchors.centerIn: parent
                    text: "إغلاق"
                    font.pixelSize: Appearance.fontSize.normal
                    font.weight: Font.Bold
                    color: Theme.m3_onPrimary
                }

                MouseArea {
                    id: _closeBtn
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }*/
    }
}