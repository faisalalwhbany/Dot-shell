// FaceSettingsCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

ContentCard {
    id: card

    readonly property bool ar: Qt.locale().name.indexOf("ar") === 0
    function tx(a, e) { return ar ? a : e }

    cardTitle: tx("فتح القفل بالوجه", "Face Unlock")
    cardSubtitle: card.device !== ""
                  ? (card.device.split("/").pop() + " • " + (card.enrolled > 0 ? (card.enrolled + " " + tx("عينة محفوظة", "samples saved")) : tx("جاهز للتسجيل", "Ready to enroll")))
                  : tx("كاميرا الأشعة تحت الحمراء (IR)", "Infrared Biometric Camera")
    cardIcon: "face"
    cardBadge: card.enrolling
               ? (Math.round((card.enrollDone / Math.max(1, card.enrollTotal)) * 100) + "%")
               : (card.enrolled > 0 ? (card.enrolled + "×") : "")
    accentColor: card.enrolled > 0 || card.enrolling ? Theme.m3_tertiary : Theme.m3_primary
    contentSpacing: 10
    collapsible: true
    collapsed: true

    property string faceDir: Quickshell.shellPath("components/lockscreen/face")

    property bool faceOn: true
    property bool livenessOn: true
    property bool batterySaveOn: true
    property int autoPauseBattery: 15
    property real threshold: 0.45
    property int frames: 3
    property int timeoutSec: 5
    property int retries: 3
    property int enrolled: 0
    property string device: ""
    property bool modelsOk: false

    // حالات التسجيل والمعاينة الحية
    property bool enrolling: false
    property int enrollDone: 0
    property int enrollTotal: 20
    property string enrollStatus: "SEARCHING"
    property string enrollError: ""
    property url previewSource: ""
    property int previewTick: 0

    property string testState: "" // "" | running | ok | fail
    property bool armDelete: false

    readonly property bool busy: enrolling || testState === "running"

    readonly property string enrollHintText: {
        switch (enrollStatus) {
            case "NO_FACE":    return tx("ضع وجهك داخل الإطار", "Position your face inside the frame")
            case "MULTI_FACE": return tx("يُرجى وجود شخص واحد فقط أمام الكاميرا", "Ensure only one face is visible")
            case "TOO_FAR":    return tx("اقترب قليلًا من الكاميرا (30-60 سم)", "Move slightly closer to the camera")
            case "BAD_ANGLE":
            case "TURN_FRONT": return tx("انظر نحو الكاميرا مع تحريك رأسك ببطء", "Look toward camera and tilt head gently")
            case "CAPTURING":  return tx("ممتاز! واصل تحريك رأسك ببطء لإكمال الزوايا…", "Great! Keep moving your head slowly…")
            default:           return tx("جارٍ البحث عن الوجه بالأشعة تحت الحمراء…", "Scanning for face via IR sensor…")
        }
    }

    readonly property string enrollHintIcon: {
        switch (enrollStatus) {
            case "NO_FACE":    return "face_retouching_off"
            case "MULTI_FACE": return "group"
            case "TOO_FAR":    return "zoom_in"
            case "BAD_ANGLE":
            case "TURN_FRONT": return "360"
            case "CAPTURING":  return "check_circle"
            default:           return "radar"
        }
    }

    function refresh() {
        getProc.running = false
        getProc.running = true
    }

    function setKey(k, v) {
        setProc.command = [faceDir + "/qs-face-ctl", "set", k, String(v)]
        setProc.running = false
        setProc.running = true
    }

    function startEnroll(reset) {
        enrollError = ""
        enrollDone = 0
        enrollStatus = "SEARCHING"
        previewTick = 0
        previewSource = ""
        enrolling = true
        enrollProc.command = [faceDir + "/qs-face-enroll"].concat(reset ? ["--reset"] : [])
        enrollProc.running = true
    }

    function startTest() {
        testState = "running"
        testProc.running = false
        testProc.running = true
    }

    Component.onCompleted: refresh()

    // مؤقت تحديث إطار المعاينة الحية أثناء التسجيل (~22 إطار/ثانية)
    Timer {
        id: previewPoller
        interval: 45
        repeat: true
        running: card.enrolling
        onTriggered: {
            card.previewTick += 1
            card.previewSource = "file:///tmp/qsface-preview.jpg?t=" + card.previewTick
        }
    }

    Process {
        id: getProc
        command: [card.faceDir + "/qs-face-ctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(this.text)
                    card.faceOn = j.enabled !== undefined ? j.enabled : true
                    card.livenessOn = j.liveness !== undefined ? j.liveness : true
                    card.batterySaveOn = j.battery_save !== undefined ? j.battery_save : true
                    card.autoPauseBattery = j.auto_pause_battery !== undefined ? j.auto_pause_battery : 15
                    card.threshold = j.threshold !== undefined ? j.threshold : 0.45
                    card.frames = j.frames !== undefined ? j.frames : 3
                    card.timeoutSec = j.timeout !== undefined ? j.timeout : 5
                    card.retries = j.retries !== undefined ? j.retries : 3
                    card.enrolled = j.enrolled !== undefined ? j.enrolled : 0
                    card.device = j.device || ""
                    card.modelsOk = j.models_ok === true
                    thrSlider.value = (card.threshold - 0.35) / 0.30 * 100
                } catch (e) {}
            }
        }
    }

    Process { id: setProc; onExited: card.refresh() }
    Process { id: delProc; command: [card.faceDir + "/qs-face-ctl", "delete"]; onExited: card.refresh() }

    Process {
        id: enrollProc
        stdout: SplitParser {
            onRead: line => {
                const s = line.match(/^STATUS:([A-Z_]+)/)
                if (s) {
                    card.enrollStatus = s[1]
                    return
                }
                const m = line.match(/^(\d+)\/(\d+)/)
                if (m) {
                    card.enrollDone = parseInt(m[1])
                    card.enrollTotal = parseInt(m[2])
                }
            }
        }
        stderr: SplitParser {
            onRead: line => {
                if (line.trim() !== "") card.enrollError = line.trim()
            }
        }
        onExited: (code, status) => {
            card.enrolling = false
            card.previewSource = ""
            if (code === 0) card.enrollError = ""
            else if (card.enrollError === "") card.enrollError = card.tx("فشل التسجيل", "Enrollment failed")
            card.refresh()
        }
    }

    Process {
        id: testProc
        command: [card.faceDir + "/qs-face-auth"]
        onExited: (code, status) => {
            card.testState = code === 0 ? "ok" : "fail"
            testReset.restart()
        }
    }

    Timer { id: testReset; interval: 4000; onTriggered: card.testState = "" }
    Timer { id: armTimer; interval: 3000; onTriggered: card.armDelete = false }

    component ActionBtn: Rectangle {
        id: ab
        property string icon: ""
        property string label: ""
        property color tone: Theme.m3_primary
        property bool filledTone: false
        signal clicked()

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        height: 46
        radius: abMouse.containsPress ? 12 : 23
        opacity: enabled ? 1.0 : 0.4
        color: ab.filledTone
               ? (abMouse.containsMouse ? Qt.darker(tone, 1.1) : tone)
               : (abMouse.containsMouse ? Qt.alpha(tone, 0.22) : Qt.alpha(tone, 0.12))
        border.color: Qt.alpha(tone, abMouse.containsMouse ? 0.55 : 0.28)
        border.width: 1
        scale: abMouse.containsPress ? 0.95 : 1.0

        Behavior on color  { ColorAnimation  { duration: 150 } }
        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 7

            MaterialSymbol {
                icon: ab.icon
                size: 18
                filled: true
                color: ab.filledTone ? Theme.m3_onPrimary : ab.tone
            }

            Text {
                text: ab.label
                font.pixelSize: 12
                font.weight: Font.Black
                color: ab.filledTone ? Theme.m3_onPrimary : Theme.m3_onSurface
            }
        }

        MouseArea {
            id: abMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ab.clicked()
        }
    }

    component ChipRow: RowLayout {
        id: chips
        property var values: []
        property var labels: []
        property var current
        signal picked(var v)

        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: chips.values.length
            delegate: Rectangle {
                required property int index
                readonly property bool sel: chips.values[index] === chips.current

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                height: 36
                radius: chipMouse.containsPress ? 10 : (sel ? 14 : 18)
                scale: chipMouse.containsPress ? 0.94 : 1.0
                color: sel
                       ? Theme.m3_tertiaryContainer
                       : (chipMouse.containsMouse
                          ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                          : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6))
                border.color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: sel ? 1.5 : 1

                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation  { duration: 150 } }

                Text {
                    id: chipTxt
                    anchors.centerIn: parent
                    text: chips.labels[index]
                    font.pixelSize: 12
                    font.weight: sel ? Font.Black : Font.DemiBold
                    color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: chips.picked(chips.values[index])
                }
            }
        }
    }

    // =========================================================================
    // 1. بطاقة حالة التسجيل والمعاينة البيومترية الحية (Hero Biometric Card)
    // =========================================================================
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        height: statusCol.implicitHeight + 32
        radius: 22
        color: card.enrolling
               ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
               : Qt.alpha(card.enrolled > 0 ? Theme.m3_tertiaryContainer : Theme.m3_errorContainer, 0.35)
        border.color: card.enrolling
                      ? Theme.m3_tertiary
                      : Qt.alpha(card.enrolled > 0 ? Theme.m3_tertiary : Theme.m3_error, 0.3)
        border.width: card.enrolling ? 1.5 : 1

        Behavior on height       { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.06 } }
        Behavior on color        { ColorAnimation  { duration: 240 } }
        Behavior on border.color { ColorAnimation  { duration: 240 } }

        ColumnLayout {
            id: statusCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 12

            // --- أ) وضع الاستعداد (عند عدم وجود تسجيل نشط) ---
            RowLayout {
                visible: !card.enrolling
                Layout.fillWidth: true
                spacing: 14

                Rectangle {
                    width: 52
                    height: 52
                    radius: 18
                    color: card.enrolled > 0 ? Theme.m3_tertiary : Qt.alpha(Theme.m3_error, 0.18)

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: card.enrolled > 0 ? "verified_user" : "face_retouching_off"
                        size: 26
                        filled: true
                        color: card.enrolled > 0 ? Theme.m3_onTertiary : Theme.m3_error
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        spacing: 8
                        Text {
                            text: card.enrolled > 0
                                  ? card.tx("الوجه مسجّل ومفعّل", "Face enrolled & ready")
                                  : card.tx("لا يوجد وجه مسجّل", "No face enrolled")
                            font.pixelSize: 15
                            font.weight: Font.Black
                            color: Theme.m3_onSurface
                        }

                        Rectangle {
                            visible: card.enrolled > 0
                            height: 20
                            implicitWidth: sampleBadgeTxt.implicitWidth + 12
                            radius: 10
                            color: Qt.alpha(Theme.m3_tertiary, 0.18)
                            Text {
                                id: sampleBadgeTxt
                                anchors.centerIn: parent
                                text: card.enrolled + " " + card.tx("عينة", "samples")
                                font.pixelSize: 10
                                font.weight: Font.Black
                                color: Theme.m3_tertiary
                            }
                        }
                    }

                    Text {
                        text: card.enrolled > 0
                              ? card.tx("يمكنك إضافة زوايا إضافية لتحسين الدقة في الإضاءة المختلفة", "Add extra angles to improve recognition across lighting")
                              : card.tx("سجّل وجهك الآن لتفعيل الفتح السريع بكاميرا الأشعة تحت الحمراء", "Enroll your face to unlock quickly via IR camera")
                        font.pixelSize: 11
                        color: Theme.m3_onSurfaceVariant
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        spacing: 6
                        MaterialSymbol {
                            icon: card.device !== "" ? "videocam" : "videocam_off"
                            size: 13
                            color: card.device !== "" ? Theme.m3_tertiary : Theme.m3_error
                        }
                        Text {
                            text: card.device !== ""
                                  ? card.device
                                  : card.tx("لم يُعثر على كاميرا IR — شغّل install.sh", "No IR camera found — run install.sh")
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            // --- ب) وضع المعاينة الحية وتأثير التسجيل البيومتري ---
            ColumnLayout {
                visible: card.enrolling
                Layout.fillWidth: true
                spacing: 12

                // عدسة المعاينة الدائرية مع حلقة التقدم المقسمة
                Item {
                    id: viewfinderStage
                    Layout.alignment: Qt.AlignHCenter
                    width: 214
                    height: 214

                    // 1. حلقة التقدم المقسمة إلى 20 قطاعاً
                    Repeater {
                        model: card.enrollTotal
                        delegate: Item {
                            required property int index
                            readonly property bool captured: index < card.enrollDone
                            readonly property bool isCurrent: index === card.enrollDone
                            anchors.centerIn: parent
                            width: viewfinderStage.width
                            height: viewfinderStage.height
                            rotation: (360 / card.enrollTotal) * index

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 2
                                width: captured ? 5 : 4
                                height: captured ? 14 : (isCurrent ? 12 : 9)
                                radius: 2.5
                                color: captured
                                       ? Theme.m3_primary
                                       : (isCurrent ? Theme.m3_tertiary : Qt.alpha(Theme.m3_onSurface, 0.18))
                                scale: captured ? 1.0 : 0.88

                                Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                                Behavior on scale  { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                                Behavior on color  { ColorAnimation  { duration: 180 } }
                            }
                        }
                    }

                    // 2. الإطار الدائري للمعاينة الحية
                    Rectangle {
                        id: camMask
                        anchors.centerIn: parent
                        width: 172
                        height: 172
                        radius: 86
                        color: Theme.m3_surfaceContainerLowest
                        border.width: 2.5
                        border.color: card.enrollStatus === "CAPTURING"
                                      ? Theme.m3_primary
                                      : (card.enrollStatus === "NO_FACE" || card.enrollStatus === "MULTI_FACE"
                                         ? Theme.m3_error : Theme.m3_tertiary)
                        clip: true

                        Behavior on border.color { ColorAnimation { duration: 200 } }

                        Image {
                            id: liveFeedImg
                            anchors.fill: parent
                            source: card.previewSource
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                            asynchronous: true
                            smooth: true

                            property var lastValidSource: ""
                            onStatusChanged: {
                                if (status === Image.Ready) lastValidSource = source
                            }
                        }

                        // أيقونة احتياطية قبل وصول أول إطار
                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: liveFeedImg.status !== Image.Ready && liveFeedImg.lastValidSource === ""
                            spacing: 6
                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                icon: "sensors"
                                size: 32
                                color: Theme.m3_tertiary
                                SequentialAnimation on opacity {
                                    running: parent.visible
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.35; to: 1.0; duration: 650 }
                                    NumberAnimation { from: 1.0; to: 0.35; duration: 650 }
                                }
                            }
                            Text {
                                text: card.tx("تشغيل IR…", "Starting IR…")
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.m3_onSurfaceVariant
                            }
                        }

                        // إطار توجيه بيومتري
                        Rectangle {
                            anchors.centerIn: parent
                            width: 112
                            height: 132
                            radius: 56
                            color: "transparent"
                            border.width: 1.5
                            border.color: Qt.alpha(
                                card.enrollStatus === "CAPTURING" ? Theme.m3_primary : Theme.m3_onSurface,
                                0.38
                            )
                        }

                        // شعاع المسح الضوئي المتحرك
                        Rectangle {
                            width: parent.width - 16
                            height: 2
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: card.enrolling
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 0.5; color: card.enrollStatus === "CAPTURING" ? Theme.m3_primary : Theme.m3_tertiary }
                                GradientStop { position: 1.0; color: "transparent" }
                            }

                            SequentialAnimation on y {
                                running: card.enrolling
                                loops: Animation.Infinite
                                NumberAnimation { from: 14; to: camMask.height - 16; duration: 1150; easing.type: Easing.InOutSine }
                                NumberAnimation { from: camMask.height - 16; to: 14; duration: 1150; easing.type: Easing.InOutSine }
                            }
                        }

                        // وميض التقاط خفيف عند تسجيل كل عينة
                        Rectangle {
                            id: captureFlash
                            anchors.fill: parent
                            radius: parent.radius
                            color: Theme.m3_primary
                            opacity: 0

                            Connections {
                                target: card
                                function onEnrollDoneChanged() {
                                    if (card.enrollDone > 0) flashAnim.restart()
                                }
                            }

                            SequentialAnimation {
                                id: flashAnim
                                NumberAnimation { target: captureFlash; property: "opacity"; to: 0.25; duration: 70 }
                                NumberAnimation { target: captureFlash; property: "opacity"; to: 0.0;  duration: 180 }
                            }
                        }
                    }

                    // 3. شارة النسبة المئوية والعداد أسفل العدسة
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        height: 28
                        implicitWidth: counterRow.implicitWidth + 20
                        radius: 14
                        color: Theme.m3_primaryContainer
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_primary, 0.45)

                        RowLayout {
                            id: counterRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: "face"
                                size: 14
                                filled: true
                                color: Theme.m3_onPrimaryContainer
                            }
                            Text {
                                text: Math.round((card.enrollDone / Math.max(1, card.enrollTotal)) * 100) + "%  (" + card.enrollDone + "/" + card.enrollTotal + ")"
                                font.pixelSize: 11
                                font.weight: Font.Black
                                color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }
                }

                // رسالة التوجيه التفاعلية الحية
                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    radius: 14
                    color: card.enrollStatus === "CAPTURING"
                           ? Qt.alpha(Theme.m3_primaryContainer, 0.65)
                           : (card.enrollStatus === "NO_FACE" || card.enrollStatus === "MULTI_FACE"
                              ? Qt.alpha(Theme.m3_errorContainer, 0.65)
                              : Qt.alpha(Theme.m3_tertiaryContainer, 0.65))

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        MaterialSymbol {
                            icon: card.enrollHintIcon
                            size: 16
                            filled: true
                            color: card.enrollStatus === "CAPTURING"
                                   ? Theme.m3_onPrimaryContainer
                                   : (card.enrollStatus === "NO_FACE" || card.enrollStatus === "MULTI_FACE"
                                      ? Theme.m3_onErrorContainer
                                      : Theme.m3_onTertiaryContainer)
                        }

                        Text {
                            text: card.enrollHintText
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: card.enrollStatus === "CAPTURING"
                                   ? Theme.m3_onPrimaryContainer
                                   : (card.enrollStatus === "NO_FACE" || card.enrollStatus === "MULTI_FACE"
                                      ? Theme.m3_onErrorContainer
                                      : Theme.m3_onTertiaryContainer)
                        }
                    }
                }
            }

            // رسائل الأخطاء أو النواقص
            Rectangle {
                visible: (card.enrollError !== "" && !card.enrolling) || !card.modelsOk
                Layout.fillWidth: true
                implicitHeight: errRow.implicitHeight + 14
                radius: 12
                color: Qt.alpha(Theme.m3_errorContainer, 0.5)
                border.color: Qt.alpha(Theme.m3_error, 0.35)
                border.width: 1

                RowLayout {
                    id: errRow
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    MaterialSymbol { icon: "error"; size: 16; filled: true; color: Theme.m3_error }
                    Text {
                        text: !card.modelsOk
                              ? card.tx("ملفات النماذج ناقصة — شغّل face/install.sh", "Model files missing — run face/install.sh")
                              : card.enrollError
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.m3_onErrorContainer
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }

            // --- ج) أزرار الإجراءات المدمجة داخل البطاقة ---
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ActionBtn {
                        icon: card.enrolling ? "close" : (card.enrolled > 0 ? "refresh" : "add_a_photo")
                        label: card.enrolling ? card.tx("إلغاء", "Cancel")
                               : (card.enrolled > 0 ? card.tx("إعادة التسجيل", "Re-enroll") : card.tx("تسجيل الوجه", "Enroll face"))
                        tone: card.enrolling ? Theme.m3_error : Theme.m3_primary
                        filledTone: !card.enrolling && card.enrolled === 0
                        enabled: card.modelsOk && card.device !== "" && (card.enrolling || !card.busy)
                        onClicked: {
                            if (card.enrolling) enrollProc.running = false
                            else card.startEnroll(card.enrolled > 0)
                        }
                    }

                    ActionBtn {
                        visible: card.enrolled > 0 && !card.enrolling
                        icon: "add_reaction"
                        label: card.tx("إضافة زاوية", "Add angle")
                        tone: Theme.m3_secondary
                        enabled: card.modelsOk && card.device !== "" && !card.busy
                        onClicked: card.startEnroll(false)
                    }
                }

                RowLayout {
                    visible: card.enrolled > 0 && !card.enrolling
                    Layout.fillWidth: true
                    spacing: 8

                    ActionBtn {
                        icon: card.testState === "ok" ? "check_circle" : (card.testState === "fail" ? "cancel" : "play_circle")
                        label: card.testState === "running" ? card.tx("انظر للكاميرا…", "Look at camera…")
                               : card.testState === "ok" ? card.tx("تم التعرف", "Recognized")
                               : card.testState === "fail" ? card.tx("لم يُتعرّف", "Not recognized")
                               : card.tx("اختبار التعرف", "Test match")
                        tone: card.testState === "ok" ? Theme.m3_primary
                              : (card.testState === "fail" ? Theme.m3_error : Theme.m3_tertiary)
                        enabled: !card.busy
                        onClicked: card.startTest()
                    }

                    ActionBtn {
                        icon: card.armDelete ? "warning" : "delete"
                        label: card.armDelete ? card.tx("اضغط للتأكيد", "Tap to confirm") : card.tx("حذف البيانات", "Delete data")
                        tone: Theme.m3_error
                        enabled: !card.busy
                        onClicked: {
                            if (card.armDelete) {
                                card.armDelete = false
                                armTimer.stop()
                                delProc.running = true
                            } else {
                                card.armDelete = true
                                armTimer.restart()
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2. خيارات التفعيل والحماية
    // =========================================================================
    SwitchOption {
        title: card.tx("تفعيل فتح القفل بالوجه", "Enable face unlock")
        description: card.tx("كاميرا الأشعة تحت الحمراء مع بقاء كلمة المرور متاحة دائمًا",
                            "IR camera; your password always remains available")
        icon: "󰱬"
        checked: card.faceOn
        onToggled: function(v) { card.faceOn = v; card.setKey("enabled", v) }
    }

    SwitchOption {
        title: card.tx("التحقق من الحيوية (مكافحة الانتحال)", "Liveness & anti-spoofing check")
        description: card.tx("التحقق من استقامة الوجه وتباين الإطارات لمنع الصور الثابتة",
                            "Checks face pose and frame variance to prevent static photo spoofing")
        icon: "󰒃"
        checked: card.livenessOn
        onToggled: function(v) { card.livenessOn = v; card.setKey("liveness", v) }
    }

    SwitchOption {
        title: card.tx("إيقاف المسح عند انخفاض البطارية", "Pause scan on low battery")
        description: card.tx("تعطيل المسح التلقائي عند انخفاض البطارية لتوفير الطاقة (انقر على الشارة للمسح يدويًا)",
                            "Pauses auto-scan on low battery; tap lockscreen badge to scan manually")
        icon: "󰂃"
        checked: card.batterySaveOn
        onToggled: function(v) { card.batterySaveOn = v; card.setKey("battery_save", v) }
    }

    // =========================================================================
    // 3. صرامة التعرف (Match Strictness Container)
    // =========================================================================
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        implicitHeight: strictCol.implicitHeight + 22
        radius: 20
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: card.threshold < 0.40
                      ? Qt.alpha(Theme.m3_error, 0.4)
                      : Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: 1

        ColumnLayout {
            id: strictCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    width: 30; height: 30; radius: 10
                    color: Qt.alpha(Theme.m3_tertiary, 0.15)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "tune"
                        size: 16
                        filled: true
                        color: Theme.m3_tertiary
                    }
                }

                Text {
                    text: card.tx("صرامة التعرف", "Match strictness")
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.m3_onSurface
                    Layout.fillWidth: true
                }

                Rectangle {
                    height: 22; implicitWidth: thrBadgeTxt.implicitWidth + 12; radius: 11
                    color: Theme.m3_tertiaryContainer
                    Text {
                        id: thrBadgeTxt
                        anchors.centerIn: parent
                        text: card.threshold.toFixed(2)
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: Theme.m3_onTertiaryContainer
                    }
                }
            }

            StyleSlider {
                id: thrSlider
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                size: "s"
                from: 0; to: 100; stepSize: 1
                value: (card.threshold - 0.35) / 0.30 * 100
                showToolTip: false; scrollEnabled: false
                onUserMoved: function(v) {
                    card.threshold = Number((0.35 + (v / 100) * 0.30).toFixed(2))
                }
                onUserReleased: function(v) {
                    const val = Number((0.35 + (v / 100) * 0.30).toFixed(2))
                    card.threshold = val
                    card.setKey("threshold", val.toFixed(2))
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text { text: card.tx("متساهل (0.35)", "Lenient (0.35)"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                Item { Layout.fillWidth: true }
                Text { text: card.tx("صارم (0.65)", "Strict (0.65)"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
            }

            Rectangle {
                visible: card.threshold < 0.40
                Layout.fillWidth: true
                implicitHeight: warnRow.implicitHeight + 12
                radius: 12
                color: Qt.alpha(Theme.m3_errorContainer, 0.5)
                RowLayout {
                    id: warnRow
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 6
                    MaterialSymbol { icon: "warning"; size: 15; filled: true; color: Theme.m3_error }
                    Text {
                        text: card.tx("تحذير: قيمة منخفضة تزيد احتمال قبول وجه شخص آخر.",
                                      "Warning: a low value raises the chance of accepting someone else's face.")
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.m3_onErrorContainer
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    // =========================================================================
    // 4. خيارات الأداء والبطارية (2×2 Grid of Tuning Containers)
    // =========================================================================
    GridLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        // 1. إطارات متتالية للتأكيد
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: fCol.implicitHeight + 20
            radius: 18
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            ColumnLayout {
                id: fCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "burst_mode"; size: 15; color: Theme.m3_tertiary }
                    Text {
                        text: card.tx("إطارات التأكيد", "Confirm frames")
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                    }
                }
                ChipRow {
                    values: [2, 3, 4, 5, 6]
                    labels: ["2", "3", "4", "5", "6"]
                    current: card.frames
                    onPicked: v => { card.frames = v; card.setKey("frames", v) }
                }
            }
        }

        // 2. مهلة المسح
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: tCol.implicitHeight + 20
            radius: 18
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            ColumnLayout {
                id: tCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "timer"; size: 15; color: Theme.m3_tertiary }
                    Text {
                        text: card.tx("مهلة المسح (ثوانٍ)", "Scan timeout")
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                    }
                }
                ChipRow {
                    values: [3, 5, 7, 10]
                    labels: ["3s", "5s", "7s", "10s"]
                    current: card.timeoutSec
                    onPicked: v => { card.timeoutSec = v; card.setKey("timeout", v) }
                }
            }
        }

        // 3. محاولات إعادة المسح
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: rCol.implicitHeight + 20
            radius: 18
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            ColumnLayout {
                id: rCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "refresh"; size: 15; color: Theme.m3_tertiary }
                    Text {
                        text: card.tx("محاولات إعادة المسح", "Rescan retries")
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                    }
                }
                ChipRow {
                    values: [0, 1, 3, 5]
                    labels: ["0", "1", "3", "5"]
                    current: card.retries
                    onPicked: v => { card.retries = v; card.setKey("retries", v) }
                }
            }
        }

        // 4. حد إيقاف المسح للبطارية
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: bCol.implicitHeight + 20
            radius: 18
            opacity: card.batterySaveOn ? 1.0 : 0.4
            enabled: card.batterySaveOn
            Behavior on opacity { NumberAnimation { duration: 200 } }
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            ColumnLayout {
                id: bCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "battery_alert"; size: 15; color: Theme.m3_tertiary }
                    Text {
                        text: card.tx("حد إيقاف البطارية", "Battery pause")
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                    }
                }
                ChipRow {
                    values: [10, 15, 20, 25]
                    labels: ["10%", "15%", "20%", "25%"]
                    current: card.autoPauseBattery
                    onPicked: v => { card.autoPauseBattery = v; card.setKey("auto_pause_battery", v) }
                }
            }
        }
    }
}