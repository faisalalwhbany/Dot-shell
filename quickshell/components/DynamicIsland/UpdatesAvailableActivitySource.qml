// UpdatesAvailableActivitySource.qml
// ── نشاط معلوماتي: يعرض عدد الحزم التي لها تحديث متاح (كل المستودعات + Flatpak).
//    مختلف عن DownloadActivitySource عمداً: هذا يظهر طوال وجود تحديثات
//    معلَّقة (حالة ساكنة)، بينما DownloadActivitySource يظهر فقط أثناء
//    التثبيت الفعلي (حالة عابرة). لهذا نُخفي هذا النشاط أثناء updating
//    لتفادي ظهور نشاطين متكررين لنفس الموضوع في آن واحد ──

import QtQuick
import qs.services
import qs.modules

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "updates.available"

    function updateNow() { UpdatesService.updateAll() }
    function refreshNow() { UpdatesService.checkUpdates() }

    // ── نُخفي هذا النشاط أثناء التثبيت الفعلي؛ DownloadActivitySource
    //    يتولى عرض تلك الحالة عندها ──
    readonly property bool activeNow: UpdatesService.hasUpdates && !UpdatesService.updating

    readonly property var _repoLabels: ({
        pacman: "Pacman", core: "Core", extra: "Extra", multilib: "Multilib",
        aur: "AUR", flatpak: "Flatpak"
    })

    readonly property var snapshot: source.activeNow ? {
        id: activityId,
        kind: "updatesAvailable",
        persistent: false,
        priority: 8,
        dismissible: true,
        title: "تحديثات متاحة",
        subtitle: UpdatesService.repoList
            .map(r => (source._repoLabels[r] ?? r) + " " + UpdatesService.repoCounts[r])
            .join(" • "),
        progress: 0,
        meta: {
            updateCount: UpdatesService.updateCount,
            aurUpdateCount: UpdatesService.aurUpdateCount,
            flatpakUpdateCount: UpdatesService.flatpakUpdateCount,
            totalCount: UpdatesService.totalCount,
            lastChecked: UpdatesService.lastChecked,
            isChecking: UpdatesService.isChecking,
            // ── قوائم الحزم الكاملة لعرضها في UpdatesPopup المدمجة ──
            updatesList: UpdatesService.updatesList,
            aurUpdatesList: UpdatesService.aurUpdatesList,
            flatpakUpdatesList: UpdatesService.flatpakUpdatesList,
            packages: UpdatesService.allUpdatesList,
            controls: ({ updateNow, refreshNow })
        }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }
}