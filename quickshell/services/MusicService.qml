//MusicService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: manager

    readonly property list<MprisPlayer> players: Mpris.players.values
    readonly property bool hasMultiplePlayers: players.length > 1

    // المشغل المختار يدوياً (null = اختيار تلقائي)
    property var selectedPlayer: null

    readonly property var activePlayer: {
        // 1) الاختيار اليدوي إن كان ما زال موجوداً
        if (selectedPlayer) {
            for (var j = 0; j < players.length; j++) {
                if (players[j] === selectedPlayer)
                    return selectedPlayer
            }
        }
        // 2) تلقائي: أول مشغل يعمل، وإلا الأول
        for (var i = 0; i < players.length; i++) {
            var p = players[i]
            if (p && p.isPlaying)
                return p
        }
        return players.length > 0 ? players[0] : null
    }

    readonly property string title: activePlayer ? (activePlayer.trackTitle || "No Title") : "لا يوجد مشغل"
    readonly property string artist: activePlayer ? (activePlayer.trackArtist || "Unknown Artist") : "انتظر..."
    readonly property string album: activePlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string identity: activePlayer ? (activePlayer.identity || "") : ""
    readonly property string artUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""

    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false

    readonly property bool canPlay: activePlayer ? activePlayer.canPlay : false
    readonly property bool canPause: activePlayer ? activePlayer.canPause : false
    readonly property bool canToggle: activePlayer ? activePlayer.canTogglePlaying : false
    readonly property bool canNext: activePlayer ? activePlayer.canGoNext : false
    readonly property bool canPrev: activePlayer ? activePlayer.canGoPrevious : false
    readonly property bool canSeek: activePlayer ? activePlayer.canSeek : false
    readonly property bool positionSupported: activePlayer ? activePlayer.positionSupported : false

    readonly property bool shuffleSupported: activePlayer ? activePlayer.shuffleSupported : false
    readonly property bool loopSupported: activePlayer ? activePlayer.loopSupported : false
    readonly property bool canControl: activePlayer ? activePlayer.canControl : false
    readonly property bool shuffle: activePlayer ? activePlayer.shuffle : false
    readonly property var loopState: activePlayer ? activePlayer.loopState : MprisLoopState.None

    readonly property real duration: activePlayer ? Math.max(activePlayer.length || 1.0, 1.0) : 1.0
    property real position: activePlayer ? activePlayer.position : 0.0

    // ───────── اختيار المصدر ─────────
    function selectPlayer(p) {
        selectedPlayer = p
        syncPosition()
    }

    function clearSelection() {
        selectedPlayer = null
    }

    function nextPlayer() {
        if (players.length < 2)
            return

        var idx = -1
        for (var i = 0; i < players.length; i++) {
            if (players[i] === activePlayer) {
                idx = i
                break
            }
        }
        selectPlayer(players[(idx + 1) % players.length])
    }

    // تنظيف الاختيار إذا أُغلق المشغل المختار
    onPlayersChanged: {
        if (!selectedPlayer)
            return

        for (var i = 0; i < players.length; i++) {
            if (players[i] === selectedPlayer)
                return
        }
        selectedPlayer = null
    }

    // ───────── التحكم ─────────
    function syncPosition() {
        position = activePlayer ? activePlayer.position : 0.0
    }

    function togglePlay() {
        if (activePlayer && canToggle)
            activePlayer.togglePlaying()
    }

    function next() {
        if (activePlayer && canNext)
            activePlayer.next()
    }

    function previous() {
        if (activePlayer && canPrev)
            activePlayer.previous()
    }

    function seekTo(pos) {
        if (!activePlayer || !canSeek)
            return

        var clamped = Math.max(0.0, Math.min(duration, pos))
        var currentPos = activePlayer ? activePlayer.position : position
        var delta = clamped - currentPos

        if (Math.abs(delta) < 0.05) {
            position = clamped
            return
        }

        activePlayer.seek(delta)
        position = clamped
    }

    function seekToRatio(ratio) {
        if (!activePlayer || !canSeek)
            return

        var clamped = Math.max(0.0, Math.min(1.0, ratio))
        seekTo(clamped * duration)
    }

    function toggleShuffle() {
        if (activePlayer && canControl && shuffleSupported)
            activePlayer.shuffle = !activePlayer.shuffle
    }

    function cycleLoop() {
        if (!activePlayer || !canControl || !loopSupported)
            return

        switch (activePlayer.loopState) {
        case MprisLoopState.None:
            activePlayer.loopState = MprisLoopState.Playlist
            break
        case MprisLoopState.Playlist:
            activePlayer.loopState = MprisLoopState.Track
            break
        case MprisLoopState.Track:
            activePlayer.loopState = MprisLoopState.None
            break
        }
    }

    function formatTime(secs) {
        var total = Math.max(0, Math.floor(secs))
        var m = Math.floor(total / 60)
        var s = total % 60
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    onActivePlayerChanged: syncPosition()
}