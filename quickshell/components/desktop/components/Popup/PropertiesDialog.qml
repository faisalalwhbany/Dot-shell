// PropertiesDialog.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import QtQuick.Controls
import qs.themes
import qs.components.desktop.components
import qs.services
import qs.modules


M3Popup {
    id: propertiesDialog
    parent: root
    width: 440
    anchors.centerIn: parent
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape


    property var targetInfo: null
    property var extInfo: null
    property bool isLoading: false


    readonly property bool hasRealPath: targetInfo && (targetInfo.isFolder === true || targetInfo.isFile === true) && targetInfo.path

    // ── مجلد تطبيقات؟ وعدد التطبيقات بداخله ──
    readonly property bool isAppFolder: targetInfo && targetInfo.isAppFolder === true
    readonly property int appFolderCount: isAppFolder && targetInfo.apps ? targetInfo.apps.length : 0


    onOpened: {
        extInfo = null
        isLoading = false
        if (hasRealPath) {
            isLoading = true
            propsProcess.targetPath = targetInfo.path
            propsProcess.running = false
            propsProcess.running = true
        }
    }


    Process {
        id: propsProcess
        property string targetPath: ""
        command: ["sh", "-c",
            "p=" + JSON.stringify(targetPath) + "; " +
            "if [ ! -e \"$p\" ]; then echo 'NOTFOUND'; exit 0; fi; " +
            "sz=$(du -sb \"$p\" 2>/dev/null | cut -f1); " +
            "cnt=''; " +
            "if [ -d \"$p\" ]; then cnt=$(find \"$p\" -mindepth 1 2>/dev/null | wc -l); fi; " +
            "perm=$(stat -c '%A' \"$p\" 2>/dev/null); " +
            "owner=$(stat -c '%U' \"$p\" 2>/dev/null); " +
            "grp=$(stat -c '%G' \"$p\" 2>/dev/null); " +
            "mtime=$(stat -c '%y' \"$p\" 2>/dev/null | cut -d'.' -f1); " +
            "ctime=$(stat -c '%w' \"$p\" 2>/dev/null | cut -d'.' -f1); " +
            "[ \"$ctime\" = '-' ] && ctime=$(stat -c '%z' \"$p\" 2>/dev/null | cut -d'.' -f1); " +
            "mime=$(file --mime-type -b \"$p\" 2>/dev/null); " +
            "echo \"OK|$sz|$cnt|$perm|$owner|$grp|$mtime|$ctime|$mime\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                propertiesDialog.isLoading = false
                const text = this.text.trim()
                if (text === "NOTFOUND" || text.length === 0) {
                    propertiesDialog.extInfo = { found: false }
                    return
                }
                const parts = text.split("|")
                propertiesDialog.extInfo = {
                    found: true,
                    sizeBytes: parseInt(parts[1]) || 0,
                    itemCount: parts[2] !== undefined ? parts[2] : "",
                    permissions: parts[3] || "",
                    owner: parts[4] || "",
                    group: parts[5] || "",
                    modified: parts[6] || "",
                    created: parts[7] || "",
                    mimeType: parts[8] || ""
                }
            }
        }
    }


    function formatSize(bytes) {
        if (!bytes || bytes === 0) return "0 بايت"
        const units = ["بايت", "كيلوبايت", "ميجابايت", "جيجابايت", "تيرابايت"]
        let i = 0
        let size = bytes
        while (size >= 1024 && i < units.length - 1) { size /= 1024; i++ }
        return (i === 0 ? size : size.toFixed(2)) + " " + units[i]
    }


    function typeLabel() {
        const info = propertiesDialog.targetInfo
        if (!info) return "—"
        if (info.isTrash === true) return "سلة المهملات"
        if (info.isAppFolder === true) return "مجلد تطبيقات"
        if (info.isFolder === true) return "مجلد"
        if (info.isFile === true) return "ملف"
        return "تطبيق (اختصار)"
    }


    contentItem: Item {
        id: contentWrapper
        implicitWidth: propertiesDialog.width
        implicitHeight: Math.min(contentCol.implicitHeight + 48, 520)


        Flickable {
            id: flick
            anchors.fill: parent
            contentWidth: width
            contentHeight: contentCol.implicitHeight + 48
            clip: true
            boundsBehavior: Flickable.StopAtBounds


            ColumnLayout {
                id: contentCol
                anchors.fill: parent
                anchors.margins: 24
                anchors.topMargin: 44
                spacing: 24
                width: flick.width - 48

                // ── الرأس: أيقونة كبيرة + الاسم + النوع ─────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16


                    Rectangle {
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 64
                        radius: 20
                        color: Theme.m3_surfaceContainerHigh


                        Image {
                            anchors.centerIn: parent
                            width: 40; height: 40
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            source: {
                                const info = propertiesDialog.targetInfo
                                if (!info) return ""
                                if (info.isTrash === true) return Quickshell.iconPath("user-trash", true)
                                if (info.isAppFolder === true) return Quickshell.iconPath(info.iconName || "folder", true)
                                if (info.isFolder === true) return Quickshell.iconPath(info.iconName || "folder", true)
                                if (info.isFile === true) return Quickshell.iconPath(info.iconName || "text-x-generic", true)
                                return info.iconSource && info.iconSource.length > 0
                                    ? info.iconSource
                                    : (info.iconName ? Quickshell.iconPath(info.iconName, true) : "")
                            }
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true


                        Text {
                            text: propertiesDialog.targetInfo ? propertiesDialog.targetInfo.name : ""
                            color: Theme.m3_onSurface
                            font.pixelSize: 22
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: propertiesDialog.typeLabel()
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 14
                        }
                    }
                }


                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.m3_outlineVariant
                    opacity: 0.6
                }


                // ── مؤشر تحميل أثناء فحص القرص ──
                RowLayout {
                    visible: propertiesDialog.isLoading
                    Layout.fillWidth: true
                    spacing: 12


                    BusyIndicator {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        running: propertiesDialog.isLoading
                    }
                    Text {
                        text: "جاري جلب معلومات العنصر..."
                        color: Theme.m3_primary
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                }

                // ── قسم خاص بمجلد التطبيقات: عدد التطبيقات ──
                ColumnLayout {
                    spacing: 8
                    Layout.fillWidth: true
                    visible: propertiesDialog.isAppFolder

                    Text {
                        text: "محتوى المجلد"
                        color: Theme.m3_primary
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: appCountRow.implicitHeight + 24
                        radius: 16
                        color: Theme.m3_surfaceContainerLow

                        RowLayout {
                            id: appCountRow
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                font.family: "Material Symbols Rounded"
                                text: "apps"
                                font.pixelSize: 20
                                color: Theme.m3_primary
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "عدد التطبيقات"
                                color: Theme.m3_onSurface
                                font.pixelSize: 14
                            }
                            Text {
                                text: propertiesDialog.appFolderCount + " تطبيق"
                                color: Theme.m3_onSurface
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }


                // ── قسم المسار الكامل / الأمر التنفيذي ──
                ColumnLayout {
                    spacing: 8
                    Layout.fillWidth: true
                    visible: (propertiesDialog.targetInfo && propertiesDialog.targetInfo.path) ||
                             (propertiesDialog.targetInfo && propertiesDialog.targetInfo.isTrash !== true && !propertiesDialog.hasRealPath && !propertiesDialog.isAppFolder)


                    Text {
                        text: propertiesDialog.hasRealPath ? "المسار الكامل" : "الأمر التنفيذي"
                        color: Theme.m3_primary
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }


                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: pathExecText.implicitHeight + 24
                        radius: 16
                        color: Theme.m3_surfaceContainerLow


                        Text {
                            id: pathExecText
                            anchors.fill: parent
                            anchors.margins: 12
                            text: propertiesDialog.hasRealPath
                                ? (propertiesDialog.targetInfo.path || "—")
                                : ((propertiesDialog.targetInfo && propertiesDialog.targetInfo.exec && propertiesDialog.targetInfo.exec.length > 0)
                                    ? propertiesDialog.targetInfo.exec.join(" ") : "—")
                            color: Theme.m3_onSurface
                            font.pixelSize: 13
                            font.family: "monospace"
                            wrapMode: Text.WrapAnywhere
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }


                // ── معلومات القرص الموسّعة (بشكل شبكي منسق Grid) ──
                GridLayout {
                    columns: 2
                    rowSpacing: 16
                    columnSpacing: 24
                    Layout.fillWidth: true
                    visible: propertiesDialog.extInfo && propertiesDialog.extInfo.found === true

                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Text {
                            text: "الحجم"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.extInfo ? propertiesDialog.formatSize(propertiesDialog.extInfo.sizeBytes) : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        opacity: (propertiesDialog.targetInfo && propertiesDialog.targetInfo.isFolder === true) ? 1 : 0

                        Text {
                            text: "عدد العناصر"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: (propertiesDialog.extInfo && propertiesDialog.extInfo.itemCount !== "")
                                ? propertiesDialog.extInfo.itemCount + " عنصر" : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Text {
                            text: "الصلاحيات"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.extInfo ? (propertiesDialog.extInfo.permissions || "—") : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            font.family: "monospace"
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Text {
                            text: "المالك / المجموعة"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.extInfo
                                ? ((propertiesDialog.extInfo.owner || "—") + " / " + (propertiesDialog.extInfo.group || "—"))
                                : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Text {
                            text: "تاريخ الإنشاء"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.extInfo ? (propertiesDialog.extInfo.created || "—") : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Text {
                            text: "آخر تعديل"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.extInfo ? (propertiesDialog.extInfo.modified || "—") : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                        }
                    }

                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Layout.columnSpan: 2
                        Text {
                            text: "نوع المحتوى (MIME)"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.extInfo ? (propertiesDialog.extInfo.mimeType || "—") : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }


                Text {
                    visible: propertiesDialog.extInfo && propertiesDialog.extInfo.found === false
                    text: "⚠ لم يُعثر على هذا العنصر على القرص (قد يكون قد نُقل أو حُذف)"
                    color: Theme.m3_error
                    font.pixelSize: 14
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }


                // ── صف: الموضع + تاريخ الإضافة (معلومات سطح المكتب) ──
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.m3_outlineVariant
                    opacity: 0.6
                    visible: propertiesDialog.extInfo && propertiesDialog.extInfo.found === true
                }


                GridLayout {
                    columns: 2
                    rowSpacing: 16
                    columnSpacing: 24
                    Layout.fillWidth: true

                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true
                        Text {
                            text: "الموضع على سطح المكتب"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: propertiesDialog.targetInfo
                                ? ("x: " + Math.round(propertiesDialog.targetInfo.x) + "   y: " + Math.round(propertiesDialog.targetInfo.y))
                                : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                        }
                    }


                    ColumnLayout {
                        spacing: 4
                        Layout.fillWidth: true


                        Text {
                            text: "تاريخ الإضافة"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        Text {
                            text: (propertiesDialog.targetInfo && propertiesDialog.targetInfo.dateAdded)
                                ? new Date(propertiesDialog.targetInfo.dateAdded).toLocaleDateString()
                                : "—"
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                        }
                    }
                }
            }
        }


        // ── زر إغلاق أيقوني عائم في أعلى اليمين ──
        Rectangle {
            id: closeIconButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 12
            anchors.rightMargin: 12
            width: 32
            height: 32
            radius: 16
            z: 10
            color: closePropsHover.hovered ? Theme.m3_errorContainer : Theme.m3_surfaceContainerHigh


            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }


            Text {
                anchors.centerIn: parent
                text: "close"
                font.family: "Material Symbols Rounded"
                font.pixelSize: 18
                color: closePropsHover.hovered ? Theme.m3_error : Theme.m3_onSurfaceVariant
                Behavior on color { ColorAnimation { duration: 180 } }
            }


            HoverHandler { id: closePropsHover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                gesturePolicy: TapHandler.WithinBounds
                onTapped: propertiesDialog.close()
            }
        }
    }
}