// QueueController.qml
import QtQuick

QtObject {
    id: controller

    required property var registry // ActivityRegistry

    property string currentId: ""
    property var knownIds: []          // تراكمي — لا يُعاد ضبطه بالكامل أبداً
    property int knownIdsCap: 300      // سقف بسيط يمنع نمواً غير محدود
    property double userLockUntil: 0   // يمنع سرقة التركيز التلقائية فور نقر المستخدم

    readonly property var queue: registry.secondaryQueue
    readonly property int count: queue.length

    readonly property int currentIndex: {
        if (count === 0) return 0
        const idx = queue.findIndex(a => a.id === currentId)
        return idx >= 0 ? idx : 0
    }

    readonly property var currentItem: count > 0 ? queue[currentIndex] : null

    function lockUserSelection(ms) {
        userLockUntil = Date.now() + (ms || 1200)
    }

    onQueueChanged: {
        if (count === 0) {
            currentId = ""
            return
        }

        // إذا حُذف النشاط الحالي من الطابور، اضبط currentId على العنصر الفعلي الحالي
        const currentExists = currentId !== "" && queue.some(a => a.id === currentId)
        if (!currentExists) {
            currentId = queue[0].id
        }

        const currentPriority = currentId !== ""
            ? (queue.find(a => a.id === currentId)?.priority ?? -1)
            : -1

        let bestNew = null
        for (const item of queue) {
            if (knownIds.indexOf(item.id) === -1) {
                if (!bestNew || item.priority > bestNew.priority) bestNew = item
            }
        }

        // لا تسرق التركيز التلقائي إذا كان المستخدم قد اختار نشاطاً يدوياً للتو
        if (bestNew && bestNew.priority >= currentPriority && Date.now() > userLockUntil) {
            currentId = bestNew.id
        }

        // تراكمي دائماً: إضافة فقط، بلا أي إعادة بناء تُفقد سجلاً قديماً
        let updated = knownIds.slice()
        let changed = false
        for (const item of queue) {
            if (updated.indexOf(item.id) === -1) {
                updated.push(item.id)
                changed = true
            }
        }
        if (changed) {
            if (updated.length > knownIdsCap) updated = updated.slice(updated.length - knownIdsCap)
            knownIds = updated
        }
    }

    function next() {
        if (count === 0) return
        lockUserSelection(1200)
        currentId = queue[(currentIndex + 1) % count].id
    }

    function prev() {
        if (count === 0) return
        lockUserSelection(1200)
        currentId = queue[(currentIndex - 1 + count) % count].id
    }

    function goTo(i) {
        if (i >= 0 && i < count) {
            lockUserSelection(1200)
            currentId = queue[i].id
        }
    }

    function focus(id) {
        if (registry.secondaryQueue.some(a => a.id === id)) {
            lockUserSelection(1200)
            currentId = id
        }
    }

    function dismissCurrent() {
        const item = currentItem
        if (!item || item.dismissible === false) return
        if (item.raw && typeof item.raw.dismiss === "function") {
            try { item.raw.dismiss() } catch (e) { /* تجاهل */ }
        }
        registry.end(item.id)
    }
}