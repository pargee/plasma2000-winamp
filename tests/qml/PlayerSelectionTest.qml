import QtQuick
import "../../contents/ui" as Winamp

Item {
    id: test

    QtObject {
        id: browser
        objectName: "plasma-browser-integration"
        property string identity: "Firefox"
        property int playbackStatus: 2
        property bool hasTrackList: false
    }
    QtObject {
        id: music
        objectName: "sidra"
        property int playbackStatus: 1
        property bool hasTrackList: true
    }
    ListModel {
        id: sources
        dynamicRoles: true
        property int currentIndex: 0
        readonly property var currentPlayer: count ? get(currentIndex).container : null
    }
    Winamp.PlayerSelection {
        id: selection
        model: sources
        playingStatus: 2
    }

    function check(condition, message) {
        if (!condition) throw new Error(message);
    }

    function run() {
        check(!selection.player && !selection.cycle(), "empty player model");
        sources.append({ isMultiplexer: false, container: browser });
        check(selection.player === browser && !selection.cycle(), "single browser");
        sources.insert(0, { isMultiplexer: true, container: browser });
        sources.append({ isMultiplexer: false, container: music });
        check(selection.player === browser, "paused music took over");

        // The browser stays in Playing state while music resumes independently.
        music.playbackStatus = 2;
        check(selection.player === music, "looping browser took over the music queue");
        check(selection.hint === "org.mpris.MediaPlayer2.sidra", "wrong music service");
        music.hasTrackList = false;
        check(selection.player === browser, "ignored loss of TrackList");
        music.hasTrackList = true;
        check(selection.player === music, "missed late TrackList after resume");

        selection.cycle();
        check(selection.player === browser, "could not select browser manually");
        check(selection.hint === "org.mpris.MediaPlayer2.plasma-browser-integration",
              "resolved browser by display name instead of instance");
        music.playbackStatus = 1;
        music.playbackStatus = 2;
        check(selection.player === browser, "manual selection was overridden");
        selection.cycle();
        check(selection.player === music && sources.currentIndex === 0, "did not cycle back to automatic");
        sources.remove(2);
        check(selection.player === browser, "stale queue player after disconnect");
        sources.insert(1, { isMultiplexer: false, container: music });
        check(selection.player === music, "missed reconnected music player");
        selection.cycle();
        check(selection.player === browser, "first click duplicated the automatic row");
    }

    Component.onCompleted: Qt.callLater(function() {
        try {
            run();
            Qt.quit();
        } catch (error) {
            console.error(error);
            Qt.exit(1);
        }
    })
}
