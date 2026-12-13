// ActivityModel.qml
// مصدر البيانات الحيّة للجزيرة: حالة الوسائط (مفوَّضة إلى MusicService
// الموجودة أصلاً في المشروع) + طابور الإشعارات. لا يحتوي أي شكل بصري.

import QtQuick
import Quickshell.Services.Mpris
import qs.services

QtObject {
    id: model

    property int queueMaxItems: 8

    // ── الوسائط: نعتمد على MusicService (نفس مصدر مشغّل الشريط الأساسي) ──
    readonly property var activePlayer: MusicService.activePlayer
    readonly property bool mediaActive: MusicService.activePlayer !== null
    readonly property bool mediaPlaying: MusicService.isPlaying

    // روابط فن الألبوم لكل المشغّلات المكتشَفة عبر MPRIS مباشرة (تحميل
    // مسبق شامل)، بغضّ النظر عن أيّها المشغّل النشط في MusicService.
    readonly property var allArtUrls: {
        const urls = []
        for (const p of Mpris.players.values) {
            const u = p.trackArtUrl
            if (u && u.length > 0 && urls.indexOf(u) === -1) urls.push(u)
        }
        return urls
    }

    // ── طابور الإشعارات ──
    property var notificationQueue: []   // [{ id, appName, summary, body, raw }]
    readonly property bool notificationActive: notificationQueue.length > 0
    readonly property bool bothActive: mediaActive && notificationActive

    function pushNotification(n) {
        const entry = {
            id: n.id ?? Date.now() + Math.random(),
            appName: n.appName ?? "",
            summary: n.summary ?? "",
            body: n.body ?? "",
            raw: n
        }
        let q = notificationQueue.slice()
        q.push(entry)
        if (q.length > model.queueMaxItems) q.shift()
        notificationQueue = q
    }

    function removeAt(index) {
        let q = notificationQueue.slice()
        const entry = q[index]
        if (entry?.raw && typeof entry.raw.dismiss === "function") {
            try { entry.raw.dismiss() } catch (e) { /* تجاهل */ }
        }
        q.splice(index, 1)
        notificationQueue = q
    }

    function clearAll() {
        for (const entry of notificationQueue) {
            if (entry?.raw && typeof entry.raw.dismiss === "function") {
                try { entry.raw.dismiss() } catch (e) { /* تجاهل */ }
            }
        }
        notificationQueue = []
    }
}