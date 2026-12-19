import QtQuick
import "../../contents/ui" as Winamp

QtObject {
    id: test
    property var connectedSources: []
    property var calls: []
    property Winamp.HelperRequest queue: Winamp.HelperRequest {
        source: test
        channel: "queue"
        instanceId: 2
    }

    function check(condition, message) {
        if (!condition) throw new Error(message);
    }

    function connectSource(command) {
        check(!connectedSources.length, "overlapping probes");
        calls.push(command);
        connectedSources = [command];
    }

    function complete(title) {
        connectedSources = [];
        const data = title ? JSON.stringify({ tracks: [{ title, isCurrent: true }] }) : "";
        queue.finish({ stdout: data, "exit code": title ? 0 : 124 });
    }

    // Drive the same one-shot dispatch used after disconnecting from Plasma.
    function dispatch() {
        check(queue.dispatch.running, "no queued probe");
        queue.dispatch.stop();
        queue.start();
    }

    function run() {
        queue.submit({ action: "list", hint: "player A" });
        dispatch();
        for (let i = 0; i < 8; i++) queue.submit({ action: "list", hint: "player A" });
        check(calls.length === 1 && queue.loading, "did not coalesce track changes");
        complete("old");
        check(!queue.snapshot.tracks && queue.loading, "published stale metadata");
        dispatch();
        complete("new");
        check(calls.length === 2 && calls[0] === calls[1], "did not reuse command");
        check(queue.snapshot.tracks[0].title === "new" && !queue.loading, "lost new track");

        queue.submit({ action: "list", hint: "player A" });
        dispatch();
        queue.submit({ action: "list", hint: "player B" });
        complete(null);
        dispatch();
        const staged = JSON.parse(decodeURIComponent(queue.staging.value("payload")));
        check(staged.hint === "player B", "timeout lost player change");
        check(calls.every(cmd => cmd === calls[0]), "player name entered the command");
        queue.reset();
        complete("stale");
        check(!queue.snapshot.tracks && !queue.loading && !queue.dispatch.running,
              "removed player repopulated the queue");

        queue.submit({ action: "pin", item: { title: "one" } });
        queue.submit({ action: "pin", item: { title: "two" } });
        queue.submit({ action: "recent" });
        for (const title of ["one", "two"]) {
            dispatch();
            const pin = JSON.parse(decodeURIComponent(queue.staging.value("payload")));
            check(pin.item.title === title, "pin lost or applied out of order");
            complete(title);
        }
        dispatch();
        complete("refreshed");
        check(!queue.loading && !queue.staging.value("payload"), "request remained active");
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
