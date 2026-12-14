import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.private.mpris as Mpris
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: skinTokens.isRetro
        ? PlasmaCore.Types.NoBackground
        : PlasmaCore.Types.DefaultBackground

    // Desktop / plasmawindowed -> full Winamp deck; Panel -> Winamp WindowShade mini-bar
    preferredRepresentation: (Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                              || Plasmoid.formFactor === PlasmaCore.Types.Vertical)
        ? compactRepresentation
        : fullRepresentation

    SkinTokens {
        id: skinTokens
        mode: Plasmoid.configuration.skinMode || "winamp"
        fontScalePct: Plasmoid.configuration.fontScalePct || 115
    }

    // Native Plasma 6 MPRIS2 model (Sidra, Firefox, Spotify, VLC, etc.)
    Mpris.Mpris2Model {
        id: mpris2
    }

    // Native Plasma 6 TasksModel for genuine Wayland window activation (brings Sidra to front!)
    TaskManager.TasksModel {
        id: tasksModel
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    readonly property var player: mpris2.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool isPlaying: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool isPaused: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Paused
    readonly property bool canSeek: hasPlayer && player.canSeek
    readonly property bool canGoNext: hasPlayer && player.canGoNext
    readonly property bool canGoPrevious: hasPlayer && player.canGoPrevious

    readonly property string playerIdentity: hasPlayer ? (player.identity || "Player") : "No Player"
    readonly property string playerShortName: {
        if (!hasPlayer) return "MPRIS";
        var id = String(player.identity || "MPRIS").trim();
        if (id.toLowerCase().indexOf("sidra") !== -1) return "SIDRA";
        if (id.toLowerCase().indexOf("firefox") !== -1) return "FFOX";
        if (id.toLowerCase().indexOf("spotify") !== -1) return "SPOT";
        return id.slice(0, 6).toUpperCase();
    }

    readonly property string trackTitle: hasPlayer ? (player.track || "") : ""
    readonly property string trackArtist: hasPlayer ? (player.artist || "") : ""
    readonly property string trackAlbum: hasPlayer ? (player.album || "") : ""
    readonly property string artUrl: hasPlayer ? String(player.artUrl || "") : ""
    readonly property real trackLength: hasPlayer ? Math.max(0, Number(player.length || 0)) : 0
    readonly property real volumeLevel: hasPlayer ? Math.max(0.0, Math.min(1.0, Number(player.volume || 0))) : 0.5
    readonly property bool isShuffle: hasPlayer && player.shuffle === Mpris.ShuffleStatus.On
    // 0 = None, 1 = Playlist, 2 = Track
    readonly property int repeatMode: {
        if (!hasPlayer) return 0;
        if (player.loopStatus === Mpris.LoopStatus.Track) return 2;
        if (player.loopStatus === Mpris.LoopStatus.Playlist) return 1;
        return 0;
    }

    // Extended metadata from MPRIS2 (populated by tracklist.py)
    property string trackYear: ""
    property string trackGenre: ""
    property int trackNumber: 0
    property string trackAppleUrl: ""
    property string _lastLoggedKey: ""

    property bool showRemaining: false
    property real trackPosition: 0
    property string visMode: Plasmoid.configuration.visualizerMode || "bars"

    // Live PipeWire FFT spectrum arrays (loopback HTTP from fft_worker.py)
    property var fftBands: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var fftPeaks: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var fftWave: []
    property bool _fftStarting: false
    property int _fftMissCount: 0

    // MPRIS2 TrackList queue
    property var queueTracks: []
    property bool queueSupported: false
    property string queueTotalText: "0:00"
    property bool queueLoading: false

    // Winamp 2.95 Media Library (ML) state
    property bool mlLoading: false
    property var searchAlbums: []
    property var searchSongs: []
    property var recentAlbums: []
    property var recentSongs: []
    property var selectedAlbum: null
    property var selectedAlbumTracks: []

    property int _cmdSeq: 0

    readonly property string fftUrl: "http://127.0.0.1:18975/fft"
    readonly property string fftScriptPath: {
        var u = Qt.resolvedUrl("../scripts/fft_worker.py").toString();
        return u.indexOf("file://") === 0 ? u.slice(7) : u;
    }
    readonly property string tracklistScriptPath: {
        var u = Qt.resolvedUrl("../scripts/tracklist.py").toString();
        return u.indexOf("file://") === 0 ? u.slice(7) : u;
    }
    readonly property string libraryScriptPath: {
        var u = Qt.resolvedUrl("../scripts/library.py").toString();
        return u.indexOf("file://") === 0 ? u.slice(7) : u;
    }

    function formatUs(us) {
        var totalSec = Math.max(0, Math.floor(us / 1000000));
        var mins = Math.floor(totalSec / 60);
        var secs = totalSec % 60;
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    readonly property string formattedTime: {
        if (!hasPlayer) return "00:00";
        if (showRemaining && trackLength > 0) {
            var rem = Math.max(0, trackLength - trackPosition);
            return "-" + formatUs(rem);
        }
        return formatUs(trackPosition);
    }

    readonly property string marqueeText: {
        if (!hasPlayer) return "WINAMP 2.95 — Click ⏏ to launch Sidra (Apple Music)";
        var parts = [];
        if (trackArtist) parts.push(trackArtist);
        if (trackTitle) parts.push(trackTitle);
        var base = parts.length > 0 ? parts.join(" - ") : (playerIdentity + " — Ready");
        var dur = trackLength > 0 ? (" (" + formatUs(trackLength) + ")") : "";
        return "*** " + base + dur + " ***";
    }

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() {
            if (root.player) root.trackPosition = Number(root.player.position || 0);
        }
        function onTrackChanged() {
            if (root.player) {
                root.player.updatePosition();
                root.trackPosition = Number(root.player.position || 0);
            }
            root.refreshQueue();
            root.updateTooltip();
        }
        function onPlaybackStatusChanged() {
            if (root.player) root.player.updatePosition();
            root.syncVisualizerWorker();
            root.refreshQueue();
            root.updateTooltip();
        }
    }

    onPlayerChanged: {
        if (player) {
            player.updatePosition();
            trackPosition = Number(player.position || 0);
        } else {
            trackPosition = 0;
        }
        syncVisualizerWorker();
        refreshQueue();
        updateTooltip();
    }

    Timer {
        id: posTimer
        interval: 1000
        running: root.isPlaying
        repeat: true
        onTriggered: {
            if (root.trackLength > 0) {
                root.trackPosition = Math.min(root.trackLength, root.trackPosition + 1000000);
            } else {
                root.trackPosition += 1000000;
            }
        }
    }

    Timer {
        interval: 10000
        running: root.isPlaying
        repeat: true
        onTriggered: {
            if (root.player) root.player.updatePosition();
        }
    }

    // --- Transport Actions ---
    function play() { if (player) player.Play(); }
    function pause() { if (player) player.Pause(); }
    function playPause() { if (player) player.PlayPause(); }
    function stop() { if (player) player.Stop(); }
    function next() { if (player) player.Next(); }
    function previous() { if (player) player.Previous(); }

    function seekToRatio(ratio) {
        if (!player || trackLength <= 0) return;
        var target = Math.round(Math.max(0, Math.min(1, ratio)) * trackLength);
        trackPosition = target;
        player.position = target;
    }

    function setVolume(vol) {
        if (!player) return;
        player.volume = Math.max(0.0, Math.min(1.0, vol));
    }

    function toggleShuffle() {
        if (!player) return;
        player.shuffle = isShuffle ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On;
    }

    function cycleRepeat() {
        if (!player) return;
        if (repeatMode === 0) player.loopStatus = Mpris.LoopStatus.Playlist;
        else if (repeatMode === 1) player.loopStatus = Mpris.LoopStatus.Track;
        else player.loopStatus = Mpris.LoopStatus.None;
    }

    function cyclePlayer() {
        var count = mpris2.rowCount();
        if (count <= 1) {
            raiseOrLaunchPlayer();
            return;
        }
        mpris2.currentIndex = (mpris2.currentIndex + 1) % count;
    }

    function cycleVisMode() {
        if (visMode === "bars") visMode = "osc";
        else if (visMode === "osc") visMode = "off";
        else visMode = "bars";
        syncVisualizerWorker();
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    function runShell(cmd) {
        _cmdSeq += 1;
        execSource.connectSource(cmd + " #seq=" + _cmdSeq);
    }

    // Reliably activate/unminimize Sidra (or current player) on Wayland via Plasma TasksModel,
    // falling back to MPRIS Raise() and kioclient desktop launch if hidden to tray or not open.
    function raiseOrLaunchPlayer() {
        var needle = hasPlayer
            ? String(player.desktopEntry || player.identity || "sidra").toLowerCase()
            : String(Plasmoid.configuration.launchCommand || "sidra").toLowerCase();

        // 1. Try native Plasma TasksModel activation (uses a real Wayland activation token!)
        for (var i = 0; i < tasksModel.count; i++) {
            var idx = tasksModel.makeModelIndex(i);
            var appName = String(tasksModel.data(idx, TaskManager.AbstractTasksModel.AppName) || "").toLowerCase();
            var appId = String(tasksModel.data(idx, TaskManager.AbstractTasksModel.AppId) || "").toLowerCase();
            var display = String(tasksModel.data(idx, Qt.DisplayRole) || "").toLowerCase();
            if ((appName && appName.indexOf(needle) !== -1)
                || (appId && appId.indexOf(needle) !== -1)
                || (display && display.indexOf(needle) !== -1)) {
                var isMin = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsMinimized);
                if (isMin) {
                    tasksModel.requestToggleMinimized(idx);
                }
                tasksModel.requestActivate(idx);
                return;
            }
        }

        // 2. If hidden to system tray or not in taskbar, trigger MPRIS Raise() + desktop launcher
        if (hasPlayer && player.canRaise) {
            player.Raise();
        }
        var launchCmd = Plasmoid.configuration.launchCommand || "sidra";
        if (launchCmd === "sidra") {
            runShell("(kioclient exec /usr/share/applications/sidra.desktop || nohup sidra) >/dev/null 2>&1 &");
        } else {
            runShell("nohup " + launchCmd + " >/dev/null 2>&1 &");
        }
    }

    // --- MPRIS2 TrackList Queue + Extended Metadata ---
    function refreshQueue() {
        if (!hasPlayer) {
            queueTracks = [];
            queueSupported = false;
            queueTotalText = "0:00";
            return;
        }
        queueLoading = true;
        _cmdSeq += 1;
        var hint = String(player.identity || "sidra").toLowerCase();
        var cmd = "python3 " + shellQuote(tracklistScriptPath) + " list " + shellQuote(hint) + " #qlist=" + _cmdSeq;
        queueSource.connectSource(cmd);
    }

    function jumpToTrack(trackId) {
        if (!trackId) return;
        var hint = hasPlayer ? String(player.identity || "sidra").toLowerCase() : "sidra";
        runShell("python3 " + shellQuote(tracklistScriptPath) + " goto " + shellQuote(trackId) + " " + shellQuote(hint));
        queueSyncDelay.restart();
    }

    Timer {
        id: queueSyncDelay
        interval: 650
        repeat: false
        onTriggered: root.refreshQueue()
    }

    // --- Winamp 2.95 Media Library (Apple Music Search + Album Lookup + Recent/Pinned) ---
    function searchCatalog(query) {
        var q = String(query || "").trim();
        if (!q) return;
        mlLoading = true;
        _cmdSeq += 1;
        var cmd = "python3 " + shellQuote(libraryScriptPath) + " search " + shellQuote(q) + " #mlsearch=" + _cmdSeq;
        mlSearchSource.connectSource(cmd);
    }

    function inspectAlbum(albumObj) {
        if (!albumObj || !albumObj.id) return;
        selectedAlbum = albumObj;
        selectedAlbumTracks = [];
        mlLoading = true;
        _cmdSeq += 1;
        var cmd = "python3 " + shellQuote(libraryScriptPath) + " album " + shellQuote(albumObj.id) + " #mlalbum=" + _cmdSeq;
        mlAlbumSource.connectSource(cmd);
    }

    function openAppleUrl(url) {
        if (!url) return;
        var hint = hasPlayer ? String(player.identity || "sidra").toLowerCase() : "sidra";
        runShell("python3 " + shellQuote(libraryScriptPath) + " open " + shellQuote(url) + " " + shellQuote(hint));
        queueSyncDelay.restart();
    }

    function loadRecentLibrary(filterText) {
        _cmdSeq += 1;
        var f = String(filterText || "").trim();
        var cmd = "python3 " + shellQuote(libraryScriptPath) + " history-list " + shellQuote(f) + " #mlhist=" + _cmdSeq;
        mlHistorySource.connectSource(cmd);
    }

    function _logCurrentTrack(metaObj) {
        if (!metaObj || !metaObj.title) return;
        var key = (metaObj.artist || "") + "||" + metaObj.title;
        if (key === _lastLoggedKey) return;
        _lastLoggedKey = key;
        runShell("python3 " + shellQuote(libraryScriptPath) + " history-log " + shellQuote(JSON.stringify(metaObj)));
    }

    // Reactive pinned-status helpers so ★ Pin buttons reflect live state immediately
    readonly property bool isCurrentTrackPinned: {
        if (!trackTitle) return false;
        var k = (trackArtist || "").toLowerCase() + "||" + trackTitle.toLowerCase();
        var list = recentSongs || [];
        for (var i = 0; i < list.length; i++) {
            if (list[i].key === k && list[i].pinned === true) return true;
        }
        return false;
    }

    function isAlbumPinned(albumObj) {
        if (!albumObj || !albumObj.album) return false;
        var k = (albumObj.artist || "").toLowerCase() + "||" + albumObj.album.toLowerCase();
        var list = recentAlbums || [];
        for (var i = 0; i < list.length; i++) {
            if (list[i].key === k && list[i].pinned === true) return true;
        }
        return false;
    }

    function togglePinSong(songObj) {
        if (!songObj || !songObj.title) return;
        var payload = Object.assign({ kind: "song" }, songObj);
        _cmdSeq += 1;
        mlHistorySource.connectSource("python3 " + shellQuote(libraryScriptPath) + " pin-toggle " + shellQuote(JSON.stringify(payload)) + " #mlpin=" + _cmdSeq);
    }

    function togglePinAlbum(albumObj) {
        if (!albumObj || !albumObj.album) return;
        var payload = Object.assign({ kind: "album" }, albumObj);
        _cmdSeq += 1;
        mlHistorySource.connectSource("python3 " + shellQuote(libraryScriptPath) + " pin-toggle " + shellQuote(JSON.stringify(payload)) + " #mlpin=" + _cmdSeq);
    }

    // --- Live PipeWire FFT Visualizer (Loopback HTTP) ---
    function syncVisualizerWorker() {
        if (isPlaying && visMode !== "off" && !_fftStarting) {
            _fftStarting = true;
            fftStartCooldown.restart();
            runShell("nohup python3 " + shellQuote(fftScriptPath) + " >/dev/null 2>&1 &");
        }
    }

    Timer {
        id: fftStartCooldown
        interval: 2500
        repeat: false
        onTriggered: root._fftStarting = false
    }

    Timer {
        id: fftPollTimer
        interval: 40
        running: root.visMode !== "off" && (root.isPlaying || root._hasActiveBars())
        repeat: true
        onTriggered: {
            if (!root.isPlaying) {
                root._decayBars();
                return;
            }
            var xhr = new XMLHttpRequest();
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE) return;
                if (xhr.status === 200 && xhr.responseText && xhr.responseText.length > 2) {
                    root._fftMissCount = 0;
                    try {
                        var frame = JSON.parse(xhr.responseText);
                        if (frame.ok) {
                            root.fftBands = frame.bands || root.fftBands;
                            root.fftPeaks = frame.peaks || root.fftPeaks;
                            root.fftWave = frame.wave || [];
                        }
                    } catch (e) {}
                } else {
                    root._fftMissCount += 1;
                    if (root._fftMissCount >= 12) {
                        root._fftMissCount = 0;
                        root.syncVisualizerWorker();
                    }
                }
            };
            xhr.open("GET", root.fftUrl);
            xhr.send();
        }
    }

    function _hasActiveBars() {
        for (var i = 0; i < fftBands.length; i++) {
            if (fftBands[i] > 0.01 || fftPeaks[i] > 0.01) return true;
        }
        return false;
    }

    function _decayBars() {
        var nb = [];
        var np = [];
        for (var i = 0; i < fftBands.length; i++) {
            nb.push(Math.max(0, fftBands[i] - 0.09));
            np.push(Math.max(0, fftPeaks[i] - 0.05));
        }
        fftBands = nb;
        fftPeaks = np;
        fftWave = [];
    }

    function updateTooltip() {
        toolTipMainText = hasPlayer ? ("Winamp — " + playerIdentity) : "Plasma2000 Winamp";
        if (trackTitle) {
            toolTipSubText = (trackArtist ? (trackArtist + " — ") : "") + trackTitle;
        } else {
            toolTipSubText = hasPlayer ? "Ready" : "Click ⏏ to open Sidra (Apple Music)";
        }
    }

    Plasma5Support.DataSource {
        id: execSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) { disconnectSource(sourceName); }
    }

    Plasma5Support.DataSource {
        id: queueSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            root.queueLoading = false;
            var out = (data["stdout"] || "").trim();
            if (!out) return;
            try {
                var parsed = JSON.parse(out);
                root.queueSupported = parsed.supported === true;
                root.queueTracks = parsed.tracks || [];
                root.queueTotalText = parsed.totalText || "0:00";
                var cm = parsed.currentMeta || {};
                root.trackYear = cm.year || "";
                root.trackGenre = cm.genre || "";
                root.trackNumber = cm.trackNumber || 0;
                root.trackAppleUrl = cm.appleUrl || "";
                if (cm.title) {
                    root._logCurrentTrack(cm);
                }
            } catch (e) {}
        }
    }

    Plasma5Support.DataSource {
        id: mlSearchSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            root.mlLoading = false;
            var out = (data["stdout"] || "").trim();
            if (!out) return;
            try {
                var parsed = JSON.parse(out);
                root.searchAlbums = parsed.albums || [];
                root.searchSongs = parsed.songs || [];
            } catch (e) {}
        }
    }

    Plasma5Support.DataSource {
        id: mlAlbumSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            root.mlLoading = false;
            var out = (data["stdout"] || "").trim();
            if (!out) return;
            try {
                var parsed = JSON.parse(out);
                if (parsed.album && parsed.album.album) {
                    root.selectedAlbum = parsed.album;
                }
                root.selectedAlbumTracks = parsed.tracks || [];
            } catch (e) {}
        }
    }

    Plasma5Support.DataSource {
        id: mlHistorySource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            var out = (data["stdout"] || "").trim();
            if (!out) return;
            try {
                var parsed = JSON.parse(out);
                root.recentAlbums = parsed.albums || [];
                root.recentSongs = parsed.songs || [];
            } catch (e) {}
        }
    }

    Timer {
        id: startupSyncTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (root.hasPlayer && (root.queueTracks || []).length === 0) {
                root.refreshQueue();
            }
            root.syncVisualizerWorker();
        }
    }

    Component.onCompleted: {
        syncVisualizerWorker();
        refreshQueue();
        loadRecentLibrary("");
        updateTooltip();
        startupSyncTimer.start();
    }

    compactRepresentation: CompactRepresentation {
        rootItem: root
        skin: skinTokens
    }

    fullRepresentation: FullRepresentation {
        rootItem: root
        skin: skinTokens
    }
}
