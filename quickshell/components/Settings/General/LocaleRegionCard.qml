// components/Settings/LocaleRegionCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("locale_title")
    cardIcon: "language"
    cardBadge: SettingsManager.language.toUpperCase()
    accentColor: Theme.m3_primary
    contentSpacing: 10

    // ══════════════════════════════════════════
    // ── State ──
    // ══════════════════════════════════════════
    property string currentTimezone: "..."
    property string currentLocale:   "..."
    property string localTime:       "..."
    property string utcOffset:       "..."
    property string tzSearch:        ""
    property bool   applyingTz:      false
    property bool   applySuccess:    false
    property string applyError:      ""

    Timer {
        interval: 60000; repeat: true; running: true
        onTriggered: timeProc.running = true
    }

    // ══════════════════════════════════════════
    // ── Processes ──
    // ══════════════════════════════════════════
    Process {
        running: true
        command: ["bash", "-c",
            "cat /etc/timezone 2>/dev/null || timedatectl show --property=Timezone --value"]
        stdout: SplitParser {
            onRead: function(l) { if (l.trim()) currentTimezone = l.trim() }
        }
    }

    Process {
        running: true
        command: ["bash", "-c", "locale | grep '^LANG=' | cut -d= -f2"]
        stdout: SplitParser {
            onRead: function(l) { if (l.trim()) currentLocale = l.trim() }
        }
    }

    Process {
        id: timeProc
        running: true
        command: ["bash", "-c", "date '+%H:%M' && date '+%z'"]
        property int _line: 0
        stdout: SplitParser {
            onRead: function(l) {
                if (timeProc._line === 0) localTime = l.trim()
                else utcOffset = "UTC" + l.trim().replace(/(\+|-)(\d{2})(\d{2})/, "$1$2:$3")
                timeProc._line++
            }
        }
        onRunningChanged: { if (!running) _line = 0 }
    }

    Process {
        id: applyTzProc
        running: false
        property string _out: ""
        stdout: SplitParser { onRead: function(l) { applyTzProc._out += l } }
        onRunningChanged: {
            if (!running) {
                applyingTz = false
                if (_out.toLowerCase().includes("failed") || _out.toLowerCase().includes("error")) {
                    applyError = _out.trim()
                } else {
                    applySuccess = true
                    applyErrorTimer.stop()
                    successTimer.restart()
                    timeProc.running = true
                }
                _out = ""
            }
        }
    }

    Timer { id: successTimer;    interval: 2500; onTriggered: applySuccess = false }
    Timer { id: applyErrorTimer; interval: 4000; onTriggered: applyError   = ""    }

    function applyTimezone(tz) {
        applyingTz   = true
        applyError   = ""
        applySuccess = false
        applyTzProc.command = ["bash", "-c",
            "timedatectl set-timezone \"" + tz + "\" 2>&1 || " +
            "sudo ln -sf /usr/share/zoneinfo/" + tz + " /etc/localtime 2>&1"
        ]
        applyTzProc.running = true
        currentTimezone = tz
        SettingsManager.timezone = tz
    }

    // ══════════════════════════════════════════
    // ── معاينة الوقت والتاريخ (Hero Time Card) ──
    // ══════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 84; radius: 22
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.65) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.4) }
        }
        border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1

        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18; spacing: 14

            Rectangle {
                width: 48; height: 48; radius: 16
                color: Theme.m3_primary
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "schedule"; size: 24; filled: true; color: Theme.m3_onPrimary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Text {
                    text: Translations.t("locale_time_now")
                    font.pixelSize: 11; font.weight: Font.Bold
                    color: Theme.m3_onSurfaceVariant
                }
                RowLayout {
                    spacing: 8
                    Text {
                        text: localTime !== "..." ? localTime : "--:--"
                        font.pixelSize: 28; font.weight: Font.Black
                        color: Theme.m3_primary
                    }
                    Rectangle {
                        height: 22; implicitWidth: utcOffsetLbl.implicitWidth + 12; radius: 11
                        color: Theme.m3_primaryContainer
                        visible: utcOffset !== "..."
                        Text {
                            id: utcOffsetLbl; anchors.centerIn: parent
                            text: utcOffset; font.pixelSize: 10; font.weight: Font.Black; font.family: "monospace"
                            color: Theme.m3_onPrimaryContainer
                        }
                    }
                }
            }

            Rectangle { width: 1; height: 44; color: Qt.alpha(Theme.m3_outlineVariant, 0.35) }

            ColumnLayout {
                Layout.preferredWidth: 140; spacing: 3
                RowLayout {
                    spacing: 5
                    MaterialSymbol { icon: "calendar_today"; size: 13; color: Theme.m3_primary }
                    Text {
                        text: Qt.formatDate(new Date(),
                            SettingsManager.dateFormat !== "..." ? SettingsManager.dateFormat : "dd MMM yyyy")
                        font.pixelSize: 12; font.weight: Font.Black
                        color: Theme.m3_onSurface; elide: Text.ElideRight; Layout.fillWidth: true
                    }
                }
                RowLayout {
                    spacing: 5
                    MaterialSymbol { icon: "public"; size: 13; color: Theme.m3_onSurfaceVariant }
                    Text {
                        text: currentTimezone !== "..." ? currentTimezone : "---"
                        font.pixelSize: 10; font.family: "monospace"; font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant; elide: Text.ElideRight; Layout.fillWidth: true
                    }
                }
                RowLayout {
                    visible: currentLocale !== "..."
                    spacing: 5
                    MaterialSymbol { icon: "translate"; size: 13; color: Theme.m3_onSurfaceVariant }
                    Text {
                        text: currentLocale
                        font.pixelSize: 10; color: Theme.m3_onSurfaceVariant
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════
    // ── اللغة والتنسيق ──
    // ══════════════════════════════════════════
    OptionsOption {
        title: Translations.t("locale_language"); icon: "󰗊"
        options: ["العربية", "English"]
        values:  ["ar",      "en"]
        current: SettingsManager.language
        onPicked: function(v) { SettingsManager.language = v }
    }

    OptionsOption {
        title: Translations.t("locale_numbers"); icon: "󰎠"
        options: [
            Translations.t("locale_num_hindi"),
            Translations.t("locale_num_arabic"),
            Translations.t("locale_num_latin")
        ]
        values: ["hindi", "arabic", "latin"]
        current: SettingsManager.numberFormat
        onPicked: function(v) { SettingsManager.numberFormat = v }
    }

    OptionsOption {
        title: Translations.t("locale_time_format"); icon: "󰅐"
        options: [Translations.t("locale_12h"), Translations.t("locale_24h")]
        values:  ["12h", "24h"]
        current: SettingsManager.timeFormat ?? "24h"
        onPicked: function(v) { SettingsManager.timeFormat = v }
    }

    VerticalOptions {
        title: Translations.t("locale_date_format"); icon: "󰸗"
        options: [
            Translations.t("locale_date_dmy"),
            Translations.t("locale_date_mdy"),
            Translations.t("locale_date_ymd"),
            Translations.t("locale_date_d_mmm"),
            Translations.t("locale_date_mmm_d"),
            Translations.t("locale_date_full")
        ]
        values: [
            "dd/MM/yyyy", "MM/dd/yyyy", "yyyy/MM/dd",
            "dd MMM",     "MMM dd",     "dd MMM yyyy"
        ]
        current: SettingsManager.dateFormat
        onPicked: function(v) { SettingsManager.dateFormat = v }
    }

    OptionsOption {
        title: Translations.t("locale_week_start"); icon: "󰃭"
        options: [
            Translations.t("locale_sunday"),
            Translations.t("locale_monday"),
            Translations.t("locale_saturday")
        ]
        values: ["0", "1", "6"]
        current: SettingsManager.weekStart
        onPicked: function(v) { SettingsManager.weekStart = v }
    }

    OptionsOption {
        title: Translations.t("locale_currency"); icon: "󰈷"
        options: ["ر.س", "USD $", "EUR €", "GBP £", "AED د.إ", "EGP ج.م"]
        values:  ["SAR",  "USD",   "EUR",   "GBP",   "AED",    "EGP"]
        current: SettingsManager.currency ?? "SAR"
        onPicked: function(v) { SettingsManager.currency = v }
    }

    // ══════════════════════════════════════════
    // ── المنطقة الزمنية ──
    // ══════════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        headerIcon:     "public"
        headerTitle:    Translations.t("locale_timezone")
        headerSubtitle: currentTimezone !== "..." ? currentTimezone : Translations.t("loading")
        accentColor: Theme.m3_primary

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10; Layout.rightMargin: 10
            Layout.bottomMargin: 6
            spacing: 8

            // حقل البحث عن المنطقة الزمنية
            Rectangle {
                Layout.fillWidth: true; height: 44; radius: 16
                color: tzField.activeFocus ? Theme.m3_surfaceContainerHigh : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                border.color: tzField.activeFocus
                    ? Theme.m3_primary
                    : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                border.width: tzField.activeFocus ? 1.5 : 1

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8
                    MaterialSymbol { icon: "search"; size: 17; color: tzField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant }
                    TextField {
                        id: tzField
                        Layout.fillWidth: true; Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        font.pixelSize: 12; color: Theme.m3_onSurface
                        selectionColor: Qt.alpha(Theme.m3_primary, 0.3)
                        background: Item {}
                        onTextChanged: tzSearch = text.toLowerCase()

                        Text {
                            visible: !tzField.text && !tzField.activeFocus
                            text: Translations.t("locale_tz_search")
                            font: tzField.font
                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    Rectangle {
                        visible: tzField.text.length > 0
                        width: 26; height: 26; radius: 13
                        color: clearTzMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                        MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_onSurfaceVariant }
                        MouseArea {
                            id: clearTzMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { tzField.text = ""; tzSearch = "" }
                        }
                    }
                }
            }

            // مؤشر نجاح/فشل التطبيق
            Rectangle {
                Layout.fillWidth: true
                height: (applySuccess || applyError !== "") ? 38 : 0
                opacity: (applySuccess || applyError !== "") ? 1.0 : 0.0
                radius: 14; clip: true
                color: applySuccess ? Theme.m3_primaryContainer : Theme.m3_errorContainer
                border.color: applySuccess ? Theme.m3_primary : Theme.m3_error
                border.width: 1
                Behavior on height  { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 180 } }

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                    MaterialSymbol {
                        icon: applySuccess ? "check_circle" : "error"
                        size: 16; filled: true
                        color: applySuccess ? Theme.m3_onPrimaryContainer : Theme.m3_onErrorContainer
                    }
                    Text {
                        Layout.fillWidth: true
                        text: applySuccess
                            ? Translations.t("locale_tz_success") + currentTimezone
                            : applyError
                        font.pixelSize: 12; font.weight: Font.Black
                        color: applySuccess ? Theme.m3_onPrimaryContainer : Theme.m3_onErrorContainer
                        elide: Text.ElideRight
                    }
                }
            }

            // قائمة المناطق الزمنية
            Flow {
                Layout.fillWidth: true; spacing: 6

                property var allZones: [
                    { label: "مكة المكرمة",  city: "Riyadh",      value: "Asia/Riyadh",         offset: "+3"   },
                    { label: "الرياض",        city: "Riyadh",      value: "Asia/Riyadh",         offset: "+3"   },
                    { label: "دبي",           city: "Dubai",       value: "Asia/Dubai",          offset: "+4"   },
                    { label: "أبوظبي",        city: "Dubai",       value: "Asia/Dubai",          offset: "+4"   },
                    { label: "الكويت",        city: "Kuwait",      value: "Asia/Kuwait",         offset: "+3"   },
                    { label: "المنامة",       city: "Bahrain",     value: "Asia/Bahrain",        offset: "+3"   },
                    { label: "الدوحة",        city: "Qatar",       value: "Asia/Qatar",          offset: "+3"   },
                    { label: "مسقط",          city: "Muscat",      value: "Asia/Muscat",         offset: "+4"   },
                    { label: "عمّان",         city: "Amman",       value: "Asia/Amman",          offset: "+2"   },
                    { label: "بيروت",         city: "Beirut",      value: "Asia/Beirut",         offset: "+2"   },
                    { label: "دمشق",          city: "Damascus",    value: "Asia/Damascus",       offset: "+2"   },
                    { label: "بغداد",         city: "Baghdad",     value: "Asia/Baghdad",        offset: "+3"   },
                    { label: "القاهرة",       city: "Cairo",       value: "Africa/Cairo",        offset: "+2"   },
                    { label: "الخرطوم",       city: "Khartoum",    value: "Africa/Khartoum",     offset: "+3"   },
                    { label: "صنعاء",         city: "Aden",        value: "Asia/Aden",           offset: "+3"   },
                    { label: "لندن",          city: "London",      value: "Europe/London",       offset: "+0"   },
                    { label: "باريس",         city: "Paris",       value: "Europe/Paris",        offset: "+1"   },
                    { label: "برلين",         city: "Berlin",      value: "Europe/Berlin",       offset: "+1"   },
                    { label: "روما",          city: "Rome",        value: "Europe/Rome",         offset: "+1"   },
                    { label: "مدريد",         city: "Madrid",      value: "Europe/Madrid",       offset: "+1"   },
                    { label: "موسكو",         city: "Moscow",      value: "Europe/Moscow",       offset: "+3"   },
                    { label: "إسطنبول",       city: "Istanbul",    value: "Europe/Istanbul",     offset: "+3"   },
                    { label: "أمستردام",      city: "Amsterdam",   value: "Europe/Amsterdam",    offset: "+1"   },
                    { label: "نيويورك",       city: "New_York",    value: "America/New_York",    offset: "-5"   },
                    { label: "لوس أنجلوس",    city: "Los_Angeles", value: "America/Los_Angeles", offset: "-8"   },
                    { label: "شيكاغو",        city: "Chicago",     value: "America/Chicago",     offset: "-6"   },
                    { label: "تورنتو",        city: "Toronto",     value: "America/Toronto",     offset: "-5"   },
                    { label: "طوكيو",         city: "Tokyo",       value: "Asia/Tokyo",          offset: "+9"   },
                    { label: "بكين",          city: "Shanghai",    value: "Asia/Shanghai",       offset: "+8"   },
                    { label: "مومباي",        city: "Kolkata",     value: "Asia/Kolkata",        offset: "+5.5" },
                    { label: "كراتشي",        city: "Karachi",     value: "Asia/Karachi",        offset: "+5"   },
                    { label: "سنغافورة",      city: "Singapore",   value: "Asia/Singapore",      offset: "+8"   },
                    { label: "سيدني",         city: "Sydney",      value: "Australia/Sydney",    offset: "+10"  },
                    { label: "أوكلاند",       city: "Auckland",    value: "Pacific/Auckland",    offset: "+12"  },
                    { label: "نيروبي",        city: "Nairobi",     value: "Africa/Nairobi",      offset: "+3"   },
                    { label: "UTC",           city: "UTC",         value: "UTC",                 offset: "+0"   }
                ]

                Repeater {
                    model: parent.allZones.filter(function(z) {
                        if (tzSearch === "") return true
                        return z.label.includes(tzSearch)
                            || z.city.toLowerCase().includes(tzSearch)
                            || z.value.toLowerCase().includes(tzSearch)
                            || z.offset.includes(tzSearch)
                    })

                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        property bool isActive:
                            currentTimezone === modelData.value ||
                            currentTimezone.endsWith(modelData.city)

                        height: 34
                        implicitWidth: _tzRow.implicitWidth + 20
                        radius: _tzM.containsPress ? 10 : 17
                        scale: _tzM.containsPress ? 0.94 : 1.0

                        color: isActive
                            ? Theme.m3_primaryContainer
                            : (_tzM.containsMouse
                                ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6))
                        border.color: isActive ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                        border.width: isActive ? 1.5 : 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: _tzRow
                            anchors.centerIn: parent; spacing: 6

                            MaterialSymbol {
                                visible: applyingTz && currentTimezone === modelData.value
                                icon: "progress_activity"; size: 13; color: Theme.m3_tertiary
                                RotationAnimator on rotation {
                                    running: applyingTz && currentTimezone === modelData.value
                                    from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                }
                            }

                            Text {
                                text: modelData.label
                                font.pixelSize: 11
                                font.weight: isActive ? Font.Black : Font.Bold
                                color: isActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            }

                            Rectangle {
                                height: 18; implicitWidth: offsetLbl.implicitWidth + 8; radius: 9
                                color: isActive ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)
                                Text {
                                    id: offsetLbl; anchors.centerIn: parent
                                    text: "UTC" + modelData.offset
                                    font.pixelSize: 9; font.weight: Font.Black; font.family: "monospace"
                                    color: isActive ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                                }
                            }
                        }

                        MouseArea {
                            id: _tzM; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            enabled: !applyingTz
                            onClicked: applyTimezone(modelData.value)
                        }
                    }
                }
            }
        }
    }
}