// IslandSoundFileRow.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: srow

    property string icon: "󰕾"
    property string iconName: ""
    property string label: ""
    property string defaultName: ""
    property string path: ""
    property color accent: Theme.m3_primary

    signal changed(string path)

    readonly property bool custom: path.trim() !== ""
    readonly property bool useMaterial: iconName !== "" || (icon !== "" && /^[a-z0-9_]+$/.test(icon))
    readonly property string resolvedIcon: iconName !== "" ? iconName : icon

    function tr(key, fallback) {
        const v = Translations.t(key)
        return (!v || v === key) ? fallback : v
    }

    function resolved() {
        const p = path.trim()
        return p.startsWith("~/") ? (Quickshell.env("HOME") + p.slice(1)) : p
    }

    onPathChanged: if (pathInput.text !== path) pathInput.text = path

    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    implicitHeight: soundCol.implicitHeight + 22
    radius: 20
    color: srow.custom
           ? Qt.alpha(Theme.m3_primaryContainer, 0.22)
           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
    border.color: srow.custom
                  ? Qt.alpha(Theme.m3_primary, 0.35)
                  : Qt.alpha(Theme.m3_outlineVariant, 0.28)
    border.width: 1

    Behavior on color        { ColorAnimation { duration: 180 } }
    Behavior on border.color { ColorAnimation { duration: 180 } }

    ColumnLayout {
        id: soundCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                width: 28; height: 28; radius: 9
                color: Qt.alpha(srow.accent, 0.15)

                MaterialSymbol {
                    visible: srow.useMaterial
                    anchors.centerIn: parent
                    icon: srow.resolvedIcon
                    size: 16
                    filled: true
                    color: srow.accent
                }

                Text {
                    visible: !srow.useMaterial
                    anchors.centerIn: parent
                    text: srow.icon
                    font.pixelSize: 15
                    color: srow.accent
                }
            }

            Text {
                text: srow.label
                font.pixelSize: 13
                font.weight: Font.Bold
                color: Theme.m3_onSurface
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Rectangle {
                height: 22
                implicitWidth: statusPillTxt.implicitWidth + 12
                radius: 11
                color: srow.custom
                       ? Theme.m3_primaryContainer
                       : Qt.alpha(Theme.m3_onSurface, 0.08)

                Text {
                    id: statusPillTxt
                    anchors.centerIn: parent
                    text: srow.custom ? srow.tr("bat_sound_custom", "مخصص")
                                      : srow.tr("bat_sound_default", "افتراضي")
                    font.pixelSize: 10
                    font.weight: Font.Black
                    color: srow.custom ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: pathInput.activeFocus ? 12 : 19
                color: pathInput.activeFocus
                       ? Theme.m3_surfaceContainerHigh
                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                border.width: pathInput.activeFocus ? 1.5 : 1
                border.color: pathInput.activeFocus
                              ? Theme.m3_primary
                              : Qt.alpha(Theme.m3_outlineVariant, 0.35)

                Behavior on radius       { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on border.color { ColorAnimation  { duration: 160 } }

                TextInput {
                    id: pathInput
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.m3_onSurface
                    font.pixelSize: 12
                    font.family: srow.custom ? "monospace" : Appearance.fontchang
                    clip: true
                    selectByMouse: true
                    text: srow.path
                    onEditingFinished: srow.changed(text.trim())
                }

                Text {
                    anchors.fill: pathInput
                    verticalAlignment: Text.AlignVCenter
                    visible: pathInput.text === "" && !pathInput.activeFocus
                    text: srow.tr("bat_sound_placeholder", "الصوت الافتراضي — أو أدخل مسار ملف")
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }

            IslandIconButton {
                iconName: "folder_open"
                onClicked: { picker.running = false; picker.running = true }
            }

            IslandIconButton {
                iconName: player.running ? "stop" : "play_arrow"
                customTone: Theme.m3_tertiary
                onClicked: {
                    if (player.running) player.running = false
                    else player.running = true
                }
            }

            IslandIconButton {
                iconName: "delete"
                danger: true
                enabledBtn: srow.custom
                onClicked: srow.changed("")
            }
        }
    }

    // استعراض الملفات (zenity ثم kdialog)
    Process {
        id: picker
        command: ["bash", "-c",
            'zenity --file-selection --title="Select sound" ' +
            '--file-filter="Audio | *.ogg *.oga *.wav *.flac *.mp3" 2>/dev/null || ' +
            'kdialog --getopenfilename "$HOME" "Audio (*.ogg *.oga *.wav *.flac *.mp3)" 2>/dev/null']
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim()
                if (p !== "") srow.changed(p)
            }
        }
    }

    // تجربة الصوت الفعلي (المخصص أو الافتراضي)
    Process {
        id: player
        command: ["bash", "-c",
            'f="$1"; [ -f "$f" ] || f="/usr/share/sounds/freedesktop/stereo/$2.oga"; ' +
            '[ -f "$f" ] || exit 1; ' +
            'if command -v pw-play >/dev/null; then pw-play "$f"; ' +
            'elif command -v paplay >/dev/null; then paplay "$f"; ' +
            'else canberra-gtk-play -f "$f"; fi',
            "_", srow.resolved(), srow.defaultName]
    }
}