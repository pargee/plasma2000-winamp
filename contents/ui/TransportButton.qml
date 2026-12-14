import QtQuick

// Crisp metallic Winamp 2.x transport button with pixel-sharp canvas icons
// kind: "prev" | "play" | "pause" | "stop" | "next" | "eject"
Item {
    id: btn

    required property var skin
    property string kind: "play"
    property bool activeGlow: false
    property bool enabledControl: true

    signal clicked()

    implicitWidth: skin.sz(26)
    implicitHeight: skin.sz(20)

    WinBevel {
        anchors.fill: parent
        skin: btn.skin
        metallicButton: true
        style: mouse.pressed ? "sunken1" : "raised1"
        fillColor: mouse.pressed
            ? btn.skin.btnPressed
            : (mouse.containsMouse ? btn.skin.btnHover : btn.skin.btnFace)
    }

    Canvas {
        id: glyph
        anchors.fill: parent
        anchors.margins: 3
        anchors.horizontalCenterOffset: mouse.pressed ? 1 : 0
        anchors.verticalCenterOffset: mouse.pressed ? 1 : 0
        opacity: btn.enabledControl ? 1.0 : 0.42

        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var w = width;
            var h = height;
            var cx = w / 2;
            var cy = h / 2;
            var s = Math.min(w, h) * 0.42;

            ctx.fillStyle = btn.activeGlow ? "#008800" : btn.skin.btnGlyph.toString();

            if (btn.kind === "play") {
                ctx.beginPath();
                ctx.moveTo(cx - s * 0.65, cy - s);
                ctx.lineTo(cx + s * 0.9, cy);
                ctx.lineTo(cx - s * 0.65, cy + s);
                ctx.closePath();
                ctx.fill();
            } else if (btn.kind === "pause") {
                var bw = Math.max(2, s * 0.5);
                var gap = Math.max(2, s * 0.4);
                ctx.fillRect(cx - gap / 2 - bw, cy - s * 0.9, bw, s * 1.8);
                ctx.fillRect(cx + gap / 2, cy - s * 0.9, bw, s * 1.8);
            } else if (btn.kind === "stop") {
                ctx.fillRect(cx - s * 0.85, cy - s * 0.85, s * 1.7, s * 1.7);
            } else if (btn.kind === "prev") {
                var bar = Math.max(2, s * 0.35);
                ctx.fillRect(cx - s * 0.95, cy - s * 0.85, bar, s * 1.7);
                ctx.beginPath();
                ctx.moveTo(cx - s * 0.55, cy);
                ctx.lineTo(cx + s * 0.25, cy - s * 0.85);
                ctx.lineTo(cx + s * 0.25, cy + s * 0.85);
                ctx.closePath();
                ctx.fill();
                ctx.beginPath();
                ctx.moveTo(cx + s * 0.15, cy);
                ctx.lineTo(cx + s * 0.95, cy - s * 0.85);
                ctx.lineTo(cx + s * 0.95, cy + s * 0.85);
                ctx.closePath();
                ctx.fill();
            } else if (btn.kind === "next") {
                var bar2 = Math.max(2, s * 0.35);
                ctx.fillRect(cx + s * 0.95 - bar2, cy - s * 0.85, bar2, s * 1.7);
                ctx.beginPath();
                ctx.moveTo(cx + s * 0.55, cy);
                ctx.lineTo(cx - s * 0.25, cy - s * 0.85);
                ctx.lineTo(cx - s * 0.25, cy + s * 0.85);
                ctx.closePath();
                ctx.fill();
                ctx.beginPath();
                ctx.moveTo(cx - s * 0.15, cy);
                ctx.lineTo(cx - s * 0.95, cy - s * 0.85);
                ctx.lineTo(cx - s * 0.95, cy + s * 0.85);
                ctx.closePath();
                ctx.fill();
            } else if (btn.kind === "eject") {
                ctx.beginPath();
                ctx.moveTo(cx, cy - s * 0.9);
                ctx.lineTo(cx + s * 0.95, cy + s * 0.2);
                ctx.lineTo(cx - s * 0.95, cy + s * 0.2);
                ctx.closePath();
                ctx.fill();
                ctx.fillRect(cx - s * 0.95, cy + s * 0.45, s * 1.9, Math.max(2, s * 0.4));
            }
        }
    }

    onKindChanged: glyph.requestPaint()
    onActiveGlowChanged: glyph.requestPaint()
    onEnabledControlChanged: glyph.requestPaint()

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabledControl
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
