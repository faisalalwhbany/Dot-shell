// DownloadActivitySource.qml
// ── مربوط بـ UpdatesService الحقيقي (فحص/تحديث pacman + AUR).
//    persistent: true أثناء التحديث الفعلي فقط — يجعله مرشّحاً للكبسولة
//    الأساسية (Primary) بنفس منطق MediaActivitySource (priority: 100)،
//    لكن بأولوية أقل (90) بحيث تفوز الوسائط دائماً عند التشغيل المتزامن ──

import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "download.packages"

    // ── إحصاء الحزم من pkgOps الحقيقية التي يحدّثها UpdatesService أثناء التحديث ──
    readonly property var opsList: Object.values(UpdatesService.pkgOps ?? ({}))
    readonly property int totalPkgs: source.opsList.length
    readonly property int donePkgs: source.opsList.filter(o => o.status === "done" || o.status === "error").length
    readonly property real overallProgress: UpdatesService.progress >= 0 ? UpdatesService.progress : 0

    // ── نُبقي النشاط ظاهراً لحظات إضافية بعد الانتهاء لعرض نتيجة العملية ──
    property bool showingResult: false
    property string resultText: ""

    readonly property bool activeNow: UpdatesService.updating || source.showingResult

    readonly property var snapshot: source.activeNow ? {
        id: activityId,
        kind: "download",
        // ── persistent فقط أثناء العملية الفعلية، لا دائماً كالوسائط ──
        persistent: true,
        priority: 90,
        dismissible: false,
        title: "تحديث الحزم",
        subtitle: source.showingResult
            ? source.resultText
            : (source.donePkgs + " / " + source.totalPkgs + (UpdatesService.currentPkg ? " — " + UpdatesService.currentPkg : "")),
        progress: source.showingResult ? 1.0 : source.overallProgress,
        meta: {
            done: source.donePkgs,
            total: source.totalPkgs,
            currentPkg: UpdatesService.currentPkg
        }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    // ── يظهر عند نهاية عملية تحديث فعلية (updateSelected أو updateAll) ──
    property Connections _updateFinishedConn: Connections {
        target: UpdatesService
        function onUpdateFinished(success) {
            source.resultText = success ? "اكتمل التحديث بنجاح" : "فشل التحديث"
            source.showingResult = true
            finishTimer.restart()
        }
    }

    // ملاحظة: QtObject لا يملك "default property" لاستقبال عناصر ابنة
    // ضمنياً كما تفعل Item — لذا يجب إسناد أي Timer/Connections/عنصر فرعي
    // صراحةً عبر خاصية مسمّاة (property ...: Type {...}).
    property Timer finishTimer: Timer {
        interval: 1500
        onTriggered: source.showingResult = false
    }
}