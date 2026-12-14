import QtQuick

// Authentic Winamp 2.x 19-band spectrum analyzer (green -> yellow -> red fire gradient + falling peak dots)
// Click directly on the analyzer to cycle: Spectrum Bars -> Oscilloscope Waveform -> Off
Item {
    id: vis

    required property var skin
    property var bands: []
    property var peaks: []
    property var wave: []
    // "bars" | "osc" | "off"
    property string visMode: "bars"
    property bool isPlaying: false

    signal modeClicked()

    WinBevel {
        anchors.fill: parent
        skin: vis.skin
        style: "sunken1"
        fillColor: vis.skin.lcdBg
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.margins: 2

        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var w = width;
            var h = height;
            if (w <= 4 || h <= 4) return;

            // Classic subtle dark pixel dot grid inside LCD
            ctx.fillStyle = vis.skin.isRetro ? "#0A1B0A" : Qt.rgba(0.5, 0.5, 0.5, 0.08).toString();
            for (var gy = 2; gy < h; gy += 4) {
                for (var gx = 2; gx < w; gx += 4) {
                    ctx.fillRect(gx, gy, 1, 1);
                }
            }

            if (vis.visMode === "off") {
                return;
            }

            if (vis.visMode === "osc") {
                var pts = vis.wave || [];
                var n = pts.length;
                var midY = h / 2.0;
                ctx.strokeStyle = vis.skin.lcdText.toString();
                ctx.lineWidth = 1.5;
                ctx.beginPath();
                if (n < 2) {
                    ctx.moveTo(0, midY);
                    ctx.lineTo(w, midY);
                } else {
                    for (var i = 0; i < n; i++) {
                        var px = (i / (n - 1)) * w;
                        var py = midY - Math.max(-1, Math.min(1, pts[i])) * (h * 0.44);
                        if (i === 0) ctx.moveTo(px, py);
                        else ctx.lineTo(px, py);
                    }
                }
                ctx.stroke();
                return;
            }

            // Classic Winamp 19-band segmented spectrum bars
            var bArr = vis.bands || [];
            var pArr = vis.peaks || [];
            var count = Math.max(19, bArr.length);
            var gap = 1;
            var barW = Math.max(2, Math.floor((w - (count - 1) * gap) / count));
            var totalW = count * barW + (count - 1) * gap;
            var startX = Math.max(0, Math.floor((w - totalW) / 2));

            var segH = 2;
            var segGap = 1;
            var segStep = segH + segGap;
            var maxSegs = Math.max(4, Math.floor(h / segStep));

            for (var b = 0; b < count; b++) {
                var val = (b < bArr.length) ? Math.max(0, Math.min(1, bArr[b])) : 0;
                var pk = (b < pArr.length) ? Math.max(0, Math.min(1, pArr[b])) : 0;
                var bx = startX + b * (barW + gap);
                var litSegs = Math.round(val * maxSegs);

                for (var s = 0; s < litSegs; s++) {
                    var ratio = s / Math.max(1, maxSegs - 1);
                    // Classic Winamp 2.x palette: bottom emerald green -> yellow -> top crimson red
                    if (ratio >= 0.78) {
                        ctx.fillStyle = "#FF2A1A";
                    } else if (ratio >= 0.56) {
                        ctx.fillStyle = "#FF9900";
                    } else if (ratio >= 0.36) {
                        ctx.fillStyle = "#E6E600";
                    } else {
                        ctx.fillStyle = "#00E600";
                    }
                    var sy = h - (s + 1) * segStep + segGap;
                    ctx.fillRect(bx, sy, barW, segH);
                }

                // Falling silver/white peak cap (iconic Winamp touch!)
                if (pk > 0.03) {
                    var pkSeg = Math.min(maxSegs - 1, Math.round(pk * (maxSegs - 1)));
                    var pkY = h - (pkSeg + 1) * segStep + segGap;
                    ctx.fillStyle = "#D8DCE8";
                    ctx.fillRect(bx, pkY, barW, 1);
                }
            }
        }
    }

    onBandsChanged: canvas.requestPaint()
    onPeaksChanged: canvas.requestPaint()
    onWaveChanged: canvas.requestPaint()
    onVisModeChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: vis.modeClicked()
    }
}
