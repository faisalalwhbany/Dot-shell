// UpdatesTab.qml — M3 Expressive
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.services
import qs.themes 1.0
import qs.components.Settings
import qs.modules

Item {
    id: root

    Component.onCompleted: UpdatesService.check()

    property bool   _updateDone:   false
    property bool   _updateFailed: false
    property string _errorText:    ""
    property string repoFilter:    "all"
    property string searchQuery:   ""

    readonly property bool busy: UpdatesService.checking || UpdatesService.updating
    readonly property bool _idle: UpdatesService.updates.length === 0 || _updateDone

    readonly property var repoCounts: {
        const m = {}
        const list = UpdatesService.updates || []
        for (let i = 0; i < list.length; i++) {
            const r = list[i].repo ?? "pacman"
            m[r] = (m[r] || 0) + 1
        }
        return m
    }

    readonly property var repoList: ["all"].concat(Object.keys(repoCounts).sort())

    readonly property var filtered: {
        const list = UpdatesService.updates || []
        const q = searchQuery.trim().toLowerCase()
        const out = []
        for (let i = 0; i < list.length; i++) {
            const p = list[i]
            if (repoFilter !== "all" && (p.repo ?? "pacman") !== repoFilter) continue
            if (q !== "" && p.name.toLowerCase().indexOf(q) === -1
                && (p.title ?? "").toLowerCase().indexOf(q) === -1) continue
            out.push(p)
        }
        return out
    }

    readonly property bool allFilteredSelected: {
        UpdatesService.selectedCount
        if (filtered.length === 0) return false
        for (let i = 0; i < filtered.length; i++)
            if (!UpdatesService.isSelected(filtered[i].name)) return false
        return true
    }

    function toggleAllFiltered() {
        const select = !allFilteredSelected
        for (let i = 0; i < filtered.length; i++) {
            const n = filtered[i].name
            if (UpdatesService.isSelected(n) !== select) UpdatesService.toggleSelect(n)
        }
    }

    function clearSelection() { UpdatesService.deselectAll() }
    function repoLabel(r) { return r === "all" ? "الكل" : r }

    Connections {
        target: UpdatesService
        function onUpdateFinished(success) {
            root._updateDone   = success
            root._updateFailed = !success
            root._errorText    = success ? "" : (UpdatesService.updateError || "حدث خطأ غير معروف")
            if (success) doneTimer.restart()
        }
        function onUpdatingChanged() {
            if (UpdatesService.updating) { root._updateFailed = false; root._errorText = "" }
        }
        function onCheckingChanged() {
            if (UpdatesService.checking) { root._updateFailed = false; root._errorText = "" }
        }
    }

    Timer {
        id: doneTimer
        interval: 4000
        onTriggered: root._updateDone = false
    }

    Shortcut { sequence: "F5";     enabled: !root.busy; onActivated: UpdatesService.check() }
    Shortcut { sequence: "Ctrl+A"; enabled: !root.busy && root.filtered.length > 0; onActivated: root.toggleAllFiltered() }
    Shortcut { sequence: "Ctrl+F"; onActivated: searchField.forceActiveFocus() }
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (searchField.text !== "") searchField.text = ""
            else if (UpdatesService.selectedCount > 0) root.clearSelection()
        }
    }

    // ══════════════════════════════════════════════════════════
    // M3 Loading Indicator
    // ══════════════════════════════════════════════════════════
    component M3LoadingIndicator: Item {
        id: loadingRoot
        property color indicatorColor: Theme.m3_primary
        property color containerColor: Qt.alpha(Theme.m3_primaryContainer, 0.55)
        property bool  contained:      true
        property int   containerSize:  48
        property int   shapeSize:      22
        property bool  running:        true

        width: containerSize; height: containerSize

        Rectangle {
            anchors.centerIn: parent
            width:  loadingRoot.contained ? loadingRoot.containerSize : 0
            height: width
            radius: width / 2
            color:  loadingRoot.contained ? loadingRoot.containerColor : "transparent"
            Behavior on color { ColorAnimation { duration: 280 } }
        }

        readonly property var shapeLib: [
            { kind: "burst",   sides: 10, wobble: 0.16 },
            { kind: "cookie",  sides: 9,  wobble: 0.24 },
            { kind: "polygon", sides: 5,  wobble: 0.0  },
            { kind: "pill" },
            { kind: "sunny",   sides: 8,  wobble: 0.55 },
            { kind: "cookie",  sides: 4,  wobble: 0.42 },
            { kind: "oval" }
        ]

        property int  phase: 0
        property real morphT: 0.0

        Canvas {
            id: shapeCanvas
            anchors.centerIn: parent
            width:  loadingRoot.shapeSize * 2.2
            height: loadingRoot.shapeSize * 2.2
            antialiasing: true

            function pathFor(ctx, def, r) {
                const cx = width / 2, cy = height / 2
                if (def.kind === "pill") {
                    const rx = r * 1.55, ry = r * 0.85
                    ctx.beginPath(); ctx.ellipse(cx - rx, cy - ry, rx * 2, ry * 2); return
                }
                if (def.kind === "oval") {
                    const rx = r * 1.25, ry = r * 0.95
                    ctx.beginPath(); ctx.ellipse(cx - rx, cy - ry, rx * 2, ry * 2); return
                }
                const pts = def.sides * 8
                ctx.beginPath()
                for (let i = 0; i <= pts; i++) {
                    const t   = i / pts
                    const ang = t * Math.PI * 2 - Math.PI / 2
                    let rad = r
                    if (def.kind === "polygon") {
                        const seg = Math.PI * 2 / def.sides
                        const localAng = ((ang % seg) + seg) % seg - seg / 2
                        rad = r * (0.92 + 0.08 * Math.cos(localAng * def.sides / 2))
                    } else {
                        rad = r * (1.0 + def.wobble * Math.cos(ang * def.sides))
                    }
                    const x = cx + Math.cos(ang) * rad
                    const y = cy + Math.sin(ang) * rad
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.closePath()
            }

            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const r = loadingRoot.shapeSize * 0.5
                const curDef  = loadingRoot.shapeLib[loadingRoot.phase]
                const nextDef = loadingRoot.shapeLib[(loadingRoot.phase + 1) % loadingRoot.shapeLib.length]
                ctx.fillStyle = loadingRoot.indicatorColor
                ctx.globalAlpha = 1.0 - loadingRoot.morphT
                pathFor(ctx, curDef, r); ctx.fill()
                ctx.globalAlpha = loadingRoot.morphT
                pathFor(ctx, nextDef, r); ctx.fill()
                ctx.globalAlpha = 1.0
            }

            onWidthChanged:  requestPaint()
            onHeightChanged: requestPaint()

            RotationAnimator on rotation {
                running: loadingRoot.running
                from: 0; to: 360; duration: 4666
                loops: Animation.Infinite
                easing.type: Easing.Linear
            }
        }

        onIndicatorColorChanged: shapeCanvas.requestPaint()
        onPhaseChanged:          shapeCanvas.requestPaint()
        onMorphTChanged:         shapeCanvas.requestPaint()

        SequentialAnimation {
            running: loadingRoot.running
            loops: Animation.Infinite
            NumberAnimation { target: loadingRoot; property: "morphT"; from: 0; to: 1; duration: 650; easing.type: Easing.InOutCubic }
            ScriptAction { script: loadingRoot.phase = (loadingRoot.phase + 1) % loadingRoot.shapeLib.length }
            ScriptAction { script: loadingRoot.morphT = 0 }
        }
    }

    // ══════════════════════════════════════════════════════════
    // Layout الرئيسي
    // ══════════════════════════════════════════════════════════
    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── Hero: حاوية بزوايا متباينة (contrasting shapes) ──
        ContentCard {
            cardTitle: ""

            Rectangle {
                id: hero
                Layout.fillWidth: true
                implicitHeight: heroCol.implicitHeight + 36
                clip: true

                topLeftRadius: 44
                topRightRadius: 28
                bottomLeftRadius: 28
                bottomRightRadius: 44

                readonly property color fgMain: UpdatesService.checking ? Theme.m3_onSecondaryContainer
                                              : root._updateFailed      ? Theme.m3_onErrorContainer
                                              : root._idle              ? Theme.m3_onPrimaryContainer
                                              : Theme.m3_onTertiaryContainer

                color: UpdatesService.checking
                    ? Theme.m3_secondaryContainer
                    : root._updateFailed
                        ? Theme.m3_errorContainer
                        : root._idle
                            ? Theme.m3_primaryContainer
                            : Theme.m3_tertiaryContainer
                Behavior on color { ColorAnimation { duration: 320; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    id: heroCol
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        // مؤشر الحالة: الحاوية تغيّر شكلها بحسب الحالة
                        Item {
                            Layout.preferredWidth: 64; Layout.preferredHeight: 64

                            M3LoadingIndicator {
                                anchors.centerIn: parent
                                visible: UpdatesService.checking
                                running: UpdatesService.checking
                                containerSize: 60; shapeSize: 26
                                indicatorColor: Theme.m3_secondary
                                containerColor: Qt.alpha(Theme.m3_secondary, 0.18)
                            }

                            Item {
                                anchors.centerIn: parent
                                visible: UpdatesService.updating
                                width: 60; height: 60

                                CircularProgressRing {
                                    id: circProgress
                                    anchors.fill: parent
                                    strokeWidth: 6
                                    ringColor: Theme.m3_tertiary
                                    trackColor: Qt.alpha(Theme.m3_onTertiaryContainer, 0.18)
                                    progress: UpdatesService.progress
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: circProgress.progress > 0
                                    text: Math.round(circProgress.progress * 100) + "%"
                                    font.pixelSize: circProgress.width * 0.24
                                    font.weight: Font.Black
                                    color: circProgress.ringColor
                                }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                visible: !root.busy
                                width: 60; height: 60
                                radius: root._updateFailed ? 18 : root._idle ? 30 : 22
                                color: root._updateFailed ? Qt.alpha(Theme.m3_error, 0.18)
                                     : root._idle         ? Qt.alpha(Theme.m3_primary, 0.2)
                                     : Qt.alpha(Theme.m3_tertiary, 0.2)
                                Behavior on radius { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.1 } }
                                Behavior on color  { ColorAnimation { duration: 240 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: root._updateFailed ? "error"
                                        : root._idle         ? "check_circle"
                                        : "system_update_alt"
                                    filled: true; size: 32; animateChange: true
                                    color: root._updateFailed ? Theme.m3_error
                                         : root._idle         ? Theme.m3_primary
                                         : Theme.m3_tertiary
                                }
                            }
                        }

                        // عنوان بخط ثقيل (emphasized typography)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: UpdatesService.checking             ? "جارٍ فحص التحديثات..."
                                    : root._updateDone                   ? "تم التحديث بنجاح"
                                    : root._updateFailed                 ? "فشل تطبيق التحديثات"
                                    : UpdatesService.updating             ? "جارٍ تثبيت التحديثات..."
                                    : UpdatesService.updates.length === 0 ? "النظام محدَّث"
                                    : UpdatesService.updates.length + " تحديث متاح"
                                font.pixelSize: 22; font.weight: Font.Black
                                color: hero.fgMain
                                Behavior on color { ColorAnimation { duration: 240 } }
                            }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root._updateFailed && root._errorText !== ""
                                    ? root._errorText.split("\n")[0]
                                    : UpdatesService.updating && UpdatesService.retryNote !== ""
                                        ? UpdatesService.retryNote
                                        : UpdatesService.updating
                                            ? (UpdatesService.currentPkg !== ""
                                                ? "جارٍ تثبيت: " + UpdatesService.currentPkg
                                                : "جارٍ تثبيت الحزم، يرجى الانتظار...")
                                            : UpdatesService.checking ? "يتم الاستعلام عن المستودعات..."
                                            : UpdatesService.lastChecked !== "" ? "آخر فحص: " + UpdatesService.lastChecked
                                            : "اضغط على الفحص لمزامنة القائمة"
                                font.pixelSize: 12; font.weight: Font.Medium
                                color: Qt.alpha(hero.fgMain, 0.75)
                            }
                        }

                        // ── مجموعة أزرار: الضغط على زر يوسّعه ويضغط جاره ──
                        RowLayout {
                            spacing: 4

                            // إعادة المحاولة
                            Rectangle {
                                id: retryBtn
                                visible: root._updateFailed
                                Layout.preferredHeight: 48
                                Layout.preferredWidth: (retryRow.implicitWidth + 36) * (retryM.pressed ? 1.14 : 1.0)
                                radius: retryM.pressed ? 16 : 24
                                color: retryM.containsMouse ? Qt.tint(Theme.m3_secondaryContainer, Qt.alpha(Theme.m3_onSecondaryContainer, 0.12)) : Theme.m3_secondaryContainer
                                opacity: root.busy ? 0.38 : 1.0
                                Behavior on Layout.preferredWidth { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.5 } }
                                Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                                Behavior on color   { ColorAnimation { duration: 140 } }
                                Behavior on opacity { NumberAnimation { duration: 160 } }
                                RowLayout {
                                    id: retryRow
                                    anchors.centerIn: parent; spacing: 8
                                    MaterialSymbol { icon: "replay"; size: 20; color: Theme.m3_onSecondaryContainer }
                                    Text { text: "إعادة المحاولة"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSecondaryContainer }
                                }
                                MouseArea {
                                    id: retryM; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor; enabled: !root.busy
                                    onClicked: UpdatesService.check()
                                }
                            }

                            // تحديث الكل (Filled — حجم L)
                            Rectangle {
                                id: updAllBtn
                                visible: UpdatesService.updates.length > 0 && !root._updateFailed
                                Layout.preferredHeight: 48
                                Layout.preferredWidth: (updAllRow.implicitWidth + 40)
                                                       * (updAllM.pressed ? 1.14 : 1.0)
                                                       * (chkM.pressed ? 0.94 : 1.0)
                                radius: updAllM.pressed ? 16 : 24
                                color: updAllM.containsMouse ? Qt.tint(Theme.m3_primary, Qt.alpha(Theme.m3_onPrimary, 0.12)) : Theme.m3_primary
                                opacity: root.busy ? 0.38 : 1.0
                                Behavior on Layout.preferredWidth { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.5 } }
                                Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                                Behavior on color   { ColorAnimation { duration: 140 } }
                                Behavior on opacity { NumberAnimation { duration: 160 } }
                                RowLayout {
                                    id: updAllRow
                                    anchors.centerIn: parent; spacing: 8
                                    MaterialSymbol { icon: "system_update_alt"; size: 20; color: Theme.m3_onPrimary }
                                    Text {
                                        text: UpdatesService.updating ? "جارٍ التثبيت..." : "تحديث الكل"
                                        font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onPrimary
                                    }
                                }
                                MouseArea {
                                    id: updAllM; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor; enabled: !root.busy
                                    onClicked: UpdatesService.updateAll()
                                }
                            }

                            // الفحص (Icon button — tonal)
                            Rectangle {
                                id: chkBtn
                                Layout.preferredHeight: 48
                                Layout.preferredWidth: 48 * (chkM.pressed ? 1.14 : 1.0) * (updAllM.pressed ? 0.94 : 1.0)
                                radius: chkM.pressed ? 16 : 24
                                color: chkM.containsMouse ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.2)
                                opacity: root.busy ? 0.38 : 1.0
                                Behavior on Layout.preferredWidth { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.5 } }
                                Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                                Behavior on color   { ColorAnimation { duration: 140 } }
                                Behavior on opacity { NumberAnimation { duration: 160 } }

                                MaterialSymbol {
                                    id: refreshIcon
                                    anchors.centerIn: parent
                                    icon: "refresh"; size: 24
                                    color: chkM.containsMouse ? Theme.m3_onPrimary : Theme.m3_primary
                                    RotationAnimator {
                                        target: refreshIcon
                                        running: UpdatesService.checking
                                        loops: Animation.Infinite
                                        from: 0; to: 360; duration: 1000
                                        onRunningChanged: if (!running) refreshIcon.rotation = 0
                                    }
                                }
                                MouseArea {
                                    id: chkM
                                    anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: !root.busy
                                    onClicked: UpdatesService.check()
                                }
                            }
                        }
                    }

                    // رقاقات إحصائية
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: UpdatesService.updates.length > 0 && !UpdatesService.checking

                        Rectangle {
                            Layout.preferredHeight: 30
                            Layout.preferredWidth: stat1.implicitWidth + 22
                            radius: 15
                            color: Qt.alpha(Theme.m3_surface, 0.4)
                            RowLayout {
                                id: stat1
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "inventory_2"; size: 16; color: hero.fgMain }
                                Text { text: UpdatesService.updates.length + " حزمة"; font.pixelSize: 12; font.weight: Font.Bold; color: hero.fgMain }
                            }
                        }

                        Rectangle {
                            visible: UpdatesService.totalDownloadSize > 0
                            Layout.preferredHeight: 30
                            Layout.preferredWidth: statSize.implicitWidth + 22
                            radius: 15
                            color: Qt.alpha(Theme.m3_surface, 0.4)
                            RowLayout {
                                id: statSize
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "cloud_download"; size: 16; color: hero.fgMain }
                                Text {
                                    text: UpdatesService.formatSize(UpdatesService.totalDownloadSize)
                                    font.pixelSize: 12; font.weight: Font.Bold; color: hero.fgMain
                                }
                            }
                        }

                        Rectangle {
                            visible: UpdatesService.selectedCount > 0
                            Layout.preferredHeight: 30
                            Layout.preferredWidth: stat2.implicitWidth + 22
                            radius: 15
                            color: Theme.m3_primary
                            RowLayout {
                                id: stat2
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "task_alt"; size: 16; color: Theme.m3_onPrimary }
                                Text { text: UpdatesService.selectedCount + " محدد"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onPrimary }
                            }
                        }

                        Rectangle {
                            visible: root.repoList.length > 2
                            Layout.preferredHeight: 30
                            Layout.preferredWidth: stat3.implicitWidth + 22
                            radius: 15
                            color: Qt.alpha(Theme.m3_surface, 0.4)
                            RowLayout {
                                id: stat3
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "dns"; size: 16; color: hero.fgMain }
                                Text { text: (root.repoList.length - 1) + " مستودعات"; font.pixelSize: 12; font.weight: Font.Bold; color: hero.fgMain }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    ProgressBar {
                        visible: UpdatesService.updating
                        Layout.fillWidth: true
                        value: UpdatesService.progress
                        barHeight: 8
                        barColor: Theme.m3_tertiary
                        trackColor: Qt.alpha(Theme.m3_onTertiaryContainer, 0.16)
                    }
                }
            }
        }

        // ── صندوق رسالة الخطأ ────────────────────────────────
        ContentCard {
            cardTitle: ""
            visible: root._updateFailed && root._errorText !== ""

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(errFlick.contentHeight + 68, 224)
                radius: 24
                color: Qt.alpha(Theme.m3_errorContainer, 0.5)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_error, 0.35)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "error"; filled: true; size: 20; color: Theme.m3_error }
                        Text {
                            Layout.fillWidth: true
                            text: "سبب فشل التحديث"
                            font.pixelSize: 13; font.weight: Font.Black
                            color: Theme.m3_onErrorContainer
                        }

                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34
                            radius: copyM.pressed ? 10 : 17
                            color: copyM.containsMouse ? Qt.alpha(Theme.m3_onErrorContainer, 0.14) : "transparent"
                            Behavior on radius { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                            MaterialSymbol { anchors.centerIn: parent; icon: "content_copy"; size: 18; color: Theme.m3_onErrorContainer }
                            MouseArea {
                                id: copyM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { errText.selectAll(); errText.copy(); errText.deselect() }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34
                            radius: dismissM.pressed ? 10 : 17
                            color: dismissM.containsMouse ? Qt.alpha(Theme.m3_onErrorContainer, 0.14) : "transparent"
                            Behavior on radius { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                            MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 20; color: Theme.m3_onErrorContainer }
                            MouseArea {
                                id: dismissM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root._updateFailed = false; root._errorText = "" }
                            }
                        }
                    }

                    Flickable {
                        id: errFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: errText.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 4 }

                        TextEdit {
                            id: errText
                            width: errFlick.width - 8
                            text: root._errorText
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            font.family: "monospace"
                            font.pixelSize: 11
                            color: Theme.m3_onErrorContainer
                            selectionColor: Theme.m3_error
                            selectedTextColor: Theme.m3_onError
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }
            }
        }

        // ── البحث والفلاتر ───────────────────────────────────
        ContentCard {
            cardTitle: ""
            visible: UpdatesService.updates.length > 0 && !UpdatesService.checking

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10

                // شريط بحث بشكل حبة كاملة
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    radius: 26
                    color: Theme.m3_surfaceContainerHigh
                    border.width: searchField.activeFocus ? 2 : 0
                    border.color: Theme.m3_primary
                    Behavior on border.width { SpringAnimation { spring: 5; damping: 0.5; epsilon: 0.05 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18; anchors.rightMargin: 10
                        spacing: 10

                        MaterialSymbol {
                            icon: "search"; size: 22
                            color: searchField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }

                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            placeholderText: "ابحث عن حزمة...  (Ctrl+F)"
                            placeholderTextColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.6)
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            background: null
                            selectByMouse: true
                            enabled: !UpdatesService.updating
                            onTextChanged: root.searchQuery = text
                        }

                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34
                            radius: clrM.pressed ? 10 : 17
                            visible: searchField.text !== ""
                            color: clrM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                            Behavior on radius { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                            MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 20; color: Theme.m3_onSurfaceVariant }
                            MouseArea {
                                id: clrM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: searchField.text = ""
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    // مجموعة أزرار متصلة (connected button group) — اختيار واحد
                    Flickable {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        contentWidth: chipsRow.implicitWidth
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.HorizontalFlick

                        Row {
                            id: chipsRow
                            spacing: 2
                            height: parent.height

                            Repeater {
                                model: root.repoList

                                delegate: Rectangle {
                                    id: chip
                                    required property string modelData
                                    readonly property bool active: root.repoFilter === modelData
                                    readonly property int  count: modelData === "all"
                                        ? UpdatesService.updates.length
                                        : (root.repoCounts[modelData] || 0)

                                    height: 40
                                    width: chipRow.implicitWidth + 28
                                    anchors.verticalCenter: parent.verticalCenter
                                    // المحدد: حبة كاملة — غير المحدد: مربع بزوايا صغيرة — الضغط: أصغر
                                    radius: chipM.pressed ? 6 : active ? 20 : 10
                                    color: active ? Theme.m3_secondaryContainer
                                         : chipM.containsMouse ? Theme.m3_surfaceContainerHighest
                                         : Theme.m3_surfaceContainerHigh
                                    Behavior on radius { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                                    Behavior on color  { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        id: chipRow
                                        anchors.centerIn: parent
                                        spacing: 6
                                        MaterialSymbol {
                                            visible: chip.active
                                            icon: "check"; size: 18
                                            color: Theme.m3_onSecondaryContainer
                                        }
                                        Text {
                                            text: root.repoLabel(chip.modelData)
                                            font.pixelSize: 13; font.weight: Font.Bold
                                            font.capitalization: chip.modelData === "all" ? Font.MixedCase : Font.AllUppercase
                                            color: chip.active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                        Text {
                                            text: chip.count
                                            font.pixelSize: 12; font.weight: Font.Black
                                            color: chip.active ? Theme.m3_onSecondaryContainer : Qt.alpha(Theme.m3_onSurfaceVariant, 0.7)
                                        }
                                    }
                                    MouseArea {
                                        id: chipM
                                        anchors.fill: parent; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.repoFilter = chip.modelData
                                    }
                                }
                            }
                        }
                    }

                    // تحديد الكل (Text button)
                    Rectangle {
                        Layout.preferredHeight: 40
                        Layout.preferredWidth: selAllRow.implicitWidth + 28
                        radius: selAllM.pressed ? 12 : 20
                        color: selAllM.containsMouse ? Qt.alpha(Theme.m3_primary, 0.14) : "transparent"
                        opacity: (!UpdatesService.updating && root.filtered.length > 0) ? 1.0 : 0.38
                        Behavior on color   { ColorAnimation { duration: 140 } }
                        Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                        RowLayout {
                            id: selAllRow
                            anchors.centerIn: parent; spacing: 6
                            MaterialSymbol {
                                icon: root.allFilteredSelected ? "deselect" : "select_all"
                                size: 20; color: Theme.m3_primary; animateChange: true
                            }
                            Text {
                                text: root.allFilteredSelected ? "إلغاء الكل" : "تحديد الكل"
                                font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_primary
                            }
                        }
                        MouseArea {
                            id: selAllM; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !UpdatesService.updating && root.filtered.length > 0
                            onClicked: root.toggleAllFiltered()
                        }
                    }
                }
            }
        }

        // ── بطاقة القائمة ────────────────────────────────────
        ContentCard {
            cardTitle: UpdatesService.updates.length > 0
                       ? "التحديثات المتاحة (" + root.filtered.length + ")"
                       : "حالة النظام"
            cardIcon: "system_update_alt"
            Layout.fillWidth: true
            fillContent: true
            Layout.bottomMargin: 12

            // لا توجد تحديثات
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 52; Layout.bottomMargin: 52
                spacing: 14
                visible: UpdatesService.updates.length === 0 && !UpdatesService.checking && !UpdatesService.updating

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 104; Layout.preferredHeight: 104
                    Rectangle { anchors.centerIn: parent; width: 104; height: 104; radius: 36; color: Qt.alpha(root._updateFailed ? Theme.m3_errorContainer : Theme.m3_primaryContainer, 0.2) }
                    Rectangle { anchors.centerIn: parent; width: 76;  height: 76;  radius: 26; color: Qt.alpha(root._updateFailed ? Theme.m3_errorContainer : Theme.m3_primaryContainer, 0.38) }
                    Rectangle {
                        anchors.centerIn: parent; width: 54; height: 54; radius: 27
                        color: root._updateFailed ? Theme.m3_errorContainer : Theme.m3_primaryContainer
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: root._updateFailed ? "priority_high" : "check"
                            size: 30; iconWeight: 600
                            color: root._updateFailed ? Theme.m3_error : Theme.m3_primary
                        }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root._updateFailed ? "تعذّر إكمال التحديث"
                        : root._updateDone   ? "اكتمل التحديث!"
                        : "كل شيء محدَّث"
                    font.pixelSize: 18; font.weight: Font.Black
                    color: Qt.alpha(Theme.m3_onSurface, 0.7)
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root._updateFailed ? "التفاصيل في صندوق الخطأ أعلاه"
                        : root._updateDone   ? "تم تثبيت التحديثات بنجاح"
                        : "لا توجد حزم تحتاج إلى تحديث الآن"
                    font.pixelSize: 13; color: Qt.alpha(Theme.m3_onSurface, 0.45)
                }
            }

            // الفحص
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 52; Layout.bottomMargin: 52
                spacing: 16
                visible: UpdatesService.checking && UpdatesService.updates.length === 0

                M3LoadingIndicator {
                    Layout.alignment: Qt.AlignHCenter
                    running: UpdatesService.checking
                    containerSize: 64; shapeSize: 30
                    indicatorColor: Theme.m3_primary
                    containerColor: Qt.alpha(Theme.m3_primaryContainer, 0.7)
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "جارٍ فحص المستودعات..."
                    font.pixelSize: 14; font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurface, 0.55)
                }
            }

            // لا نتائج
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 40; Layout.bottomMargin: 40
                spacing: 12
                visible: UpdatesService.updates.length > 0 && root.filtered.length === 0 && !UpdatesService.checking

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    icon: "search_off"; size: 48
                    color: Qt.alpha(Theme.m3_onSurface, 0.35)
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "لا توجد نتائج مطابقة"
                    font.pixelSize: 15; font.weight: Font.Bold
                    color: Qt.alpha(Theme.m3_onSurface, 0.6)
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: 44
                    Layout.preferredWidth: clrFltRow.implicitWidth + 32
                    radius: clrFltM.pressed ? 14 : 22
                    color: clrFltM.containsMouse ? Qt.tint(Theme.m3_secondaryContainer, Qt.alpha(Theme.m3_onSecondaryContainer, 0.12)) : Theme.m3_secondaryContainer
                    scale: clrFltM.pressed ? 0.95 : 1.0
                    Behavior on radius { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                    Behavior on color  { ColorAnimation { duration: 140 } }
                    Behavior on scale  { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.001 } }
                    RowLayout {
                        id: clrFltRow
                        anchors.centerIn: parent; spacing: 8
                        MaterialSymbol { icon: "filter_alt_off"; size: 20; color: Theme.m3_onSecondaryContainer }
                        Text { text: "مسح الفلاتر"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onSecondaryContainer }
                    }
                    MouseArea {
                        id: clrFltM; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { searchField.text = ""; root.repoFilter = "all" }
                    }
                }
            }

            // القائمة المقسّمة (Expressive segmented list)
            SegmentedList {
                id: pkgList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Math.min(root.filtered.length * 80, 420)
                visible: root.filtered.length > 0 && !UpdatesService.checking

                model: root.filtered
                itemHeight: 78
                itemContent: Component { UpdatePackageRow {} }
                isSelectedFn: function(d, i) { return UpdatesService.isSelected(d.name) }

                onItemClicked: (index, itemData) => {
                    if (!UpdatesService.updating)
                        UpdatesService.toggleSelect(itemData.name)
                }
            }

            // ── شريط أدوات عائم للتثبيت: يدخل بنابض ──
            Item {
                id: selBar
                Layout.fillWidth: true
                readonly property bool shown: UpdatesService.selectedCount > 0 && !UpdatesService.checking
                property real slide: shown ? 0 : 28
                Behavior on slide { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.2 } }

                Layout.preferredHeight: shown ? 72 : 0
                clip: true
                visible: Layout.preferredHeight > 0
                Behavior on Layout.preferredHeight { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 10
                    radius: 30
                    color: Theme.m3_primaryContainer
                    opacity: selBar.shown ? 1 : 0
                    scale: selBar.shown ? 1 : 0.9
                    transform: Translate { y: selBar.slide }
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    Behavior on scale   { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.001 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20; anchors.rightMargin: 10
                        spacing: 10

                        MaterialSymbol { icon: "task_alt"; filled: true; size: 24; color: Theme.m3_onPrimaryContainer }
                        Text {
                            Layout.fillWidth: true
                            text: UpdatesService.selectedCount + " حزمة محددة"
                            font.pixelSize: 15; font.weight: Font.Black
                            color: Theme.m3_onPrimaryContainer
                        }

                        // إلغاء (tonal)
                        Rectangle {
                            Layout.preferredHeight: 44
                            Layout.preferredWidth: (cancelRow.implicitWidth + 32) * (cancelM.pressed ? 1.12 : 1.0) * (instM.pressed ? 0.95 : 1.0)
                            radius: cancelM.pressed ? 14 : 22
                            color: cancelM.containsMouse ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.16) : Qt.alpha(Theme.m3_onPrimaryContainer, 0.08)
                            opacity: UpdatesService.updating ? 0.38 : 1.0
                            Behavior on Layout.preferredWidth { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.5 } }
                            Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                            Behavior on color   { ColorAnimation { duration: 140 } }
                            RowLayout {
                                id: cancelRow
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "close"; size: 20; color: Theme.m3_onPrimaryContainer }
                                Text { text: "إلغاء"; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onPrimaryContainer }
                            }
                            MouseArea {
                                id: cancelM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: !UpdatesService.updating
                                onClicked: root.clearSelection()
                            }
                        }

                        // تثبيت المحدد (filled)
                        Rectangle {
                            Layout.preferredHeight: 44
                            Layout.preferredWidth: (instRow.implicitWidth + 36) * (instM.pressed ? 1.12 : 1.0) * (cancelM.pressed ? 0.95 : 1.0)
                            radius: instM.pressed ? 14 : 22
                            color: instM.containsMouse ? Qt.tint(Theme.m3_primary, Qt.alpha(Theme.m3_onPrimary, 0.12)) : Theme.m3_primary
                            opacity: UpdatesService.updating ? 0.38 : 1.0
                            Behavior on Layout.preferredWidth { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.5 } }
                            Behavior on radius  { SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.1 } }
                            Behavior on color   { ColorAnimation { duration: 140 } }
                            RowLayout {
                                id: instRow
                                anchors.centerIn: parent; spacing: 8
                                MaterialSymbol { icon: "download"; size: 20; color: Theme.m3_onPrimary }
                                Text {
                                    text: UpdatesService.updating ? "جارٍ التثبيت..." : "تثبيت المحدد"
                                    font.pixelSize: 14; font.weight: Font.Bold; color: Theme.m3_onPrimary
                                }
                            }
                            MouseArea {
                                id: instM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: !UpdatesService.updating
                                onClicked: UpdatesService.updateSelected()
                            }
                        }
                    }
                }
            }
        }
    }
}