// QuickSettingsActivitySource.qml
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

QtObject {
    id: source
    required property var registry
    property bool alwaysVisible: true
    property var recordingSource: null
    readonly property string activityId: "quicksettings.panel"
    
    property bool isOpen: false
    property int closeGraceMs: 1200
    property bool _closingGrace: false
    property Timer closeGraceTimer: Timer { interval: source.closeGraceMs; onTriggered: source._closingGrace = false }
    onIsOpenChanged: { if (source.isOpen) { closeGraceTimer.stop(); source._closingGrace = false } else { source._closingGrace = true; closeGraceTimer.restart() } }
    
    readonly property bool suppressOsd: source.isOpen || source._closingGrace

    // ── بناء اللقطة (Snapshot) المبسطة للجزيرة الديناميكية ──
    // لم نعد بحاجة لتمرير `meta` المعقد، لأن الواجهة الموسعة تقرأ من Singleton
    readonly property var snapshot: alwaysVisible ? {
        id: activityId, kind: "quicksettings", persistent: false, priority: 4, dismissible: true,
        title: "الإعدادات السريعة", subtitle: "", progress: 0,
        meta: {} 
    } : null
    
    onSnapshotChanged: { if (snapshot) registry.publish(snapshot); else registry.end(activityId) }
    onAlwaysVisibleChanged: if (!alwaysVisible) registry.end(activityId)
    
    Component.onCompleted: {
        if (snapshot) registry.publish(snapshot)
    }
}