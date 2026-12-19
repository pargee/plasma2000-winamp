import QtQml
import QtCore

// A channel owns one DataSource command, independent of the player, song,
// query and album. Only its private file in the user runtime directory varies.
QtObject {
    id: job
    required property var source
    required property int instanceId
    required property string channel
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../scripts/winamp_request.py").toString().slice(7))
    readonly property string command: (channel === "search" || channel === "album"
        ? "timeout -k 2 15 python3 " : "timeout -k 2 10 python3 ") + quote(script) + " " + quote(staging.location)
    readonly property Settings staging: Settings {
        location: StandardPaths.writableLocation(StandardPaths.RuntimeLocation)
                  + "/plasma2000-winamp-" + job.instanceId + "-" + job.channel + ".ini"
    }

    property var pending: []
    property bool discard: false
    property var snapshot: ({})
    readonly property bool loading: pending.length > 0 || (!discard && source.connectedSources.length > 0)
    signal completed(var result)

    // Let Plasma release the previous result before reconnecting.
    readonly property Timer dispatch: Timer {
        interval: 50
        onTriggered: job.start()
    }

    function quote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function reset() {
        dispatch.stop();
        pending = [];
        discard = true;
        snapshot = {};
    }

    function submit(args) {
        // Keep every pin toggle, but collapse redundant reads and track changes.
        pending = pending.filter(item => item.action === "pin").concat([args]);
        if (!source.connectedSources.length) dispatch.restart();
    }

    function start() {
        if (!pending.length) return;
        if (source.connectedSources.length > 0) return;
        staging.setValue("payload", encodeURIComponent(JSON.stringify(pending[0])));
        staging.sync();
        pending = pending.slice(1);
        discard = false;
        source.connectSource(command);
    }

    function finish(data) {
        staging.setValue("payload", "");
        staging.sync();
        if (pending.length) {
            // Never display stale results. Retry even after malformed output
            // or a timeout if another refresh arrived during this request.
            dispatch.restart();
            return;
        }
        if (discard) return;
        let result = null;
        try {
            if (data["exit code"] === 0) result = JSON.parse(data.stdout);
        } catch (error) {
            console.warn("Invalid Winamp helper result for", channel);
        }
        snapshot = result || {};
        if (result) completed(result);
    }
}
