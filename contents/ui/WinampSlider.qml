import QtQuick

// Authentic Winamp chunky metallic seek / volume slider with buttery local drag tracking
// and mouse-wheel volume support (eliminates async D-Bus snap-back choppiness).
Item {
    id: slider

    required property var skin
    property real value: 0.0 // 0.0 .. 1.0 external value
    property bool enabledControl: true
    // "seek" | "volume"
    property string sliderKind: "seek"
    // If true, emits throttled live updates while dragging; otherwise only commits on release.
    property bool liveUpdate: sliderKind === "volume"

    property bool dragging: false
    property real _localValue: 0.0
    property bool _holdAfterRelease: false

    signal moved(real newValue)

    implicitHeight: skin.sz(14)
    implicitWidth: 160

    readonly property real displayValue: (dragging || _holdAfterRelease)
        ? Math.max(0.0, Math.min(1.0, _localValue))
        : Math.max(0.0, Math.min(1.0, value))
    readonly property int thumbW: skin.sz(sliderKind === "seek" ? 22 : 14)

    // Brief post-release hold so slow async MPRIS volume/position replies don't cause thumb flicker
    Timer {
        id: releaseHoldTimer
        interval: 260
        repeat: false
        onTriggered: slider._holdAfterRelease = false
    }

    // Throttle live volume D-Bus writes to ~22 Hz while keeping visual thumb at 60 FPS
    Timer {
        id: liveThrottle
        interval: 45
        repeat: false
        onTriggered: {
            if (slider.dragging && slider.liveUpdate) {
                slider.moved(slider._localValue);
            }
        }
    }

    // Sunken groove
    WinBevel {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: skin.sz(sliderKind === "volume" ? 8 : 7)
        skin: slider.skin
        style: "sunken1"
        fillColor: slider.skin.isRetro ? "#101218" : slider.skin.chassisAlt

        // Classic Winamp green -> yellow -> red volume intensity ramp inside groove
        Rectangle {
            visible: slider.sliderKind === "volume"
            anchors.fill: parent
            anchors.margins: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00B800" }
                GradientStop { position: 0.55; color: "#D6D600" }
                GradientStop { position: 1.0; color: "#D62010" }
            }
            opacity: slider.enabledControl ? 0.88 : 0.35
        }

        // Subtle filled progress inside seek groove
        Rectangle {
            visible: slider.sliderKind === "seek"
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.margins: 1
            width: Math.max(0, Math.round((parent.width - 2) * slider.displayValue))
            color: slider.skin.isWinamp ? "#2D5A36" : slider.skin.titleStart
        }
    }

    // Chunky metallic raised thumb
    Item {
        id: thumb
        width: slider.thumbW
        height: parent.height
        x: Math.round((parent.width - width) * slider.displayValue)
        anchors.verticalCenter: parent.verticalCenter

        WinBevel {
            anchors.fill: parent
            skin: slider.skin
            metallicButton: true
            style: mouse.pressed ? "sunken1" : "raised1"
            fillColor: mouse.pressed ? slider.skin.btnPressed : (mouse.containsMouse ? slider.skin.btnHover : slider.skin.btnFace)
        }

        // Center notch grip lines on thumb
        Row {
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: slider.sliderKind === "seek" ? 3 : 1
                delegate: Rectangle {
                    width: 1
                    height: Math.max(4, thumb.height - 6)
                    color: slider.skin.btnBevelShadow
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: slider.enabledControl
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        function calcRatio(mx) {
            var usable = Math.max(1, width - slider.thumbW);
            return Math.max(0.0, Math.min(1.0, (mx - slider.thumbW / 2.0) / usable));
        }

        onPressed: function(ev) {
            releaseHoldTimer.stop();
            slider._holdAfterRelease = false;
            slider._localValue = calcRatio(ev.x);
            slider.dragging = true;
            if (slider.liveUpdate) {
                slider.moved(slider._localValue);
            }
        }

        onPositionChanged: function(ev) {
            if (!pressed) return;
            slider._localValue = calcRatio(ev.x);
            if (slider.liveUpdate && !liveThrottle.running) {
                liveThrottle.start();
            }
        }

        onReleased: {
            if (!slider.dragging) return;
            liveThrottle.stop();
            slider.dragging = false;
            slider._holdAfterRelease = true;
            releaseHoldTimer.restart();
            slider.moved(slider._localValue);
        }

        onCanceled: {
            liveThrottle.stop();
            slider.dragging = false;
            slider._holdAfterRelease = false;
        }

        // Smooth mouse wheel adjustment on volume slider (±5% per notch)
        onWheel: function(wheel) {
            if (slider.sliderKind !== "volume") {
                wheel.accepted = false;
                return;
            }
            var step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            var nextVal = Math.max(0.0, Math.min(1.0, slider.displayValue + step));
            slider._localValue = nextVal;
            slider._holdAfterRelease = true;
            releaseHoldTimer.restart();
            slider.moved(nextVal);
            wheel.accepted = true;
        }
    }
}
