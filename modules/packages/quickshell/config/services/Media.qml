pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: media

    property bool pollPosition: false

    readonly property var players: Mpris.players.values
    readonly property MprisPlayer activePlayer: {
        if (!players || players.length === 0) return null
        return players.find(p => p && p.playbackState === MprisPlaybackState.Playing)
            ?? players.find(p => p && p.playbackState === MprisPlaybackState.Paused)
            ?? players[0]
            ?? null
    }

    readonly property bool hasPlayer: !!activePlayer && (title.length > 0 || artist.length > 0 || isPlaying)
    readonly property bool isPlaying: activePlayer?.playbackState === MprisPlaybackState.Playing
    readonly property string title: activePlayer?.trackTitle ?? ""
    readonly property string artist: activePlayer?.trackArtist ?? ""
    readonly property string album: activePlayer?.trackAlbum ?? ""
    readonly property string artUrl: activePlayer?.trackArtUrl ?? ""
    readonly property string identity: activePlayer?.identity ?? ""

    readonly property bool canToggle: !!activePlayer?.canTogglePlaying
    readonly property bool canNext: !!activePlayer?.canGoNext
    readonly property bool canPrev: !!activePlayer?.canGoPrevious
    readonly property bool canSeek: !!activePlayer?.canSeek && !!activePlayer?.lengthSupported && length > 0

    readonly property real length: activePlayer?.lengthSupported ? Math.max(0, activePlayer.length) : 0
    property real position: 0

    function syncPosition() {
        if (activePlayer && activePlayer.positionSupported) {
            position = Math.max(0, activePlayer.position)
        } else {
            position = 0
        }
    }

    function togglePlaying() {
        if (activePlayer && activePlayer.canTogglePlaying) activePlayer.togglePlaying()
    }

    function next() {
        if (activePlayer && activePlayer.canGoNext) activePlayer.next()
    }

    function previous() {
        if (activePlayer && activePlayer.canGoPrevious) activePlayer.previous()
    }

    function seekTo(seconds) {
        if (!canSeek || !activePlayer) return
        const clamped = Math.max(0, Math.min(length, seconds))
        activePlayer.position = clamped
        position = clamped
    }

    function formatTime(secs) {
        const s = Math.max(0, Math.floor(secs || 0))
        const mins = Math.floor(s / 60)
        const rem = s % 60
        return mins + ":" + (rem < 10 ? "0" : "") + rem
    }

    onActivePlayerChanged: syncPosition()
    onPollPositionChanged: if (pollPosition) syncPosition()

    Connections {
        target: media.activePlayer
        function onPostTrackChanged() { media.syncPosition() }
        function onPlaybackStateChanged() { media.syncPosition() }
        function onPositionChanged() { media.syncPosition() }
    }

    Timer {
        interval: 1000
        repeat: true
        running: media.pollPosition && media.isPlaying && !!media.activePlayer?.positionSupported
        onTriggered: media.syncPosition()
    }
}
