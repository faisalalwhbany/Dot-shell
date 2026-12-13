// ActivityRegistry.qml
// السجل المركزي لكل "الأنشطة الحيّة" في الجزيرة (start/update/end).
//
// شكل سجل النشاط الواحد (كائن JS عادي):
// {
//   id: string, kind: string, persistent: bool, priority: number,
//   dismissible: bool, title, subtitle: string, progress: number (0..1),
//   meta: var, raw: var, createdAt: number
// }
//
// الأنشطة المستمرة (persistent) الأعلى أولويةً (حتى maxPrimary) تُعرض في
// الحبّتين الأساسيتين على جانبي الجزيرة، وكل ما سواها في الطابور الثانوي بالوسط.

import QtQuick

QtObject {
    id: registry

    property var activities: []

    // عدد الأنشطة الأساسية: 0 = معطّلة، 1 = واحد، 2 = اثنان
    property int maxPrimary: 2
    readonly property int primaryLimit: Math.max(0, Math.min(2, Math.round(registry.maxPrimary)))

    function publish(activity) {
        let list = activities.slice()
        const idx = list.findIndex(a => a.id === activity.id)
        if (idx >= 0) list[idx] = Object.assign({}, list[idx], activity)
        else list.push(Object.assign({ createdAt: Date.now(), dismissible: true, meta: {} }, activity))
        activities = list
    }

    function update(id, patch) {
        let list = activities.slice()
        const idx = list.findIndex(a => a.id === id)
        if (idx < 0) return
        list[idx] = Object.assign({}, list[idx], patch)
        activities = list
    }

    function end(id) {
        activities = activities.filter(a => a.id !== id)
    }

    function get(id) {
        return activities.find(a => a.id === id) ?? null
    }

    // ── الأنشطة الأساسية: أعلى N أولويةً بين "المستمرة" ──
    readonly property var primaryActivities: {
        const persistent = activities.filter(a => a.persistent)
        persistent.sort((a, b) => b.priority - a.priority)
        return persistent.slice(0, registry.primaryLimit)
    }

    // ── توافق مع الكود القديم: أول نشاط أساسي ──
    readonly property var primaryActivity: registry.primaryActivities[0] ?? null

    // ── بقية الأنشطة (الطابور الثانوي)، مرتّبة تنازلياً حسب الأولوية ──
    readonly property var secondaryQueue: {
        const prim = registry.primaryActivities
        return activities.filter(a => prim.indexOf(a) < 0)
                         .slice()
                         .sort((a, b) => b.priority - a.priority)
    }
}