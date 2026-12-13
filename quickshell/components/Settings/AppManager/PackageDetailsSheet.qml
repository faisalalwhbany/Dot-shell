import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import qs.themes 1.0

Item {
    id: sheet

    property bool open: false
    property string packageName: ""
    property string version: "—"
    property string repo: "—"
    property string descriptionText: "—"
    property string architecture: "—"
    property string urlText: "—"
    property string licenses: "—"
    property string groups: "—"
    property string provides: "—"
    property string dependsOn: "—"
    property string optionalDeps: "—"
    property string requiredBy: "—"
    property string optionalFor: "—"
    property string conflictsWith: "—"
    property string replacesText: "—"
    property string downloadSize: "—"
    property string installedSize: "—"
    property string packager: "—"
    property string buildDate: "—"
    property string validatedBy: "—"
    property string installReason: "—"
    property bool loading: false

    signal close()

    anchors.fill: parent
    z: 140
    visible: open

    function resetData() {
        version = "—"
        repo = "—"
        descriptionText = "—"
        architecture = "—"
        urlText = "—"
        licenses = "—"
        groups = "—"
        provides = "—"
        dependsOn = "—"
        optionalDeps = "—"
        requiredBy = "—"
        optionalFor = "—"
        conflictsWith = "—"
        replacesText = "—"
        downloadSize = "—"
        installedSize = "—"
        packager = "—"
        buildDate = "—"
        validatedBy = "—"
        installReason = "—"
    }

    function openForPackage(name) {
        packageName = name
        resetData()
        open = true
        loading = true
        infoProc.running = false
        infoProc.running = true
    }

    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        opacity: open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                sheet.open = false
                sheet.close()
            }
        }
    }

    ClippingRectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 720)
        height: Math.min(parent.height * 0.86, contentCol.implicitHeight + 40)
        radius: 30
        color: Theme.m3_surfaceContainerLow
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.22)
        border.width: 1
        clip: true
        scale: open ? 1.0 : 0.92
        opacity: open ? 1.0 : 0.0
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0,0,0,0.35)
            shadowBlur: 1.2
            shadowVerticalOffset: 8
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                height: 72
                color: Qt.alpha(Theme.m3_primaryContainer, 0.38)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 14
                    spacing: 12

                    Rectangle {
                        width: 44; height: 44; radius: 22
                        color: Qt.alpha(Theme.m3_primary, 0.10)
                        Text {
                            anchors.centerIn: parent
                            text: "󰏖"
                            font.pixelSize: 22
                            color: Theme.m3_primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: packageName === "" ? "تفاصيل الحزمة" : packageName
                            font.pixelSize: 18
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                        }
                        Text {
                            text: loading ? "جارٍ تحميل المعلومات..." : (repo !== "—" ? repo : "معلومات الحزمة")
                            font.pixelSize: 11
                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.75)
                        }
                    }

                    Rectangle {
                        width: 38; height: 38; radius: 19
                        color: closeM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.10) : Qt.alpha(Theme.m3_onSurface, 0.05)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: closeM.pressed ? 0.88 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.pixelSize: 16
                            color: Theme.m3_onSurfaceVariant
                        }
                        MouseArea {
                            id: closeM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                sheet.open = false
                                sheet.close()
                            }
                        }
                    }
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: contentCol.implicitHeight + 24
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 4
                    contentItem: Rectangle {
                        radius: 2
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.25)
                    }
                }

                ColumnLayout {
                    id: contentCol
                    width: panel.width - 32
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.topMargin: 16
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 22
                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.18)
                        border.width: 1
                        implicitHeight: headerInfo.implicitHeight + 24

                        ColumnLayout {
                            id: headerInfo
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 8

                            RowLayout {
                                spacing: 8
                                Rectangle {
                                    height: 24; radius: 12
                                    width: verTxt.implicitWidth + 16
                                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.85)
                                    Text {
                                        id: verTxt
                                        anchors.centerIn: parent
                                        text: version
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSecondaryContainer
                                    }
                                }
                                Rectangle {
                                    height: 24; radius: 12
                                    width: sizeTxt.implicitWidth + 16
                                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.80)
                                    Text {
                                        id: sizeTxt
                                        anchors.centerIn: parent
                                        text: installedSize
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_onTertiaryContainer
                                    }
                                }
                                Rectangle {
                                    height: 24; radius: 12
                                    width: archTxt.implicitWidth + 16
                                    color: Qt.alpha(Theme.m3_primaryContainer, 0.82)
                                    Text {
                                        id: archTxt
                                        anchors.centerIn: parent
                                        text: architecture
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: descriptionText
                                wrapMode: Text.WordWrap
                                lineHeight: 1.45
                                font.pixelSize: 13
                                color: Qt.alpha(Theme.m3_onSurface, 0.82)
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: [
                                { label: "المستودع", value: repo, icon: "󰒍" },
                                { label: "الرخص", value: licenses, icon: "󰿃" },
                                { label: "الحجم المثبت", value: installedSize, icon: "󰆼" },
                                { label: "حجم التنزيل", value: downloadSize, icon: "󰇚" },
                                { label: "البنية", value: architecture, icon: "󰍛" },
                                { label: "المُحزِّم", value: packager, icon: "󰚝" },
                                { label: "تاريخ البناء", value: buildDate, icon: "󰃰" },
                                { label: "التحقق", value: validatedBy, icon: "󰄬" },
                                { label: "سبب التثبيت", value: installReason, icon: "󰋊" },
                                { label: "الموقع", value: urlText, icon: "󰖟" }
                            ]

                            delegate: Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: cellCol.implicitHeight + 20
                                radius: 18
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.58)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.16)
                                border.width: 1
                                visible: modelData.value !== "" && modelData.value !== "—"

                                ColumnLayout {
                                    id: cellCol
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 4

                                    RowLayout {
                                        spacing: 6
                                        Text {
                                            text: modelData.icon
                                            font.pixelSize: 12
                                            color: Qt.alpha(Theme.m3_primary, 0.72)
                                        }
                                        Text {
                                            text: modelData.label
                                            font.pixelSize: 11
                                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.70)
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.value
                                        wrapMode: Text.WrapAnywhere
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: Theme.m3_onSurface
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 22
                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.18)
                        border.width: 1
                        implicitHeight: depCol.implicitHeight + 24

                        ColumnLayout {
                            id: depCol
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            Text {
                                text: "التبعيات"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }

                            Text {
                                Layout.fillWidth: true
                                text: dependsOn
                                wrapMode: Text.WrapAnywhere
                                font.pixelSize: 12
                                color: Qt.alpha(Theme.m3_onSurface, 0.82)
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 22
                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.18)
                        border.width: 1
                        implicitHeight: extraCol.implicitHeight + 24

                        ColumnLayout {
                            id: extraCol
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            Repeater {
                                model: [
                                    { title: "التبعيات الاختيارية", value: optionalDeps },
                                    { title: "مطلوبة من", value: requiredBy },
                                    { title: "اختياري لـ", value: optionalFor },
                                    { title: "توفر", value: provides },
                                    { title: "تتعارض مع", value: conflictsWith },
                                    { title: "تستبدل", value: replacesText },
                                    { title: "المجموعات", value: groups }
                                ]

                                delegate: ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    visible: modelData.value !== "" && modelData.value !== "—"

                                    Text {
                                        text: modelData.title
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.value
                                        wrapMode: Text.WrapAnywhere
                                        font.pixelSize: 12
                                        color: Qt.alpha(Theme.m3_onSurface, 0.78)
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.preferredHeight: 8 }
                }
            }
        }
    }

    Process {
        id: infoProc
        command: ["/bin/sh", "-c",
            "pacman -Si '" + sheet.packageName + "' 2>/dev/null || yay -Si '" + sheet.packageName + "' 2>/dev/null"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                for (const rawLine of lines) {
                    const line = rawLine.trim()
                    if (!line.includes(":")) continue
                    const idx = line.indexOf(":")
                    const key = line.substring(0, idx).trim()
                    const val = line.substring(idx + 1).trim() || "—"
                    if (key === "Name") sheet.packageName = val
                    else if (key === "Version") sheet.version = val
                    else if (key === "Repository") sheet.repo = val
                    else if (key === "Description") sheet.descriptionText = val
                    else if (key === "Architecture") sheet.architecture = val
                    else if (key === "URL") sheet.urlText = val
                    else if (key === "Licenses") sheet.licenses = val
                    else if (key === "Groups") sheet.groups = val
                    else if (key === "Provides") sheet.provides = val
                    else if (key === "Depends On") sheet.dependsOn = val
                    else if (key === "Optional Deps") sheet.optionalDeps = val
                    else if (key === "Required By") sheet.requiredBy = val
                    else if (key === "Optional For") sheet.optionalFor = val
                    else if (key === "Conflicts With") sheet.conflictsWith = val
                    else if (key === "Replaces") sheet.replacesText = val
                    else if (key === "Download Size") sheet.downloadSize = val
                    else if (key === "Installed Size") sheet.installedSize = val
                    else if (key === "Packager") sheet.packager = val
                    else if (key === "Build Date") sheet.buildDate = val
                    else if (key === "Validated By") sheet.validatedBy = val
                    else if (key === "Install Reason") sheet.installReason = val
                }
                loading = false
            }
        }
        stderr: StdioCollector {
            onStreamFinished: loading = false
        }
    }
}