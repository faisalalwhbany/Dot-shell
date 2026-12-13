// ScreenRecordService.qml
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: svc

    // ═══════════════════════════════════════════════════════════════
    //   1. خصائص وإشارات التسجيل (متوافقة 100% مع النظام القديم والأنشطة)
    // ═══════════════════════════════════════════════════════════════
    property bool   recording:      false
    property alias  isRecording:    svc.recording
    property bool   selecting:      false
    property string lastFile:       ""
    property alias  currentRecPath: svc.lastFile
    property int    recordSeconds:  0

    readonly property string formattedRecordTime: {
        var m = Math.floor(recordSeconds / 60)
        var s = recordSeconds % 60
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s)
    }

    readonly property string dir:            (Quickshell.env("HOME") || "") + "/Videos/Recordings"
    readonly property string screenshotsDir: (Quickshell.env("HOME") || "") + "/Pictures/Screenshots"
    property string tempScreenshot: ""

    // الإشارات الأساسية للأنشطة والقوائم
    signal regionPickStarting()
    signal started(string file)
    signal stopped(string file, bool ok)
    signal failed(string reason)
    signal captureCompleted(bool success, string filePath, string title, string message)

    // ─── حفظ الإعدادات تلقائياً عبر SettingsManager (settings.json) ───
    readonly property QtObject config: QtObject {
        property bool audio:         SettingsManager.screenRecAudio
        onAudioChanged:              SettingsManager.screenRecAudio = audio
        property string output:      SettingsManager.screenRecOutput
        onOutputChanged:             SettingsManager.screenRecOutput = output
        property bool region:        SettingsManager.screenRecRegion
        onRegionChanged:             SettingsManager.screenRecRegion = region
        property int fps:            SettingsManager.screenRecFps
        onFpsChanged:                SettingsManager.screenRecFps = fps
        property bool showGrid:      SettingsManager.screenRecShowGrid
        onShowGridChanged:           SettingsManager.screenRecShowGrid = showGrid
        property bool showMagnifier: SettingsManager.screenRecShowMagnifier
        onShowMagnifierChanged:      SettingsManager.screenRecShowMagnifier = showMagnifier
    }

    // ═══════════════════════════════════════════════════════════════
    //   2. خصائص وحالات استوديو لقطة الشاشة (ScreenCapture Overlay)
    // ═══════════════════════════════════════════════════════════════
    property bool   active:        false
    property bool   processing:    false
    property string captureMode:   "region"   // "region" | "window" | "fullscreen" | "color"
    property string pendingAction: "save"     // "save" | "copy" | "edit" | "ocr" | "qr" | "record"

    property bool   showGrid:      SettingsManager.screenRecShowGrid
    onShowGridChanged:             SettingsManager.screenRecShowGrid = showGrid
    property bool   showMagnifier: SettingsManager.screenRecShowMagnifier
    onShowMagnifierChanged:        SettingsManager.screenRecShowMagnifier = showMagnifier
    property int    delaySeconds:  0          // 0 | 3 | 5

    property bool   countingDown:  false
    property int    countdownVal:  0

    Component.onCompleted: {
        initDirsProc.running = true
    }

    Process {
        id: initDirsProc
        command: ["mkdir", "-p", svc.screenshotsDir, svc.dir]
    }

    // ─── أوامر IPC الشاملة (Hyprland Binds) ───
    IpcHandler {
        target: "screen"

        function capture() {
            if (svc.recording || svc.selecting) {
                svc.stop()
                return
            }
            svc.open("region", "save")
        }

        function window()     { svc.open("window", "save") }
        function fullscreen() { svc.open("fullscreen", "save") }
        function ocr()        { svc.open("region", "ocr") }
        function qr()         { svc.open("region", "qr") }
        function color()      { svc.open("color", "save") }
        function record()     { svc.toggle() }
    }

    // ═══════════════════════════════════════════════════════════════
    //              3. دوال التحكم بتسجيل الفيديو (wf-recorder)
    // ═══════════════════════════════════════════════════════════════

    function start() {
        console.log("ScreenRecordService: start() region=", SettingsManager.screenRecRegion,
                    "recording=", svc.recording, "selecting=", svc.selecting)
        if (svc.recording || svc.selecting) return

        // إذا لم يكن خيار المنطقة مفعلاً، يبدأ تسجيل الشاشة فوراً
        if (!SettingsManager.screenRecRegion) {
            svc.launch("")
            return
        }

        // إذا كان خيار المنطقة مفعلاً، يطوي القائمة ثم يفتح واجهة ScreenCapture الخاصة بنا بدلاً من slurp!
        svc.selecting = true
        svc.regionPickStarting()
        pickDelay.restart()
    }

    function stop() {
        if (svc.selecting) {
            pickDelay.stop()
            svc.selecting = false
            svc.close()
            return
        }
        if (svc.recording) {
            proc.signal(2) // SIGINT: ينهي ملف الفيديو بشكل سليم ونظيف
        }
    }

    function toggle() {
        (svc.recording || svc.selecting) ? svc.stop() : svc.start()
    }

    function stopRecording() {
        svc.stop()
    }

    // مهلة قصيرة (250ms) ليُطوى العنصر الموسّع/القائمة قبل تجميد الشاشة وفتح أداة التحديد
    Timer {
        id: pickDelay
        interval: 250
        onTriggered: {
            svc.captureMode   = "region"
            svc.pendingAction = "record"
            svc.launchOverlay()
        }
    }

    // تُستدعى من ScreenCapture.qml بعد تحديد المنطقة بالماوس
    function startRecording(normRect, screenW, screenH, monX = 0, monY = 0) {
        if (svc.recording) return

        var gx = Math.round(monX + normRect.x * screenW)
        var gy = Math.round(monY + normRect.y * screenH)
        var gw = Math.round(normRect.width * screenW)
        var gh = Math.round(normRect.height * screenH)

        // ضمان أبعاد زوجية لتوافق ترميز H264
        if (gw % 2 !== 0) gw--
        if (gh % 2 !== 0) gh--

        var geom = gx + "," + gy + " " + gw + "x" + gh
        svc.selecting = false
        svc.launch(geom)
    }

    // تشغيل wf-recorder الفعلي
    function launch(geometry) {
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        svc.lastFile = svc.dir + "/rec_" + stamp + ".mp4"

        let args = ["-f", svc.lastFile]
        if (SettingsManager.screenRecAudio) args.push("-a")
        if (geometry !== "") args.push("-g", geometry)
        else if (SettingsManager.screenRecOutput !== "") args.push("-o", SettingsManager.screenRecOutput)
        if (SettingsManager.screenRecFps > 0) args.push("-r", String(SettingsManager.screenRecFps))

        proc.command = ["bash", "-c",
            'mkdir -p "$1" && shift && exec wf-recorder "$@"',
            "_", svc.dir].concat(args)

        svc.recordSeconds = 0
        svc.recording = true
        recDurationTimer.start()
        proc.running = true
        svc.started(svc.lastFile)
    }

    Process {
        id: proc
        stderr: StdioCollector { id: errOut }
        onExited: (code, status) => {
            if (!svc.recording) return
            svc.recording = false
            recDurationTimer.stop()

            const ok = (code === 0 || code === 2 || code === 130 || code === 255)
            if (!ok) {
                console.warn("ScreenRecordService: wf-recorder exit", code, errOut.text)
                const reason = errOut.text.trim() || ("exit code " + code)
                svc.failed(reason)
                svc.notifyUser("dialog-error", "فشل تسجيل الشاشة", reason)
            } else if (svc.lastFile !== "") {
                Quickshell.execDetached({
                    command: [
                        "sh", "-c",
                        "printf 'file://%s\r\n' '" + svc.lastFile + "' | wl-copy --type text/uri-list && " +
                        "notify-send -a 'Screen Studio' -i video-x-generic 'تم حفظ التسجيل 🎬' '" +
                        svc.lastFile.split("/").pop() + " · نُسخ للحافظة'"
                    ]
                })
            }
            svc.stopped(svc.lastFile, ok)
        }
    }

    Timer {
        id: recDurationTimer
        interval: 1000
        repeat: true
        onTriggered: svc.recordSeconds++
    }

    // ═══════════════════════════════════════════════════════════════
    //        4. دوال فتح وإدارة استوديو الالتقاط (الصور، OCR، QR، الألوان)
    // ═══════════════════════════════════════════════════════════════

    function open(mode = "region", action = "save") {
        if (svc.active || svc.countingDown) return
        svc.captureMode   = mode
        svc.pendingAction = action
        svc.selecting     = (action === "record")

        if (svc.delaySeconds > 0) {
            svc.countdownVal = svc.delaySeconds
            svc.countingDown = true
            delayTimer.start()
        } else {
            svc.launchOverlay()
        }
    }

    function launchOverlay() {
        var ts = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        svc.tempScreenshot = "/tmp/qs_cap_" + ts + ".png"
        svc.active = true
    }

    function close() {
        svc.active = false
        svc.processing = false
        if (svc.selecting) {
            svc.selecting = false
        }
    }

    function cycleDelay() {
        if (delaySeconds === 0) delaySeconds = 3
        else if (delaySeconds === 3) delaySeconds = 5
        else delaySeconds = 0
    }

    function cancelCountdown() {
        delayTimer.stop()
        svc.countingDown = false
        svc.countdownVal = 0
        svc.selecting    = false
    }

    // ─── معالجة الشاشة الكاملة ───
    function processFullscreen(grabResult, actionType = "save") {
        svc.processing = true
        var ts = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        var isTemp = (actionType === "copy" || actionType === "ocr" || actionType === "qr")
        var outPath = isTemp
            ? ("/tmp/qs_full_" + ts + ".png")
            : (svc.screenshotsDir + "/screenshot_" + ts + "_full.png")

        if (grabResult.saveToFile(outPath)) {
            executePostAction(outPath, actionType)
        } else {
            svc.processing = false
            notifyUser("dialog-error", "فشل الالتقاط", "تعذر حفظ لقطة الشاشة الكاملة")
            svc.captureCompleted(false, "", "فشل الالتقاط", "تعذر حفظ الصورة")
        }
    }

    // ─── معالجة منطقة أو نافذة محددة عبر FFmpeg ───
    function processRegion(grabResult, normRect, suffix = "_region", actionType = "save") {
        svc.processing = true
        if (!grabResult.saveToFile(svc.tempScreenshot)) {
            svc.processing = false
            notifyUser("dialog-error", "فشل الالتقاط", "تعذر حفظ الصورة المؤقتة")
            svc.captureCompleted(false, "", "فشل الالتقاط", "تعذر حفظ الصورة المؤقتة")
            return
        }

        var ts = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        var isTemp = (actionType === "copy" || actionType === "ocr" || actionType === "qr")
        var outPath = isTemp
            ? ("/tmp/qs_act_" + ts + ".png")
            : (svc.screenshotsDir + "/screenshot_" + ts + suffix + ".png")

        cropWorkerComp.createObject(svc, {
            command: [
                "ffmpeg", "-i", svc.tempScreenshot, "-vf",
                "crop=iw*" + normRect.width.toFixed(5) + ":ih*" + normRect.height.toFixed(5) + ":iw*" + normRect.x.toFixed(5) + ":ih*" + normRect.y.toFixed(5),
                "-y", outPath
            ],
            outputPath: outPath,
            actionType: actionType,
            running: true
        })
    }

    // ─── التقاط لون البكسل عبر FFmpeg ───
    function pickColor(grabResult, normX, normY) {
        svc.processing = true
        if (!grabResult.saveToFile(svc.tempScreenshot)) {
            svc.processing = false
            svc.notifyUser("dialog-error", "فشل التقاط اللون", "تعذر حفظ الصورة المؤقتة")
            svc.captureCompleted(false, "", "", "")
            return
        }

        var px = Math.max(0, Math.min(0.9999, normX)).toFixed(5)
        var py = Math.max(0, Math.min(0.9999, normY)).toFixed(5)

        colorWorkerComp.createObject(svc, {
            px: px,
            py: py,
            imgPath: svc.tempScreenshot,
            running: true
        })
    }

    Component {
        id: colorWorkerComp
        Process {
            property string px: "0"
            property string py: "0"
            property string imgPath: ""

            command: [
                "sh", "-c",
                "HEX=$(ffmpeg -v error -i '" + imgPath + "' -vf \"crop=1:1:iw*" + px + ":ih*" + py + ",format=rgb24\" -f rawvideo - | od -An -tx1 -N3 | tr -d ' \\n' | tr 'a-f' 'A-F'); " +
                "rm -f '" + imgPath + "'; " +
                "if [ -n \"$HEX\" ] && [ ${#HEX} -eq 6 ]; then " +
                "  COLOR=\"#$HEX\"; " +
                "  printf '%s' \"$COLOR\" | wl-copy; " +
                "  SWATCH=\"/tmp/qs_swatch_$HEX.png\"; " +
                "  ffmpeg -v error -f lavfi -i \"color=c=0x$HEX:s=64x64\" -frames:v 1 -y \"$SWATCH\" 2>/dev/null; " +
                "  notify-send -a 'Screen Studio' -i \"$SWATCH\" 'تم نسخ اللون 🎨' \"$COLOR · نُسخ إلى الحافظة\"; " +
                "else " +
                "  exit 1; " +
                "fi"
            ]

            onExited: code => {
                svc.processing = false
                if (code === 0) {
                    svc.captureCompleted(true, "", "Color Picked", "")
                } else {
                    svc.notifyUser("dialog-error", "فشل التقاط اللون", "تعذر قراءة البكسل المحدد")
                    svc.captureCompleted(false, "", "", "")
                }
                destroy()
            }
        }
    }

    Component {
        id: cropWorkerComp
        Process {
            property string outputPath: ""
            property string actionType: "save"

            onExited: code => {
                Quickshell.execDetached({ command: ["rm", "-f", svc.tempScreenshot] })

                if (code !== 0) {
                    svc.processing = false
                    svc.notifyUser("dialog-error", "فشل القص", "حدث خطأ أثناء معالجة الصورة عبر FFmpeg")
                    svc.captureCompleted(false, "", "فشل القص", "")
                    destroy()
                    return
                }

                svc.executePostAction(outputPath, actionType)
                destroy()
            }
        }
    }

    function executePostAction(filePath, actionType) {
        if (actionType === "save") {
            Quickshell.execDetached({
                command: ["sh", "-c", "cat '" + filePath + "' | wl-copy --type image/png"]
            })
            var title = "تم حفظ اللقطة بنجاح 📸"
            var body  = filePath.split("/").pop() + " · نُسخت إلى الحافظة"
            notifyUser(filePath, title, body)
            svc.processing = false
            svc.captureCompleted(true, filePath, title, body)

        } else if (actionType === "copy") {
            Quickshell.execDetached({
                command: ["sh", "-c", "cat '" + filePath + "' | wl-copy --type image/png && rm -f '" + filePath + "'"]
            })
            var cTitle = "تم النسخ إلى الحافظة 📋"
            var cBody  = "الصورة جاهزة للصق مباشرة"
            notifyUser("camera-photo", cTitle, cBody)
            svc.processing = false
            svc.captureCompleted(true, "", cTitle, cBody)

        } else if (actionType === "edit") {
            Quickshell.execDetached({
                command: [
                    "sh", "-c",
                    "if command -v satty >/dev/null 2>&1; then satty -f '" + filePath + "' --output-filename '" + filePath + "'; " +
                    "elif command -v swappy >/dev/null 2>&1; then swappy -f '" + filePath + "' -o '" + filePath + "'; " +
                    "else notify-send -i dialog-warning 'المحرر غير متوفر' 'ثبّت satty أو swappy للتعديل على الصور'; fi"
                ]
            })
            svc.processing = false
            svc.captureCompleted(true, filePath, "", "")

        } else if (actionType === "ocr") {
            Quickshell.execDetached({
                command: [
                    "sh", "-c",
                    "TEXT=$(tesseract '" + filePath + "' stdout -l eng+ara 2>/dev/null || tesseract '" + filePath + "' stdout 2>/dev/null); " +
                    "rm -f '" + filePath + "'; " +
                    "if [ -n \"$(echo \"$TEXT\" | tr -d '[:space:]')\" ]; then " +
                    "  printf '%s' \"$TEXT\" | wl-copy && notify-send -a 'Screen Studio' -i edit-paste 'تم استخراج النص (OCR) 📝' \"$TEXT\"; " +
                    "else " +
                    "  notify-send -a 'Screen Studio' -i dialog-warning 'لم يتم العثور على نص' 'تأكد من وضوح النص أو تثبيت tesseract-data-ara'; " +
                    "fi"
                ]
            })
            svc.processing = false
            svc.captureCompleted(true, "", "", "")

        } else if (actionType === "qr") {
            Quickshell.execDetached({
                command: [
                    "sh", "-c",
                    "QR=$(zbarimg --quiet --raw '" + filePath + "' 2>/dev/null); " +
                    "rm -f '" + filePath + "'; " +
                    "if [ -n \"$QR\" ]; then " +
                    "  printf '%s' \"$QR\" | wl-copy && notify-send -a 'Screen Studio' -i view-barcode-qr 'تم مسح الكود (QR) 🔳' \"$QR\"; " +
                    "else " +
                    "  notify-send -a 'Screen Studio' -i dialog-warning 'لم يتم العثور على باركود' 'تأكد من تحديد رمز QR واضح وتثبيت zbar'; " +
                    "fi"
                ]
            })
            svc.processing = false
            svc.captureCompleted(true, "", "", "")
        }
    }

    function notifyUser(icon, title, body) {
        Quickshell.execDetached({
            command: ["notify-send", "-a", "Screen Studio", "-i", icon, title, body]
        })
    }

    Timer {
        id: delayTimer
        interval: 1000
        repeat: true
        onTriggered: {
            svc.countdownVal--
            if (svc.countdownVal <= 0) {
                delayTimer.stop()
                svc.countingDown = false
                svc.launchOverlay()
            }
        }
    }
}