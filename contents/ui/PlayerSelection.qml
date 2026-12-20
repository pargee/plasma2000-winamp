import QtQml
import QtQml.Models

// Plasma's automatic row can follow a looping browser video while music
// is playing. Watch the real players too, including ones Plasma didn't pick.
Instantiator {
    required property int playingStatus

    delegate: QtObject {
        required property bool isMultiplexer
        required property var container
    }

    function playingQueue(candidate) {
        return candidate && candidate.playbackStatus === playingStatus && candidate.hasTrackList;
    }

    function preferred(current) {
        if (playingQueue(current)) return current;
        for (let i = 0; i < count; ++i) {
            const row = objectAt(i);
            if (row && !row.isMultiplexer && playingQueue(row.container)) return row.container;
        }
        return current;
    }

    // Index zero is automatic. A right-click selection always wins.
    readonly property var player: model.currentIndex === 0
        ? preferred(model.currentPlayer) : model.currentPlayer

    // The container's objectName identifies the MPRIS instance. The
    // human-readable identity can be shared by multiple browser sessions.
    readonly property string hint: {
        const name = player?.objectName;
        if (!name) return player?.identity || "sidra";
        const prefix = "org.mpris.MediaPlayer2.";
        return name.startsWith(prefix) ? name : prefix + name;
    }

    function cycle() {
        if (count <= 1) return false;
        let next = (model.currentIndex + 1) % count;
        // Visit each player once, returning to automatic when we wrap.
        if (next !== 0 && objectAt(next)?.container === preferred(objectAt(0)?.container)) {
            next = (next + 1) % count;
        }
        model.currentIndex = next;
        return true;
    }
}
