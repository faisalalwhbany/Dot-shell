// services/AudioManager.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // ══════════════════════════════════════════
    // ── الأجهزة الافتراضية ──
    // ══════════════════════════════════════════

    // الخرج الافتراضي الحالي (ما تستخدمه التطبيقات فعلاً)
    readonly property PwNode activeSink:   Pipewire.defaultAudioSink
    // الإدخال الافتراضي الحالي
    readonly property PwNode activeSource: Pipewire.defaultAudioSource

    // ── ربط الكائنات لتفعيل جميع الخصائص ──
    PwObjectTracker {
        objects: [
            root.activeSink,
            root.activeSource,
            ...Pipewire.nodes.values.filter(n => n !== null)
        ]
    }

    // ══════════════════════════════════════════
    // ── خصائص الخرج (مكبر الصوت) ──
    // ══════════════════════════════════════════

    readonly property real  outputVolume: activeSink?.audio?.volume  ?? 0.0
    readonly property bool  outputMuted:  activeSink?.audio?.muted   ?? false
    readonly property string outputName:  activeSink?.description    ?? activeSink?.name ?? ""
    readonly property string outputNick:  activeSink?.nickname       ?? outputName
    readonly property bool  outputReady:  activeSink?.ready          ?? false

    // قائمة قنوات الخرج (stereo = 2 قنوات)
    readonly property var outputChannels: activeSink?.audio?.channels ?? []
    readonly property var outputVolumes:  activeSink?.audio?.volumes  ?? []

    // ══════════════════════════════════════════
    // ── خصائص الإدخال (الميكروفون) ──
    // ══════════════════════════════════════════

    readonly property real   inputVolume: activeSource?.audio?.volume ?? 0.0
    readonly property bool   inputMuted:  activeSource?.audio?.muted  ?? false
    readonly property string inputName:   activeSource?.description   ?? activeSource?.name ?? ""
    readonly property string inputNick:   activeSource?.nickname      ?? inputName
    readonly property bool   inputReady:  activeSource?.ready         ?? false

    // ══════════════════════════════════════════
    // ── قوائم الأجهزة ──
    // ══════════════════════════════════════════

    // كل أجهزة الخرج (سماعات، HDMI، إلخ) — بدون streams
    readonly property var sinks: Pipewire.nodes.values.filter(function(n) {
        return n && n.isSink && !n.isStream
    })

    // كل أجهزة الإدخال (مايكروفونات) — بدون monitors و streams
    readonly property var sources: Pipewire.nodes.values.filter(function(n) {
        return n && !n.isSink && !n.isStream &&
               n.type !== "Audio/Sink.monitor" &&
               !(n.name && n.name.includes(".monitor"))
    })

    // تدفقات التطبيقات (streams) — ما يشغّله كل تطبيق
    readonly property var appStreams: Pipewire.nodes.values.filter(function(n) {
        return n && n.isStream && n.isSink && n.audio !== null
    })

    // تدفقات التسجيل (تطبيقات تسجّل من الميكروفون)
    readonly property var recordStreams: Pipewire.nodes.values.filter(function(n) {
        return n && n.isStream && !n.isSink && n.audio !== null
    })

    // ══════════════════════════════════════════
    // ── حالة الاتصال ──
    // ══════════════════════════════════════════

    readonly property bool ready: Pipewire.ready

    // ══════════════════════════════════════════
    // ── وظائف التحكم في الخرج ──
    // ══════════════════════════════════════════

    function setOutputVolume(value) {
        if (activeSink?.audio)
            activeSink.audio.volume = Math.max(0.0, Math.min(1.5, value))
    }

    function setOutputVolumePercent(percent) {
        setOutputVolume(percent / 100.0)
    }

    function toggleOutputMute() {
        if (activeSink?.audio)
            activeSink.audio.muted = !activeSink.audio.muted
    }

    function setOutputMute(muted) {
        if (activeSink?.audio)
            activeSink.audio.muted = muted
    }

    // تعيين جهاز خرج افتراضي جديد
    function setDefaultSink(node) {
        if (node) Pipewire.preferredDefaultAudioSink = node
    }

    // ══════════════════════════════════════════
    // ── وظائف التحكم في الإدخال ──
    // ══════════════════════════════════════════

    function setInputVolume(value) {
        if (activeSource?.audio)
            activeSource.audio.volume = Math.max(0.0, Math.min(1.5, value))
    }

    function setInputVolumePercent(percent) {
        setInputVolume(percent / 100.0)
    }

    function toggleInputMute() {
        if (activeSource?.audio)
            activeSource.audio.muted = !activeSource.audio.muted
    }

    function setInputMute(muted) {
        if (activeSource?.audio)
            activeSource.audio.muted = muted
    }

    // تعيين جهاز إدخال افتراضي جديد
    function setDefaultSource(node) {
        if (node) Pipewire.preferredDefaultAudioSource = node
    }

    // ══════════════════════════════════════════
    // ── وظائف التحكم في تدفقات التطبيقات ──
    // ══════════════════════════════════════════

    function setStreamVolume(node, value) {
        if (node?.audio)
            node.audio.volume = Math.max(0.0, Math.min(1.0, value))
    }

    function toggleStreamMute(node) {
        if (node?.audio)
            node.audio.muted = !node.audio.muted
    }

    // ══════════════════════════════════════════
    // ── وظائف مساعدة ──
    // ══════════════════════════════════════════

    // اسم مقروء للمستخدم من الـ node
    function nodeLabel(node) {
        if (!node) return ""
        return node.description || node.nickname || node.name || ""
    }

    // أيقونة بناءً على اسم الجهاز
    function nodeIcon(node) {
        if (!node) return "󰓃"
        var n = nodeLabel(node).toLowerCase()
        if (n.includes("hdmi") || n.includes("displayport")) return "󰡁"
        if (n.includes("bluetooth") || n.includes("headset"))  return "󰋋"
        if (n.includes("headphone"))                           return "󰋎"
        if (n.includes("usb"))                                 return "󱡒"
        if (n.includes("speaker"))                             return "󰓃"
        return "󰓃"
    }

    function micIcon(node) {
        if (!node) return "󰍬"
        var n = nodeLabel(node).toLowerCase()
        if (n.includes("bluetooth") || n.includes("headset")) return "󰋋"
        if (n.includes("usb"))                                 return "󱡒"
        return "󰍬"
    }

    // حجم الصوت كنسبة مئوية
    function volumePercent(node) {
        return Math.round((node?.audio?.volume ?? 0) * 100)
    }

    // اسم تطبيق الـ stream من الـ properties
    function streamAppName(node) {
        if (!node) return ""
        var props = node.properties
        if (!props) return node.name || ""
        return props["application.name"]
            || props["app.name"]
            || props["media.name"]
            || node.description
            || node.name
            || ""
    }
}
