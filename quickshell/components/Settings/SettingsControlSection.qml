// SettingsControlSection.qml — Material 3 Expressive
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Dialogs
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Flickable {
    id: root
    anchors.fill: parent
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 28
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    property bool resetConfirmPending: false
    property string lastActionText: ""

    function urlToLocalPath(fileUrl) {
        return decodeURIComponent(fileUrl.toString().replace(/^file:\/\//, ""))
    }

    Timer {
        id: resetConfirmTimer
        interval: 4000
        repeat: false
        onTriggered: root.resetConfirmPending = false
    }

    Timer {
        id: restoreReloadTimer
        interval: 250
        repeat: false
        onTriggered: SettingsManager.reloadFromDisk()
    }

    Timer {
        id: importReloadTimer
        interval: 250
        repeat: false
        onTriggered: {
            SettingsManager.reloadFromDisk()
            root.lastActionText = root.tr("تم الاستيراد وتطبيق الإعدادات", "Imported and applied")
        }
    }

    FileDialog {
        id: exportDialog
        title: root.tr("تصدير ملف الإعدادات", "Export Settings File")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: ["JSON files (*.json)"]
        currentFolder: "file://" + Quickshell.env("HOME")
        onAccepted: {
            const dest = root.urlToLocalPath(selectedFile)
            if (!dest) return
            SettingsManager.forceSaveNow()
            Quickshell.execDetached(["cp", "-f", SettingsManager.settingsFilePath, dest])
            root.lastActionText = root.tr("تم التصدير بنجاح", "Exported successfully")
        }
    }

    FileDialog {
        id: importDialog
        title: root.tr("استيراد ملف إعدادات", "Import Settings File")
        fileMode: FileDialog.OpenFile
        nameFilters: ["JSON files (*.json)"]
        currentFolder: "file://" + Quickshell.env("HOME")
        onAccepted: {
            const src = root.urlToLocalPath(selectedFile)
            if (!src) return
            Quickshell.execDetached([
                "sh", "-c",
                'if [ -f "$1" ]; then cp -f "$1" "$2"; fi',
                "sh",
                src,
                SettingsManager.settingsFilePath
            ])
            importReloadTimer.restart()
        }
    }

    Connections {
        target: SettingsManager

        function onSettingsSaved() {
            root.lastActionText = root.tr("تم الحفظ تلقائياً في settings.json", "Saved to settings.json")
        }
        function onSettingsReloaded() {
            root.lastActionText = root.tr("تمت إعادة قراءة الإعدادات من القرص", "Reloaded from disk")
        }
        function onSettingsReset() {
            root.lastActionText = root.tr("تمت إعادة جميع الإعدادات للافتراضية", "Reset to defaults")
        }
        function onSettingsSaveFailed(error) {
            root.lastActionText = root.tr("فشل الحفظ: " + error, "Save failed: " + error)
        }
    }

    ColumnLayout {
        id: mainCol
        width: root.width
        spacing: 14

        // ═════════════════════════════════════════════════════════════════════
        // 1) بطاقة ملف الإعدادات والمزامنة
        // ═════════════════════════════════════════════════════════════════════
        ContentCard {
            Layout.fillWidth: true
            cardTitle:      root.tr("ملف الإعدادات والمزامنة", "Settings File & Sync")
            cardSubtitle:   root.tr("إدارة ملف settings.json المحلي والمزامنة الفورية مع القرص", "Manage local settings.json and live disk synchronization")
            cardIcon:       "data_object"
            cardBadge:      "JSON"
            accentColor:    Theme.m3_primary
            collapsible:    false
            contentSpacing: 12

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                implicitHeight: infoCol.implicitHeight + 24
                radius: 20

                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.42) }
                    GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.28) }
                }
                border.color: Qt.alpha(Theme.m3_primary, 0.24)
                border.width: 1

                ColumnLayout {
                    id: infoCol
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            height: 22
                            implicitWidth: badgeRow.implicitWidth + 14
                            radius: 11
                            color: Qt.alpha(Theme.m3_surface, 0.78)

                            RowLayout {
                                id: badgeRow
                                anchors.centerIn: parent
                                spacing: 5
                                Rectangle {
                                    width: 7; height: 7; radius: 4
                                    color: Theme.m3_primary
                                }
                                Text {
                                    text: root.tr("كتابة ذرية آمنة • مراقبة تلقائية", "Atomic Writes • Auto Watch")
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: root.lastActionText.length > 0
                            text: root.lastActionText
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.m3_primary
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 36
                        radius: 12
                        color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.85)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            MaterialSymbol {
                                icon: "description"
                                size: 16
                                color: Theme.m3_primary
                            }

                            Text {
                                Layout.fillWidth: true
                                text: SettingsManager.settingsFilePath
                                font.pixelSize: 11
                                font.family: "monospace"
                                font.weight: Font.Medium
                                color: Theme.m3_onSurface
                                elide: Text.ElideMiddle
                            }
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                columns: root.width < 520 ? 1 : 2
                columnSpacing: 10
                rowSpacing: 10

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "save"
                    label: root.tr("حفظ فوري الآن", "Save Now")
                    variant: "filled"
                    size: "s"
                    onClicked: SettingsManager.forceSaveNow()
                }

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "sync"
                    label: root.tr("إعادة القراءة من الملف", "Reload from Disk")
                    variant: "tonal"
                    size: "s"
                    onClicked: SettingsManager.reloadFromDisk()
                }

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "open_in_new"
                    label: root.tr("فتح settings.json", "Open settings.json")
                    variant: "outlined"
                    size: "s"
                    onClicked: Quickshell.execDetached(["xdg-open", SettingsManager.settingsFilePath])
                }

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "folder_open"
                    label: root.tr("فتح مجلد الإعدادات", "Open Config Folder")
                    variant: "outlined"
                    size: "s"
                    onClicked: Quickshell.execDetached(["xdg-open", SettingsManager.settingsDirPath])
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // 2) بطاقة النسخ الاحتياطي والتصدير والاستيراد
        // ═════════════════════════════════════════════════════════════════════
        ContentCard {
            Layout.fillWidth: true
            cardTitle:      root.tr("النسخ الاحتياطي والتصدير والاستيراد", "Backup, Export & Import")
            cardSubtitle:   root.tr("احفظ نسخة احتياطية أو صدّر واستورد ملفات الإعدادات بصيغة JSON", "Back up locally or export and import JSON configuration files")
            cardIcon:       "backup"
            cardBadge:      "JSON"
            accentColor:    Theme.m3_secondary
            collapsible:    false
            contentSpacing: 12

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 10

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "file_upload"
                    label: root.tr("تصدير إلى ملف JSON", "Export to JSON")
                    variant: "filled"
                    size: "s"
                    onClicked: exportDialog.open()
                }

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "file_download"
                    label: root.tr("استيراد ملف JSON", "Import JSON File")
                    variant: "tonal"
                    size: "s"
                    onClicked: importDialog.open()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 10

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "content_copy"
                    label: root.tr("إنشاء نسخة احتياطية", "Create Backup")
                    variant: "outlined"
                    size: "s"
                    onClicked: {
                        SettingsManager.forceSaveNow()
                        Quickshell.execDetached([
                            "cp", "-f",
                            SettingsManager.settingsFilePath,
                            SettingsManager.settingsDirPath + "/settings.backup.json"
                        ])
                        root.lastActionText = root.tr("تم حفظ settings.backup.json", "Saved settings.backup.json")
                    }
                }

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "settings_backup_restore"
                    label: root.tr("استعادة النسخة الاحتياطية", "Restore Backup")
                    variant: "outlined"
                    size: "s"
                    onClicked: {
                        Quickshell.execDetached([
                            "sh", "-c",
                            'if [ -f "$1" ]; then cp -f "$1" "$2"; fi',
                            "sh",
                            SettingsManager.settingsDirPath + "/settings.backup.json",
                            SettingsManager.settingsFilePath
                        ])
                        restoreReloadTimer.restart()
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // 3) بطاقة منطقة الخطر — إعادة تعيين الإعدادات للافتراضية
        // ═════════════════════════════════════════════════════════════════════
        ContentCard {
            Layout.fillWidth: true
            cardTitle:      root.tr("إعادة تعيين الإعدادات", "Reset Settings")
            cardSubtitle:   root.tr("إرجاع جميع إعدادات الواجهة والمظهر إلى القيم الافتراضية", "Restore all shell and appearance settings to factory defaults")
            cardIcon:       "restart_alt"
            cardBadge:      root.tr("حساس", "Danger")
            accentColor:    Theme.m3_error
            collapsible:    false
            contentSpacing: 12

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                implicitHeight: warnRow.implicitHeight + 20
                radius: 16
                color: Qt.alpha(Theme.m3_errorContainer, 0.45)
                border.color: Qt.alpha(Theme.m3_error, 0.32)
                border.width: 1

                RowLayout {
                    id: warnRow
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    MaterialSymbol {
                        icon: "warning"
                        size: 20
                        filled: true
                        color: Theme.m3_error
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.tr(
                            "سيؤدي هذا الإجراء إلى إعادة جميع الخصائص المحفوظة في settings.json إلى قيمها الافتراضية فوراً. يفضّل إنشاء نسخة احتياطية أولاً.",
                            "This immediately restores all properties in settings.json to their default values. Creating a backup first is recommended."
                        )
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.m3_onErrorContainer
                        wrapMode: Text.WordWrap
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 10

                M3Button {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: root.resetConfirmPending ? "warning" : "restart_alt"
                    label: root.resetConfirmPending
                           ? root.tr("اضغط مرة أخرى لتأكيد إعادة التعيين", "Click again to confirm reset")
                           : Translations.t("reset_all_settings")
                    variant: "danger"
                    active: root.resetConfirmPending
                    size: "s"
                    onClicked: {
                        if (!root.resetConfirmPending) {
                            root.resetConfirmPending = true
                            resetConfirmTimer.restart()
                        } else {
                            resetConfirmTimer.stop()
                            root.resetConfirmPending = false
                            SettingsManager.resetToDefaults()
                            if (typeof LockSettingsService !== "undefined") {
                                LockSettingsService.resetToDefaults()
                            }
                        }
                    }
                }

                M3Button {
                    visible: root.resetConfirmPending
                    icon: "close"
                    label: Translations.t("cancel")
                    variant: "outlined"
                    size: "s"
                    onClicked: {
                        resetConfirmTimer.stop()
                        root.resetConfirmPending = false
                    }
                }
            }
        }
    }
}