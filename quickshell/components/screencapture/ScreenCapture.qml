//ScreenCapture.qml
//sudo pacman -S ffmpeg wl-clipboard tesseract tesseract-data-ara tesseract-data-eng zbar wf-recorder satty imagemagick
// ScreenCapture.qml
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import qs.themes 1.0
import qs.services

Scope {
    id: root

    // ─── نافذة العد التنازلي العائمة ───
    LazyLoader {
        active: ScreenRecordService.countingDown
        component: PanelWindow {
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore

            Rectangle {
                anchors.centerIn: parent
                width: 120; height: 120; radius: 60
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.92)
                border.color: Theme.m3_primary; border.width: 3

                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.8; shadowColor: "#80000000" }

                Text {
                    anchors.centerIn: parent
                    text: ScreenRecordService.countdownVal.toString()
                    font.pixelSize: 54; font.weight: Font.Bold
                    color: Theme.m3_primary
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ScreenRecordService.cancelCountdown()
                }
            }
        }
    }

    // ─── شريط التحكم العائم أثناء تسجيل الفيديو (مؤشر التسجيل) ───
    LazyLoader {
        active: ScreenRecordService.recording
        component: PanelWindow {
            implicitWidth: 190; implicitHeight: 48
            color: "transparent"
            anchors { top: true; right: true }
            margins { top: 16; right: 16 }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore

            Rectangle {
                anchors.fill: parent
                radius: 24
                color: Qt.alpha(Theme.m3_errorContainer, 0.95)
                border.color: Theme.m3_error; border.width: 1.5

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 0.6
                    shadowVerticalOffset: 3
                    shadowColor: "#45000000"
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10

                    Rectangle {
                        width: 12; height: 12; radius: 6
                        color: Theme.m3_error
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 0.2; duration: 600 }
                            NumberAnimation { from: 0.2; to: 1.0; duration: 600 }
                        }
                    }

                    Text {
                        text: ScreenRecordService.formattedRecordTime
                        font.pixelSize: 14; font.weight: Font.Bold
                        font.family: "monospace"
                        color: Theme.m3_onErrorContainer
                    }

                    Rectangle {
                        width: 68; height: 30; radius: 15
                        color: stopRecHover.containsMouse ? Qt.lighter(Theme.m3_error, 1.1) : Theme.m3_error
                        scale: stopRecHover.pressed ? 0.94 : 1.0
                        Behavior on scale { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰓛 إيقاف"
                            font.pixelSize: 12; font.weight: Font.Bold
                            color: Theme.m3_onError
                        }
                        MouseArea {
                            id: stopRecHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ScreenRecordService.stop()
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════════════════
    //                النافذة الرئيسية لاستوديو الالتقاط
    // ═══════════════════════════════════════════════════════════════
    LazyLoader {
        active: ScreenRecordService.active

        component: PanelWindow {
            id: win

            property bool closing: false
            property bool ready:   false
            property real cursorX: width / 2
            property real cursorY: height / 2
            property rect selectedNormRect: Qt.rect(0, 0, 0, 0)

            // معرفة ما إذا كان الاستوديو في وضع تسجيل الفيديو أو التقاط الصور
            readonly property bool isVideoMode: ScreenRecordService.pendingAction === "record"
            readonly property color accentColor: isVideoMode ? Theme.m3_error : Theme.m3_primary

            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }

            WlrLayershell.layer:         WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace:     "qs:screencapture"

            function close() {
                if (closing) return
                closing = true
                closeAnim.start()
            }

            Connections {
                target: ScreenRecordService
                function onCaptureCompleted(success, filePath, title, message) {
                    win.close()
                }
            }

            // ─── دوال ربط الواجهة بالخدمة الموحدة ───
            function triggerFullscreen(actionType = "save") {
                if (actionType === "record") {
                    triggerFullscreenVideo()
                    return
                }
                screencopy.grabToImage(function(result) {
                    ScreenRecordService.processFullscreen(result, actionType)
                })
            }

            function triggerRegion(normRect, suffix, actionType) {
                if (actionType === "record") {
                    triggerVideoRecord(normRect)
                    return
                }
                screencopy.grabToImage(function(result) {
                    ScreenRecordService.processRegion(result, normRect, suffix, actionType)
                })
            }

            // تسجيل منطقة أو نافذة محددة كفيديو
            function triggerVideoRecord(normRect) {
                var monX = Hyprland.focusedMonitor?.x || 0
                var monY = Hyprland.focusedMonitor?.y || 0
                ScreenRecordService.config.region = true
                ScreenRecordService.startRecording(normRect, container.width, container.height, monX, monY)
                ScreenRecordService.pendingAction = "save"
                win.close()
            }

            // ✅ تسجيل الشاشة الكاملة كفيديو (مع دعم الشاشة الحالية في تعدد الشاشات)
            function triggerFullscreenVideo() {
                var monName = Hyprland.focusedMonitor?.name || ""
                ScreenRecordService.config.region = false
                if (monName !== "") {
                    ScreenRecordService.config.output = monName
                }
                ScreenRecordService.selecting = false
                ScreenRecordService.pendingAction = "save"
                ScreenRecordService.launch("")
                win.close()
            }

            function triggerColorPick() {
                var nx = win.cursorX / container.width
                var ny = win.cursorY / container.height
                screencopy.grabToImage(function(result) {
                    ScreenRecordService.pickColor(result, nx, ny)
                })
            }

            // ─── محرك نسخ الشاشة ───
            ScreencopyView {
                id:            screencopy
                anchors.fill:  parent
                captureSource: win.screen
                z:             -999
                live:          false
                onHasContentChanged: {
                    if (hasContent) {
                        grabToImage(function(result) {
                            frozen.source = result.url
                            readyTimer.start()
                        })
                    }
                }
            }

            Timer {
                id:       readyTimer
                interval: 150
                onTriggered: {
                    win.ready = true
                    if (ScreenRecordService.captureMode === "fullscreen") {
                        win.triggerFullscreen(ScreenRecordService.pendingAction)
                    }
                }
            }

            // ═══════════════════════════════════════════════════════
            //                  مساحة العمل التفاعلية
            // ═══════════════════════════════════════════════════════
            Item {
                anchors.fill: parent
                focus:        true

                LayoutMirroring.enabled: false
                LayoutMirroring.childrenInherit: true

                // ─── اختصارات لوحة المفاتيح ───
                Keys.onEscapePressed: {
                    if (selection.hasSelection) selection.resetSelection()
                    else win.close()
                }
                Keys.onReturnPressed: {
                    if (selection.hasSelection) {
                        win.triggerRegion(win.selectedNormRect, "_region", win.isVideoMode ? "record" : "save")
                    }
                }
                Keys.onEnterPressed: {
                    if (selection.hasSelection) {
                        win.triggerRegion(win.selectedNormRect, "_region", win.isVideoMode ? "record" : "save")
                    }
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_F && (event.modifiers & Qt.ShiftModifier)) {
                        // Shift + F: تسجيل الشاشة الكاملة فيديو فوراً
                        win.triggerFullscreenVideo()
                        event.accepted = true
                    } else if (event.key === Qt.Key_F) {
                        // F: كامل الشاشة (حسب الوضع الحالي صورة أو فيديو)
                        win.triggerFullscreen(win.isVideoMode ? "record" : "save")
                        event.accepted = true
                    } else if (event.key === Qt.Key_V) {
                        // V: التبديل السريع بين وضع الكاميرا (صورة) ووضع الفيديو
                        ScreenRecordService.pendingAction = win.isVideoMode ? "save" : "record"
                        event.accepted = true
                    } else if (event.key === Qt.Key_W) {
                        ScreenRecordService.captureMode = (ScreenRecordService.captureMode === "window") ? "region" : "window"
                        selection.resetSelection()
                        event.accepted = true
                    } else if (event.key === Qt.Key_G) {
                        ScreenRecordService.showGrid = !ScreenRecordService.showGrid
                        event.accepted = true
                    } else if (event.key === Qt.Key_M) {
                        ScreenRecordService.showMagnifier = !ScreenRecordService.showMagnifier
                        event.accepted = true
                    } else if (event.key === Qt.Key_C && (event.modifiers & Qt.ControlModifier)) {
                        if (selection.hasSelection) win.triggerRegion(win.selectedNormRect, "_region", "copy")
                        event.accepted = true
                    } else if (event.key === Qt.Key_C) {
                        win.triggerColorPick()
                        event.accepted = true
                    } else if (event.key === Qt.Key_E && selection.hasSelection) {
                        win.triggerRegion(win.selectedNormRect, "_region", "edit")
                        event.accepted = true
                    } else if (event.key === Qt.Key_O && selection.hasSelection) {
                        win.triggerRegion(win.selectedNormRect, "_region", "ocr")
                        event.accepted = true
                    } else if (event.key === Qt.Key_R) {
                        if (selection.hasSelection) win.triggerVideoRecord(win.selectedNormRect)
                        else win.triggerFullscreenVideo()
                        event.accepted = true
                    }
                }

                // ─── الصورة المجمدة ───
                Image {
                    id:          frozen
                    anchors.fill: parent
                    fillMode:    Image.PreserveAspectFit
                    smooth:      true
                    cache:       false
                    visible:     false
                    onStatusChanged: if (status === Image.Ready) visible = true
                }

                // ─── التعتيم المحيط بمنطقة التحديد ───
                Item {
                    id:      darkOverlay
                    anchors.fill: parent
                    visible: (selection.hasSelection || selection.selecting) && ScreenRecordService.captureMode === "region"

                    Rectangle { y: 0; width: parent.width; height: selection.sy; color: "#88000000" }
                    Rectangle { y: selection.sy + selection.h; width: parent.width; height: parent.height - (selection.sy + selection.h); color: "#88000000" }
                    Rectangle { x: 0; y: selection.sy; width: selection.sx; height: selection.h; color: "#88000000" }
                    Rectangle { x: selection.sx + selection.w; y: selection.sy; width: parent.width - (selection.sx + selection.w); height: selection.h; color: "#88000000" }

                    Rectangle {
                        x: selection.sx; y: selection.sy; width: selection.w; height: selection.h
                        color: "#000000"
                        opacity: ScreenRecordService.processing ? 0.55 : 0
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 42; height: 42; radius: 21
                            color: Qt.alpha(Theme.m3_primaryContainer, 0.95)
                            visible: ScreenRecordService.processing

                            RotationAnimation on rotation {
                                loops: Animation.Infinite; from: 0; to: 360; duration: 850
                                running: ScreenRecordService.processing
                            }

                            Rectangle {
                                width: 8; height: 8; radius: 4
                                anchors.top: parent.top; anchors.topMargin: 5
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: Theme.m3_primary
                            }
                        }
                    }
                }

                // ─── إطار التحديد + شبكة الثلث + المقابض الثمانية ───
                Rectangle {
                    id: outline
                    x: selection.sx; y: selection.sy; width: selection.w; height: selection.h
                    color: "transparent"
                    border.color: win.accentColor
                    border.width: 2
                    radius: 4
                    visible: (selection.selecting || selection.hasSelection) && ScreenRecordService.captureMode === "region"

                    Item {
                        anchors.fill: parent
                        visible: ScreenRecordService.showGrid && parent.width > 60 && parent.height > 60
                        opacity: 0.35

                        Rectangle { x: parent.width / 3; y: 0; width: 1; height: parent.height; color: win.accentColor }
                        Rectangle { x: (parent.width / 3) * 2; y: 0; width: 1; height: parent.height; color: win.accentColor }
                        Rectangle { x: 0; y: parent.height / 3; width: parent.width; height: 1; color: win.accentColor }
                        Rectangle { x: 0; y: (parent.height / 3) * 2; width: parent.width; height: 1; color: win.accentColor }
                    }

                    // سحب وتحريك التحديد
                    MouseArea {
                        anchors.fill: parent
                        enabled: selection.hasSelection && !selection.selecting && !ScreenRecordService.processing
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                        property real startMouseX: 0; property real startMouseY: 0
                        property real startXp: 0;     property real startYp: 0

                        onPressed: mouse => {
                            var g = mapToItem(container, mouse.x, mouse.y)
                            startMouseX = g.x; startMouseY = g.y
                            startXp = selection.xp; startYp = selection.yp
                        }
                        onPositionChanged: mouse => {
                            if (!pressed) return
                            var g = mapToItem(container, mouse.x, mouse.y)
                            var dx = (g.x - startMouseX) / container.width
                            var dy = (g.y - startMouseY) / container.height
                            selection.xp = Math.max(0, Math.min(1 - selection.wp, startXp + dx))
                            selection.yp = Math.max(0, Math.min(1 - selection.hp, startYp + dy))
                            selection.syncRect()
                        }
                        onDoubleClicked: {
                            win.triggerRegion(win.selectedNormRect, "_region", win.isVideoMode ? "record" : "save")
                        }
                    }

                    // المقابض الثمانية لتغيير الحجم
                    Repeater {
                        model: [
                            { hx: 0.0, hy: 0.0, cur: Qt.SizeFDiagCursor, mode: "nw" },
                            { hx: 0.5, hy: 0.0, cur: Qt.SizeVerCursor,   mode: "n"  },
                            { hx: 1.0, hy: 0.0, cur: Qt.SizeBDiagCursor, mode: "ne" },
                            { hx: 1.0, hy: 0.5, cur: Qt.SizeHorCursor,   mode: "e"  },
                            { hx: 1.0, hy: 1.0, cur: Qt.SizeFDiagCursor, mode: "se" },
                            { hx: 0.5, hy: 1.0, cur: Qt.SizeVerCursor,   mode: "s"  },
                            { hx: 0.0, hy: 1.0, cur: Qt.SizeBDiagCursor, mode: "sw" },
                            { hx: 0.0, hy: 0.5, cur: Qt.SizeHorCursor,   mode: "w"  }
                        ]

                        Rectangle {
                            required property var modelData
                            x: outline.width * modelData.hx - 6
                            y: outline.height * modelData.hy - 6
                            width: 12; height: 12; radius: 6
                            color: win.accentColor
                            border.color: Theme.m3_onPrimary
                            border.width: 2
                            visible: selection.hasSelection && !ScreenRecordService.processing

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: parent.modelData.cur

                                property real origX1: 0; property real origY1: 0
                                property real origX2: 0; property real origY2: 0

                                onPressed: {
                                    origX1 = selection.xp; origY1 = selection.yp
                                    origX2 = selection.xp + selection.wp; origY2 = selection.yp + selection.hp
                                }
                                onPositionChanged: mouse => {
                                    if (!pressed) return
                                    var g = mapToItem(container, mouse.x, mouse.y)
                                    var gx = Math.max(0, Math.min(1, g.x / container.width))
                                    var gy = Math.max(0, Math.min(1, g.y / container.height))
                                    var m = parent.modelData.mode

                                    var nx1 = origX1, ny1 = origY1, nx2 = origX2, ny2 = origY2
                                    if (m.indexOf("w") !== -1) nx1 = Math.min(gx, origX2 - 0.01)
                                    if (m.indexOf("e") !== -1) nx2 = Math.max(gx, origX1 + 0.01)
                                    if (m.indexOf("n") !== -1) ny1 = Math.min(gy, origY2 - 0.01)
                                    if (m.indexOf("s") !== -1) ny2 = Math.max(gy, origY1 + 0.01)

                                    selection.xp = nx1; selection.yp = ny1
                                    selection.wp = nx2 - nx1; selection.hp = ny2 - ny1
                                    selection.syncRect()
                                }
                            }
                        }
                    }
                }

                // ─── شارة الأبعاد ───
                Rectangle {
                    visible: (selection.selecting || selection.hasSelection) && ScreenRecordService.captureMode === "region"
                    x: Math.max(8, Math.min(parent.width - width - 8, outline.x + (outline.width - width) / 2))
                    y: outline.y > 44 ? outline.y - height - 8 : outline.y + 8
                    width: coords.implicitWidth + 20; height: 28
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.94); radius: 14

                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.4; shadowVerticalOffset: 2; shadowColor: "#40000000" }

                    Text {
                        id: coords
                        anchors.centerIn: parent
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurface
                        text: (win.isVideoMode ? "🎬 " : "") + Math.round(selection.w) + " × " + Math.round(selection.h) + " px   (" + Math.round(selection.sx) + ", " + Math.round(selection.sy) + ")"
                    }
                }

                // ─── شريط الإجراءات العائم بعد التحديد ───
                Rectangle {
                    id: actionPill
                    visible: selection.hasSelection && !selection.selecting && !ScreenRecordService.processing && ScreenRecordService.captureMode === "region"
                    x: Math.max(12, Math.min(parent.width - width - 12, outline.x + (outline.width - width) / 2))
                    y: (outline.y + outline.height + height + 85 < parent.height)
                        ? (outline.y + outline.height + 12)
                        : Math.max(12, outline.y - height - 42)
                    width: actionRow.implicitWidth + 20
                    height: 44; radius: 22
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.96)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5); border.width: 1
                    z: 50

                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.6; shadowVerticalOffset: 4; shadowColor: "#50000000" }

                    RowLayout {
                        id: actionRow
                        anchors.centerIn: parent
                        spacing: 4

                        Rectangle {
                            Layout.preferredWidth: 82; Layout.preferredHeight: 34; radius: 17
                            color: saveAct.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: "󰆓"; font.pixelSize: 14; color: saveAct.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                Text { text: "حفظ"; font.pixelSize: 12; font.weight: Font.Bold; color: saveAct.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                            }
                            MouseArea {
                                id: saveAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.triggerRegion(win.selectedNormRect, "_region", "save")
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 74; Layout.preferredHeight: 34; radius: 17
                            color: copyAct.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.9) : "transparent"
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: "󰆏"; font.pixelSize: 14; color: Theme.m3_onSurface }
                                Text { text: "نسخ"; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.m3_onSurface }
                            }
                            MouseArea {
                                id: copyAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.triggerRegion(win.selectedNormRect, "_region", "copy")
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 76; Layout.preferredHeight: 34; radius: 17
                            color: editAct.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.9) : "transparent"
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: "󰏫"; font.pixelSize: 14; color: Theme.m3_onSurface }
                                Text { text: "تعديل"; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.m3_onSurface }
                            }
                            MouseArea {
                                id: editAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.triggerRegion(win.selectedNormRect, "_region", "edit")
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: Qt.alpha(Theme.m3_outline, 0.3) }

                        Rectangle {
                            Layout.preferredWidth: 68; Layout.preferredHeight: 34; radius: 17
                            color: ocrAct.containsMouse ? Qt.alpha(Theme.m3_tertiaryContainer, 0.9) : "transparent"
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: "󰗊"; font.pixelSize: 14; color: Theme.m3_onSurface }
                                Text { text: "OCR"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface }
                            }
                            MouseArea {
                                id: ocrAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.triggerRegion(win.selectedNormRect, "_region", "ocr")
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 60; Layout.preferredHeight: 34; radius: 17
                            color: qrAct.containsMouse ? Qt.alpha(Theme.m3_tertiaryContainer, 0.9) : "transparent"
                            Row {
                                anchors.centerIn: parent; spacing: 4
                                Text { text: "󰐲"; font.pixelSize: 14; color: Theme.m3_onSurface }
                                Text { text: "QR"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface }
                            }
                            MouseArea {
                                id: qrAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.triggerRegion(win.selectedNormRect, "_region", "qr")
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 74; Layout.preferredHeight: 34; radius: 17
                            color: recAct.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_errorContainer, 0.9)
                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: "󰕧"; font.pixelSize: 14; color: recAct.containsMouse ? Theme.m3_onError : Theme.m3_error }
                                Text { text: "فيديو"; font.pixelSize: 12; font.weight: Font.Bold; color: recAct.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                            }
                            MouseArea {
                                id: recAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.triggerVideoRecord(win.selectedNormRect)
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: Qt.alpha(Theme.m3_outline, 0.3) }

                        Rectangle {
                            Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                            color: resetAct.containsMouse ? Qt.alpha(Theme.m3_errorContainer, 0.8) : "transparent"
                            Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 14; color: Theme.m3_onSurface }
                            MouseArea {
                                id: resetAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: selection.resetSelection()
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════════════
                //            منطقة الرسم والتقاط النوافذ والألوان
                // ═══════════════════════════════════════════════════════
                Item {
                    id: container
                    anchors.fill: parent

                    MouseArea {
                        id: selection
                        anchors.fill: parent
                        enabled: win.ready && (ScreenRecordService.captureMode === "region" || ScreenRecordService.captureMode === "color") && !ScreenRecordService.processing
                        hoverEnabled: true
                        cursorShape: Qt.CrossCursor

                        property real x1: 0; property real y1: 0
                        property real x2: 0; property real y2: 0
                        property bool selecting:    false
                        property bool hasSelection: false

                        property real xp: 0; property real yp: 0
                        property real wp: 0; property real hp: 0

                        property real sx: xp * parent.width
                        property real sy: yp * parent.height
                        property real w:  wp * parent.width
                        property real h:  hp * parent.height

                        function syncRect() {
                            win.selectedNormRect = Qt.rect(xp, yp, wp, hp)
                        }

                        function resetSelection() {
                            selecting = false
                            hasSelection = false
                            xp = 0; yp = 0; wp = 0; hp = 0
                        }

                        onPressed: mouse => {
                            win.cursorX = mouse.x
                            win.cursorY = mouse.y

                            if (ScreenRecordService.captureMode === "color") {
                                win.triggerColorPick()
                                return
                            }

                            x1 = Math.max(0, Math.min(mouse.x, width))
                            y1 = Math.max(0, Math.min(mouse.y, height))
                            x2 = x1; y2 = y1
                            selecting = true
                            hasSelection = false
                        }

                        onPositionChanged: mouse => {
                            win.cursorX = mouse.x
                            win.cursorY = mouse.y
                            if (!selecting || ScreenRecordService.captureMode === "color") return
                            x2 = Math.max(0, Math.min(mouse.x, width))
                            y2 = Math.max(0, Math.min(mouse.y, height))
                            xp = Math.min(x1, x2) / width
                            yp = Math.min(y1, y2) / height
                            wp = Math.abs(x2 - x1) / width
                            hp = Math.abs(y2 - y1) / height
                        }

                        onReleased: mouse => {
                            if (!selecting || ScreenRecordService.captureMode === "color") return
                            x2 = Math.max(0, Math.min(mouse.x, width))
                            y2 = Math.max(0, Math.min(mouse.y, height))
                            selecting = false
                            hasSelection = Math.abs(x2 - x1) > 8 && Math.abs(y2 - y1) > 8

                            if (hasSelection) {
                                xp = Math.min(x1, x2) / width
                                yp = Math.min(y1, y2) / height
                                wp = Math.abs(x2 - x1) / width
                                hp = Math.abs(y2 - y1) / height
                                syncRect()

                                if (ScreenRecordService.pendingAction === "record") {
                                    win.triggerVideoRecord(win.selectedNormRect)
                                    return
                                }

                                if (ScreenRecordService.pendingAction !== "save") {
                                    var act = ScreenRecordService.pendingAction
                                    ScreenRecordService.pendingAction = "save"
                                    win.triggerRegion(win.selectedNormRect, "_region", act)
                                }
                            } else if (ScreenRecordService.pendingAction === "record" && ScreenRecordService.selecting) {
                                ScreenRecordService.pendingAction = "save"
                                win.close()
                            }
                        }
                    }

                    // ─── العدسة المكبرة الدقيقة ───
                    Rectangle {
                        id: loupe
                        visible: (ScreenRecordService.showMagnifier || ScreenRecordService.captureMode === "color")
                                 && win.ready
                                 && (ScreenRecordService.captureMode === "region" || ScreenRecordService.captureMode === "color")
                                 && (!selection.hasSelection || selection.selecting)
                        x: (win.cursorX + 145 < parent.width) ? (win.cursorX + 24) : (win.cursorX - 134)
                        y: (win.cursorY + 145 < parent.height) ? (win.cursorY + 24) : (win.cursorY - 134)
                        width: 116; height: 116; radius: 58
                        color: Theme.m3_surfaceContainerHighest
                        border.color: ScreenRecordService.captureMode === "color" ? Theme.m3_tertiary : win.accentColor
                        border.width: 2.5
                        clip: true; z: 90

                        Item {
                            anchors.fill: parent; clip: true
                            Image {
                                source: frozen.source
                                width: container.width * 6
                                height: container.height * 6
                                x: -win.cursorX * 6 + loupe.width / 2
                                y: -win.cursorY * 6 + loupe.height / 2
                                smooth: false
                            }
                            Rectangle { anchors.centerIn: parent; width: parent.width; height: 1; color: Qt.alpha(win.accentColor, 0.5) }
                            Rectangle { anchors.centerIn: parent; width: 1; height: parent.height; color: Qt.alpha(win.accentColor, 0.5) }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 8; height: 8
                                color: "transparent"
                                border.color: "#FFFFFF"
                                border.width: 1.5
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 84; height: 18; radius: 9
                            color: Qt.alpha(Theme.m3_surfaceContainer, 0.92)
                            Text {
                                anchors.centerIn: parent
                                text: ScreenRecordService.captureMode === "color"
                                      ? "انقر لنسخ اللون"
                                      : (Math.round(win.cursorX) + ", " + Math.round(win.cursorY))
                                font.pixelSize: 9; font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }
                        }
                    }

                    // ═══════════════════════════════════════════════════════
                    //      وضع النوافذ الذكي (مع دعم التقاط الصور وتسجيل الفيديو)
                    // ═══════════════════════════════════════════════════════
                    Item {
                        anchors.fill: parent
                        visible: ScreenRecordService.captureMode === "window" && win.ready

                        Rectangle { anchors.fill: parent; color: "#60000000" }

                        Repeater {
                            model: {
                                if (ScreenRecordService.captureMode !== "window" || !win.ready) return []
                                var currentWs = Hyprland.focusedMonitor?.activeWorkspace?.name
                                var arr = []
                                var all = Hyprland.toplevels.values
                                for (var i = 0; i < all.length; i++) {
                                    var t = all[i]
                                    if (t && t.workspace && t.workspace.name === currentWs && t.lastIpcObject && t.lastIpcObject.mapped) {
                                        arr.push(t)
                                    }
                                }
                                return arr
                            }

                            delegate: Item {
                                id: winDelegate
                                required property var modelData
                                property var w: modelData?.lastIpcObject
                                visible: !!(w?.at && w?.size)

                                property real monitorX: Hyprland.focusedMonitor?.x || 0
                                property real monitorY: Hyprland.focusedMonitor?.y || 0

                                property real localX: w ? (w.at[0] - monitorX) : 0
                                property real localY: w ? (w.at[1] - monitorY) : 0

                                x: visible ? localX : 0
                                y: visible ? localY : 0
                                width: visible ? w.size[0] : 0
                                height: visible ? w.size[1] : 0
                                z: w?.floating ? 100 : 0

                                readonly property bool isHovered: windowHover.containsMouse || winSnapBtn.containsMouse || winRecBtn.containsMouse || winEditBtn.containsMouse

                                function getNormRect() {
                                    var px = Math.max(0, localX / container.width)
                                    var py = Math.max(0, localY / container.height)
                                    var pw = Math.min(1 - px, w.size[0] / container.width)
                                    var ph = Math.min(1 - py, w.size[1] / container.height)
                                    return Qt.rect(px, py, pw, ph)
                                }

                                Rectangle {
                                    anchors.fill: parent; color: "transparent"
                                    border.color: win.accentColor
                                    border.width: winDelegate.isHovered ? 3 : 1; radius: 12
                                    Behavior on border.width { NumberAnimation { duration: 150 } }
                                }

                                Rectangle {
                                    anchors.fill: parent; color: win.accentColor
                                    opacity: winDelegate.isHovered ? 0.22 : 0.04; radius: 12
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                }

                                // منطقة النقر السريع على النافذة
                                MouseArea {
                                    id: windowHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    onClicked: mouse => {
                                        if (ScreenRecordService.processing) return
                                        var rect = winDelegate.getNormRect()

                                        if (mouse.button === Qt.MiddleButton) {
                                            // نقرة زر الماوس الأوسط: تسجيل فيديو للنافذة مباشرة
                                            win.triggerVideoRecord(rect)
                                        } else if (mouse.button === Qt.RightButton) {
                                            // نقرة يمين: فتح في المحرر
                                            win.triggerRegion(rect, "_window", "edit")
                                        } else {
                                            // نقرة يسار: تنفيذ الوضع الحالي (صورة أو تسجيل فيديو)
                                            if (win.isVideoMode) win.triggerVideoRecord(rect)
                                            else win.triggerRegion(rect, "_window", "save")
                                        }
                                    }
                                }

                                // ─── كبسولة معلومات النافذة وأزرار الإجراءات السريعة (صورة / فيديو / تعديل) ───
                                Rectangle {
                                    visible: winDelegate.isHovered
                                    anchors.centerIn: parent
                                    width: winCardCol.implicitWidth + 28
                                    height: winCardCol.implicitHeight + 20
                                    radius: 20
                                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.96)
                                    border.color: win.accentColor; border.width: 1.5
                                    z: 10

                                    layer.enabled: true
                                    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.6; shadowVerticalOffset: 3; shadowColor: "#50000000" }

                                    ColumnLayout {
                                        id: winCardCol
                                        anchors.centerIn: parent
                                        spacing: 8

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: (winDelegate.w?.class || "Window") + "  ·  " + (winDelegate.w ? winDelegate.w.size[0] + "×" + winDelegate.w.size[1] : "")
                                            font.pixelSize: 12; font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                        }

                                        RowLayout {
                                            Layout.alignment: Qt.AlignHCenter
                                            spacing: 6

                                            // زر التقاط صورة للنافذة
                                            Rectangle {
                                                Layout.preferredWidth: 74; Layout.preferredHeight: 30; radius: 15
                                                color: winSnapBtn.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                                Row {
                                                    anchors.centerIn: parent; spacing: 4
                                                    Text { text: "󰹑"; font.pixelSize: 13; color: winSnapBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                                    Text { text: "لقطة"; font.pixelSize: 11; font.weight: Font.Bold; color: winSnapBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                                }
                                                MouseArea {
                                                    id: winSnapBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.triggerRegion(winDelegate.getNormRect(), "_window", "save")
                                                }
                                            }

                                            // ✅ زر تسجيل فيديو للنافذة مباشرة
                                            Rectangle {
                                                Layout.preferredWidth: 78; Layout.preferredHeight: 30; radius: 15
                                                color: winRecBtn.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                                                Row {
                                                    anchors.centerIn: parent; spacing: 4
                                                    Text { text: "󰕧"; font.pixelSize: 13; color: winRecBtn.containsMouse ? Theme.m3_onError : Theme.m3_error }
                                                    Text { text: "تسجيل"; font.pixelSize: 11; font.weight: Font.Bold; color: winRecBtn.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                                                }
                                                MouseArea {
                                                    id: winRecBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.triggerVideoRecord(winDelegate.getNormRect())
                                                }
                                            }

                                            // زر تعديل لقطة النافذة
                                            Rectangle {
                                                Layout.preferredWidth: 68; Layout.preferredHeight: 30; radius: 15
                                                color: winEditBtn.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                                                Row {
                                                    anchors.centerIn: parent; spacing: 4
                                                    Text { text: "󰏫"; font.pixelSize: 13; color: Theme.m3_onSurface }
                                                    Text { text: "تعديل"; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurface }
                                                }
                                                MouseArea {
                                                    id: winEditBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.triggerRegion(winDelegate.getNormRect(), "_window", "edit")
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════════════
                //        شريط التحكم الرئيسي السفلي (M3 Expressive Dock)
                // ═══════════════════════════════════════════════════════
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 28
                    width: mainDockRow.implicitWidth + 28; height: 54; radius: 27
                    color: Qt.alpha(Theme.m3_surfaceContainer, 0.96)
                    border.color: win.isVideoMode ? Qt.alpha(Theme.m3_error, 0.5) : Qt.alpha(Theme.m3_outlineVariant, 0.45)
                    border.width: 1.5
                    z: 100

                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.7; shadowVerticalOffset: 5; shadowColor: "#55000000" }

                    RowLayout {
                        id: mainDockRow
                        anchors.centerIn: parent
                        spacing: 6

                        // ─── 1. مفتاح التبديل بين وضع الصور (📸) ووضع تسجيل الفيديو (🎬) ───
                        Rectangle {
                            Layout.preferredWidth: 112; Layout.preferredHeight: 40; radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 2

                                // وضع الصورة
                                Rectangle {
                                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 17
                                    color: !win.isVideoMode ? Theme.m3_primary : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Row {
                                        anchors.centerIn: parent; spacing: 4
                                        Text { text: "󰄀"; font.pixelSize: 13; color: !win.isVideoMode ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant }
                                        Text { text: "صورة"; font.pixelSize: 11; font.weight: Font.Bold; color: !win.isVideoMode ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: ScreenRecordService.pendingAction = "save"
                                    }
                                }

                                // وضع الفيديو
                                Rectangle {
                                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 17
                                    color: win.isVideoMode ? Theme.m3_error : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Row {
                                        anchors.centerIn: parent; spacing: 4
                                        Text { text: "󰕧"; font.pixelSize: 13; color: win.isVideoMode ? Theme.m3_onError : Theme.m3_onSurfaceVariant }
                                        Text { text: "فيديو"; font.pixelSize: 11; font.weight: Font.Bold; color: win.isVideoMode ? Theme.m3_onError : Theme.m3_onSurfaceVariant }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (ScreenRecordService.captureMode === "color") {
                                                ScreenRecordService.captureMode = "region"
                                            }
                                            ScreenRecordService.pendingAction = "record"
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 24; color: Qt.alpha(Theme.m3_outline, 0.3) }

                        // ─── 2. وضع المنطقة (Region) ───
                        Rectangle {
                            Layout.preferredWidth: 92; Layout.preferredHeight: 40; radius: 20
                            color: ScreenRecordService.captureMode === "region"
                                   ? (win.isVideoMode ? Theme.m3_errorContainer : Theme.m3_primaryContainer)
                                   : (regModeBtn.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8) : "transparent")
                            Row {
                                anchors.centerIn: parent; spacing: 6
                                Text {
                                    text: "󰩭"; font.pixelSize: 15
                                    color: ScreenRecordService.captureMode === "region"
                                           ? (win.isVideoMode ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer)
                                           : Theme.m3_onSurface
                                }
                                Text {
                                    text: "منطقة"; font.pixelSize: 12; font.weight: Font.Bold
                                    color: ScreenRecordService.captureMode === "region"
                                           ? (win.isVideoMode ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer)
                                           : Theme.m3_onSurface
                                }
                            }
                            MouseArea {
                                id: regModeBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: ScreenRecordService.captureMode = "region"
                            }
                        }

                        // ─── 3. وضع النافذة (Window - يدعم لقطة أو تسجيل فيديو للنافذة) ───
                        Rectangle {
                            Layout.preferredWidth: 92; Layout.preferredHeight: 40; radius: 20
                            color: ScreenRecordService.captureMode === "window"
                                   ? (win.isVideoMode ? Theme.m3_errorContainer : Theme.m3_primaryContainer)
                                   : (winModeBtn.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8) : "transparent")
                            Row {
                                anchors.centerIn: parent; spacing: 6
                                Text {
                                    text: "󱂬"; font.pixelSize: 15
                                    color: ScreenRecordService.captureMode === "window"
                                           ? (win.isVideoMode ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer)
                                           : Theme.m3_onSurface
                                }
                                Text {
                                    text: "نافذة"; font.pixelSize: 12; font.weight: Font.Bold
                                    color: ScreenRecordService.captureMode === "window"
                                           ? (win.isVideoMode ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer)
                                           : Theme.m3_onSurface
                                }
                            }
                            MouseArea {
                                id: winModeBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ScreenRecordService.captureMode = (ScreenRecordService.captureMode === "window") ? "region" : "window"
                                    selection.resetSelection()
                                }
                            }
                        }

                        // ─── 4. كامل الشاشة (Full Screen - نقرة يسار: حسب الوضع | نقرة يمين: تسجيل فيديو فوري) ───
                        Rectangle {
                            Layout.preferredWidth: 120; Layout.preferredHeight: 40; radius: 20
                            color: fullBtn.containsMouse
                                   ? (win.isVideoMode ? Qt.alpha(Theme.m3_errorContainer, 0.95) : Qt.alpha(Theme.m3_primaryContainer, 0.9))
                                   : (win.isVideoMode ? Qt.alpha(Theme.m3_errorContainer, 0.45) : "transparent")
                            Row {
                                anchors.centerIn: parent; spacing: 6
                                Text {
                                    text: win.isVideoMode ? "󰕧" : "󰹑"
                                    font.pixelSize: 15
                                    color: win.isVideoMode ? Theme.m3_error : Theme.m3_onSurface
                                }
                                Text {
                                    text: win.isVideoMode ? "تسجيل الشاشة" : "كامل الشاشة"
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: win.isVideoMode ? Theme.m3_onErrorContainer : Theme.m3_onSurface
                                }
                            }
                            MouseArea {
                                id: fullBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: mouse => {
                                    // نقرة يمين أو وضع الفيديو: يسجل الشاشة الكاملة فيديو مباشرة!
                                    if (mouse.button === Qt.RightButton || win.isVideoMode) {
                                        win.triggerFullscreenVideo()
                                    } else {
                                        win.triggerFullscreen("save")
                                    }
                                }
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 24; color: Qt.alpha(Theme.m3_outline, 0.3) }

                        // ─── 5. زر المؤقت (0s / 3s / 5s) ───
                        Rectangle {
                            Layout.preferredWidth: 64; Layout.preferredHeight: 40; radius: 20
                            color: ScreenRecordService.delaySeconds > 0 ? Theme.m3_secondaryContainer : (timerBtn.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8) : "transparent")
                            Row {
                                anchors.centerIn: parent; spacing: 4
                                Text { text: "󰔛"; font.pixelSize: 14; color: ScreenRecordService.delaySeconds > 0 ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface }
                                Text { text: ScreenRecordService.delaySeconds + "s"; font.pixelSize: 12; font.weight: Font.Bold; color: ScreenRecordService.delaySeconds > 0 ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface }
                            }
                            MouseArea {
                                id: timerBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: ScreenRecordService.cycleDelay()
                            }
                        }

                        // ─── 6. زر العدسة المكبرة ───
                        Rectangle {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
                            color: ScreenRecordService.showMagnifier ? Qt.alpha(Theme.m3_secondaryContainer, 0.85) : "transparent"
                            Text { anchors.centerIn: parent; text: "󰍉"; font.pixelSize: 15; color: ScreenRecordService.showMagnifier ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: ScreenRecordService.showMagnifier = !ScreenRecordService.showMagnifier
                            }
                        }

                        // ─── 7. زر انتقاء اللون ───
                        Rectangle {
                            Layout.preferredWidth: 78; Layout.preferredHeight: 40; radius: 20
                            color: ScreenRecordService.captureMode === "color"
                                   ? Theme.m3_tertiaryContainer
                                   : (pickerBtn.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8) : "transparent")
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                anchors.centerIn: parent; spacing: 5
                                Text {
                                    text: "󰈊"
                                    font.pixelSize: 15
                                    color: ScreenRecordService.captureMode === "color" ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                                }
                                Text {
                                    text: "اللون"
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: ScreenRecordService.captureMode === "color" ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                                }
                            }

                            MouseArea {
                                id: pickerBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    selection.resetSelection()
                                    ScreenRecordService.pendingAction = "save"
                                    ScreenRecordService.captureMode = (ScreenRecordService.captureMode === "color") ? "region" : "color"
                                }
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 24; color: Qt.alpha(Theme.m3_outline, 0.3) }

                        // ─── 8. زر الإغلاق ───
                        Rectangle {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
                            color: closeBtn.containsMouse ? Qt.alpha(Theme.m3_errorContainer, 0.9) : "transparent"
                            Text { anchors.centerIn: parent; text: "󰅖"; font.pixelSize: 15; color: closeBtn.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurface }
                            MouseArea {
                                id: closeBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.close()
                            }
                        }
                    }
                }

                // ─── أنيميشن الدخول والخروج ───
                ParallelAnimation {
                    running: win.visible && !win.closing && frozen.status === Image.Ready
                    NumberAnimation { target: container; property: "scale"; from: 0.94; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
                    NumberAnimation { target: container; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
                }

                ParallelAnimation {
                    id: closeAnim
                    NumberAnimation { target: container; property: "scale"; to: 0.95; duration: 180; easing.type: Easing.InCubic }
                    NumberAnimation { target: container; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InCubic }
                    NumberAnimation { target: darkOverlay; property: "opacity"; to: 0; duration: 160 }

                    onFinished: {
                        ScreenRecordService.close()
                    }
                }
            }

            HyprlandFocusGrab { id: grab; windows: [win] }
            onVisibleChanged: if (visible) grab.active = true

            Connections {
                target: grab
                function onActiveChanged() { if (!grab.active && !win.closing) win.close() }
            }
        }
    }
}