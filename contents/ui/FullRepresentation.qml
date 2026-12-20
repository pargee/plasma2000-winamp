import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid

Item {
    id: deck

    required property var rootItem
    required property var skin

    property bool showArtDrawer: Plasmoid.configuration.showArtDrawer === true
    property bool showPlaylistDrawer: Plasmoid.configuration.showPlaylistDrawer !== false
    property bool showMediaLibrary: Plasmoid.configuration.showMediaLibrary === true
    property string queueFilter: ""
    property int playlistUserHeight: skin.sz(150)
    property int mlUserHeight: skin.sz(214)

    readonly property var filteredQueue: {
        var list = rootItem.queueTracks || [];
        var q = queueFilter.trim().toLowerCase();
        if (!q) return list;
        var out = [];
        for (var i = 0; i < list.length; i++) {
            var t = list[i];
            if ((t.title || "").toLowerCase().indexOf(q) !== -1
                || (t.artist || "").toLowerCase().indexOf(q) !== -1
                || (t.album || "").toLowerCase().indexOf(q) !== -1) {
                out.push(t);
            }
        }
        return out;
    }

    readonly property bool hasExpandableDrawer: showPlaylistDrawer || showMediaLibrary

    // Standard Plasma2000 stackable desktop column width (410px — matches AI Quota Monitor)
    implicitWidth: 410
    implicitHeight: mainCol.implicitHeight + skin.sz(12)
    Layout.minimumWidth: 340
    Layout.preferredWidth: 410
    Layout.minimumHeight: deck.hasExpandableDrawer ? skin.sz(250) : (mainCol.implicitHeight + skin.sz(12))
    Layout.preferredHeight: implicitHeight

    // Outer Winamp 2.95 / Win2000 metallic chassis:
    // - Tightly locked when only the main deck is shown
    // - Expands cleanly to fill widget height when PL or ML is open so you can stretch the playlist/library!
    Item {
        id: chassisFrame
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: deck.hasExpandableDrawer
            ? Math.max(skin.sz(250), deck.height)
            : (mainCol.implicitHeight + skin.sz(12))

        WinBevel {
            anchors.fill: parent
            skin: deck.skin
            style: "raised2"
            fillColor: skin.chassis
        }

        ColumnLayout {
            id: mainCol
            anchors.fill: parent
            anchors.margins: skin.sz(6)
            spacing: skin.sz(6)

            // 1. Classic Winamp 2.95 Titlebar (gold horizontal pinstripes + centered WINAMP)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.minimumHeight: skin.sz(20)
                Layout.preferredHeight: skin.sz(20)
                Layout.maximumHeight: skin.sz(20)
                radius: skin.radius
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: skin.titleStart }
                    GradientStop { position: 0.5; color: skin.isWinamp ? "#2D3C63" : skin.titleEnd }
                    GradientStop { position: 1.0; color: skin.isWinamp ? skin.titleStart : skin.titleEnd }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 5
                    anchors.rightMargin: 4
                    spacing: 5

                    // Iconic Winamp lightning bolt badge
                    Canvas {
                        Layout.preferredWidth: skin.sz(12)
                        Layout.preferredHeight: skin.sz(12)
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            var w = width, h = height;
                            ctx.fillStyle = deck.skin.isWinamp ? "#F2C94C" : "#FFFFFF";
                            ctx.beginPath();
                            ctx.moveTo(w * 0.62, h * 0.05);
                            ctx.lineTo(w * 0.20, h * 0.54);
                            ctx.lineTo(w * 0.50, h * 0.54);
                            ctx.lineTo(w * 0.36, h * 0.95);
                            ctx.lineTo(w * 0.82, h * 0.42);
                            ctx.lineTo(w * 0.52, h * 0.42);
                            ctx.closePath();
                            ctx.fill();
                        }
                    }

                    // Gold pinstripes (left)
                    Item {
                        visible: skin.isWinamp
                        Layout.fillWidth: true
                        Layout.minimumWidth: 18
                        Layout.preferredHeight: 9
                        Rectangle { y: 1; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.85 }
                        Rectangle { y: 4; width: parent.width; height: 1; color: "#6E5D28"; opacity: 0.85 }
                        Rectangle { y: 7; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.65 }
                    }

                    Text {
                        text: skin.isWinamp ? "WINAMP" : "Plasma2000 Winamp"
                        font.family: skin.uiFont
                        font.pixelSize: skin.fs(10)
                        font.bold: true
                        font.letterSpacing: skin.isWinamp ? 1.5 : 0.2
                        color: skin.titleText
                    }

                    // Gold pinstripes (right)
                    Item {
                        visible: skin.isWinamp
                        Layout.fillWidth: true
                        Layout.minimumWidth: 18
                        Layout.preferredHeight: 9
                        Rectangle { y: 1; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.85 }
                        Rectangle { y: 4; width: parent.width; height: 1; color: "#6E5D28"; opacity: 0.85 }
                        Rectangle { y: 7; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.65 }
                    }

                    Item { visible: !skin.isWinamp; Layout.fillWidth: true }

                    // Active player badge: left-click brings Sidra/player to front; right-click cycles players
                    Item {
                        Layout.preferredWidth: Math.max(skin.sz(44), srcLbl.implicitWidth + 10)
                        Layout.preferredHeight: skin.sz(14)

                        WinBevel {
                            anchors.fill: parent
                            skin: deck.skin
                            metallicButton: true
                            style: srcMouse.pressed ? "sunken1" : "raised1"
                            fillColor: srcMouse.pressed ? skin.btnPressed : skin.btnFace
                        }
                        Text {
                            id: srcLbl
                            anchors.centerIn: parent
                            text: rootItem.playerShortName
                            font.family: skin.uiFont
                            font.pixelSize: skin.fs(8)
                            font.bold: true
                            color: skin.btnGlyph
                        }
                        MouseArea {
                            id: srcMouse
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(ev) {
                                if (ev.button === Qt.RightButton) {
                                    rootItem.cyclePlayer();
                                } else {
                                    rootItem.raiseOrLaunchPlayer();
                                }
                            }
                        }
                    }
                }
            }

            // 2. Main Console: Left (Clutterbar + LED Clock + 19-band Spectrum) | Right (Marquee + Telemetry + Vol + PL/ML/ART)
            RowLayout {
                Layout.fillWidth: true
                spacing: skin.sz(7)

                // LEFT LCD: Classic Winamp O-A-I-D-V Clutterbar + Ghost-LED Clock + PipeWire Spectrum
                WinBevel {
                    Layout.preferredWidth: skin.sz(142)
                    Layout.minimumWidth: skin.sz(126)
                    Layout.preferredHeight: skin.sz(74)
                    skin: deck.skin
                    style: "sunken2"
                    fillColor: skin.lcdBg

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: skin.sz(4)
                        spacing: skin.sz(3)

                        // Authentic Winamp vertical clutterbar (O A I D V)
                        Column {
                            visible: skin.isRetro
                            Layout.fillHeight: true
                            Layout.preferredWidth: skin.sz(8)
                            spacing: 0
                            Repeater {
                                model: ["O", "A", "I", "D", "V"]
                                delegate: Text {
                                    width: parent.width
                                    height: Math.floor(parent.height / 5)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: modelData
                                    font.family: skin.monoFont
                                    font.pixelSize: Math.max(7, skin.fs(7))
                                    font.bold: true
                                    color: modelData === "V" && rootItem.visMode !== "off" ? skin.lcdText : skin.lcdTextDim
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: skin.sz(3)

                            // Status LED + Ghost-backed Digital Clock (click toggles Elapsed / Remaining)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: skin.sz(3)

                                Text {
                                    text: rootItem.isPlaying ? "▶" : (rootItem.isPaused ? "❚❚" : "■")
                                    font.family: skin.monoFont
                                    font.pixelSize: skin.fs(10)
                                    color: rootItem.isPlaying ? skin.lcdText : (rootItem.isPaused ? skin.lcdAmber : "#CC3322")
                                }

                                Item { Layout.fillWidth: true }

                                Item {
                                    Layout.preferredWidth: clockTxt.implicitWidth
                                    Layout.preferredHeight: clockTxt.implicitHeight

                                    // Unlit dark phosphor ghost segments behind live digits
                                    Text {
                                        visible: skin.isRetro
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "88:88"
                                        font.family: skin.monoFont
                                        font.pixelSize: skin.fs(18)
                                        font.bold: true
                                        color: "#0C2A0C"
                                    }
                                    Text {
                                        id: clockTxt
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: rootItem.formattedTime
                                        font.family: skin.monoFont
                                        font.pixelSize: skin.fs(18)
                                        font.bold: true
                                        color: rootItem.hasPlayer ? skin.lcdText : skin.lcdTextDim
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: rootItem.showRemaining = !rootItem.showRemaining
                                    }
                                }
                            }

                            // 19-band live PipeWire Spectrum / Oscilloscope (click cycles Bars -> Osc -> Off)
                            SpectrumDisplay {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                skin: deck.skin
                                bands: rootItem.fftBands
                                peaks: rootItem.fftPeaks
                                wave: rootItem.fftWave
                                visMode: rootItem.visMode
                                isPlaying: rootItem.isPlaying
                                onModeClicked: rootItem.cycleVisMode()
                            }
                        }
                    }
                }

                // RIGHT CONSOLE: Scrolling Marquee + Bitrate/Stereo LCDs + Volume + PL / ML / ART
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: skin.sz(74)
                    spacing: skin.sz(5)

                    // Scrolling Winamp green-on-black track marquee
                    WinBevel {
                        id: marqueeBox
                        Layout.fillWidth: true
                        Layout.preferredHeight: skin.sz(22)
                        skin: deck.skin
                        style: "sunken1"
                        fillColor: skin.lcdBg

                        Item {
                            id: marqueeClip
                            anchors.fill: parent
                            anchors.leftMargin: 5
                            anchors.rightMargin: 5
                            clip: true

                            property real scrollOffset: 0
                            readonly property bool needsScroll: marqueeTxt.implicitWidth > marqueeClip.width + 4

                            Timer {
                                interval: 45
                                running: rootItem.isPlaying && marqueeClip.needsScroll && deck.visible
                                repeat: true
                                onTriggered: {
                                    marqueeClip.scrollOffset += 1.25;
                                    var cycle = marqueeTxt.implicitWidth + 36;
                                    if (marqueeClip.scrollOffset >= cycle) {
                                        marqueeClip.scrollOffset = 0;
                                    }
                                }
                            }

                            Text {
                                id: marqueeTxt
                                y: Math.round((parent.height - height) / 2)
                                x: marqueeClip.needsScroll ? -marqueeClip.scrollOffset : 0
                                text: rootItem.marqueeText
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(11)
                                font.bold: true
                                color: rootItem.hasPlayer ? skin.lcdText : skin.lcdTextDim
                                onTextChanged: marqueeClip.scrollOffset = 0
                            }

                            Text {
                                visible: marqueeClip.needsScroll
                                y: marqueeTxt.y
                                x: marqueeTxt.x + marqueeTxt.implicitWidth + 36
                                text: marqueeTxt.text
                                font.family: marqueeTxt.font.family
                                font.pixelSize: marqueeTxt.font.pixelSize
                                font.bold: true
                                color: marqueeTxt.color
                            }
                        }
                    }

                    // Classic Winamp kbps / kHz / STEREO telemetry strip
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: skin.sz(4)

                        WinBevel {
                            Layout.preferredWidth: skin.sz(30)
                            Layout.preferredHeight: skin.sz(16)
                            skin: deck.skin
                            style: "sunken1"
                            fillColor: skin.lcdBg
                            Text {
                                anchors.centerIn: parent
                                text: rootItem.isPlaying ? "256" : "---"
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(9)
                                font.bold: true
                                color: rootItem.isPlaying ? skin.lcdText : skin.lcdTextDim
                            }
                        }
                        Text { text: "kbps"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); color: skin.labelMuted }

                        WinBevel {
                            Layout.preferredWidth: skin.sz(22)
                            Layout.preferredHeight: skin.sz(16)
                            skin: deck.skin
                            style: "sunken1"
                            fillColor: skin.lcdBg
                            Text {
                                anchors.centerIn: parent
                                text: rootItem.isPlaying ? "44" : "--"
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(9)
                                font.bold: true
                                color: rootItem.isPlaying ? skin.lcdText : skin.lcdTextDim
                            }
                        }
                        Text { text: "kHz"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); color: skin.labelMuted }

                        Item { Layout.fillWidth: true }

                        Text { text: "MONO"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.lcdTextDim }
                        Text {
                            text: "STEREO"
                            font.family: skin.uiFont
                            font.pixelSize: skin.fs(8)
                            font.bold: true
                            color: rootItem.isPlaying ? skin.lcdText : skin.lcdTextDim
                        }
                    }

                    // Smooth Volume Slider + Iconic Winamp 2.95 PL / ML / ART toggle cluster
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: skin.sz(4)

                        Text { text: "VOL"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.labelMuted }

                        WinampSlider {
                            Layout.fillWidth: true
                            skin: deck.skin
                            sliderKind: "volume"
                            liveUpdate: true
                            value: rootItem.volumeLevel
                            enabledControl: rootItem.hasPlayer
                            onMoved: function(v) { rootItem.setVolume(v); }
                        }

                        // PL (Playlist / Queue)
                        Item {
                            Layout.preferredWidth: skin.sz(28)
                            Layout.preferredHeight: skin.sz(16)
                            WinBevel {
                                anchors.fill: parent; skin: deck.skin; metallicButton: true
                                style: (plMouse.pressed || deck.showPlaylistDrawer) ? "sunken1" : "raised1"
                                fillColor: (plMouse.pressed || deck.showPlaylistDrawer) ? skin.btnPressed : skin.btnFace
                            }
                            Row {
                                anchors.centerIn: parent; spacing: 2
                                Rectangle { width: 3; height: 4; anchors.verticalCenter: parent.verticalCenter; color: deck.showPlaylistDrawer ? skin.ledOn : skin.ledOff }
                                Text { text: "PL"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                            }
                            MouseArea {
                                id: plMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    deck.showPlaylistDrawer = !deck.showPlaylistDrawer;
                                    if (deck.showPlaylistDrawer) rootItem.refreshQueue();
                                }
                            }
                        }

                        // ML (Winamp 2.95 Media Library: Search + Album Grid + Recent/Pinned)
                        Item {
                            Layout.preferredWidth: skin.sz(30)
                            Layout.preferredHeight: skin.sz(16)
                            WinBevel {
                                anchors.fill: parent; skin: deck.skin; metallicButton: true
                                style: (mlMouse.pressed || deck.showMediaLibrary) ? "sunken1" : "raised1"
                                fillColor: (mlMouse.pressed || deck.showMediaLibrary) ? skin.btnPressed : skin.btnFace
                            }
                            Row {
                                anchors.centerIn: parent; spacing: 2
                                Rectangle { width: 3; height: 4; anchors.verticalCenter: parent.verticalCenter; color: deck.showMediaLibrary ? skin.ledOn : skin.ledOff }
                                Text { text: "ML"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                            }
                            MouseArea {
                                id: mlMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    deck.showMediaLibrary = !deck.showMediaLibrary;
                                    if (deck.showMediaLibrary) rootItem.loadRecentLibrary();
                                }
                            }
                        }

                        // ART (Now Playing Album Cover + Metadata)
                        Item {
                            Layout.preferredWidth: skin.sz(32)
                            Layout.preferredHeight: skin.sz(16)
                            WinBevel {
                                anchors.fill: parent; skin: deck.skin; metallicButton: true
                                style: (artMouse.pressed || deck.showArtDrawer) ? "sunken1" : "raised1"
                                fillColor: (artMouse.pressed || deck.showArtDrawer) ? skin.btnPressed : skin.btnFace
                            }
                            Row {
                                anchors.centerIn: parent; spacing: 2
                                Rectangle { width: 3; height: 4; anchors.verticalCenter: parent.verticalCenter; color: deck.showArtDrawer ? skin.ledOn : skin.ledOff }
                                Text { text: "ART"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                            }
                            MouseArea {
                                id: artMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: deck.showArtDrawer = !deck.showArtDrawer
                            }
                        }
                    }
                }
            }

            // 3. Full-Width Winamp Seek Bar
            WinampSlider {
                id: seekSlider
                Layout.fillWidth: true
                skin: deck.skin
                sliderKind: "seek"
                liveUpdate: false
                value: rootItem.trackLength > 0 ? Math.min(1.0, rootItem.trackPosition / rootItem.trackLength) : 0.0
                enabledControl: rootItem.canSeek && rootItem.trackLength > 0
                onMoved: function(ratio) { rootItem.seekToRatio(ratio); }
            }

            // 4. Classic Winamp Transport Row (|< ▶ || ■ >| ⏏   [SHUF] [REP])
            RowLayout {
                Layout.fillWidth: true
                spacing: skin.sz(3)

                TransportButton { skin: deck.skin; kind: "prev"; enabledControl: rootItem.hasPlayer && rootItem.canGoPrevious; onClicked: rootItem.previous() }
                TransportButton { skin: deck.skin; kind: "play"; activeGlow: rootItem.isPlaying; enabledControl: rootItem.hasPlayer; onClicked: rootItem.play() }
                TransportButton { skin: deck.skin; kind: "pause"; activeGlow: rootItem.isPaused; enabledControl: rootItem.hasPlayer; onClicked: rootItem.pause() }
                TransportButton { skin: deck.skin; kind: "stop"; enabledControl: rootItem.hasPlayer; onClicked: rootItem.stop() }
                TransportButton { skin: deck.skin; kind: "next"; enabledControl: rootItem.hasPlayer && rootItem.canGoNext; onClicked: rootItem.next() }

                Item { Layout.preferredWidth: skin.sz(4) }

                // Eject brings Sidra / player to front (or launches it)
                TransportButton { skin: deck.skin; kind: "eject"; enabledControl: true; onClicked: rootItem.raiseOrLaunchPlayer() }

                Item { Layout.fillWidth: true }

                // SHUFFLE LED button
                Item {
                    Layout.preferredWidth: skin.sz(48)
                    Layout.preferredHeight: skin.sz(18)
                    WinBevel {
                        anchors.fill: parent; skin: deck.skin; metallicButton: true
                        style: (shfMouse.pressed || rootItem.isShuffle) ? "sunken1" : "raised1"
                        fillColor: (shfMouse.pressed || rootItem.isShuffle) ? skin.btnPressed : skin.btnFace
                    }
                    Row {
                        anchors.centerIn: parent; spacing: 3
                        Rectangle { width: 4; height: 4; anchors.verticalCenter: parent.verticalCenter; color: rootItem.isShuffle ? skin.ledOn : skin.ledOff }
                        Text { text: "SHUF"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                    }
                    MouseArea { id: shfMouse; anchors.fill: parent; enabled: rootItem.hasPlayer; cursorShape: Qt.PointingHandCursor; onClicked: rootItem.toggleShuffle() }
                }

                // REPEAT LED button
                Item {
                    Layout.preferredWidth: skin.sz(44)
                    Layout.preferredHeight: skin.sz(18)
                    WinBevel {
                        anchors.fill: parent; skin: deck.skin; metallicButton: true
                        style: (repMouse.pressed || rootItem.repeatMode > 0) ? "sunken1" : "raised1"
                        fillColor: (repMouse.pressed || rootItem.repeatMode > 0) ? skin.btnPressed : skin.btnFace
                    }
                    Row {
                        anchors.centerIn: parent; spacing: 3
                        Rectangle {
                            width: 4; height: 4; anchors.verticalCenter: parent.verticalCenter
                            color: rootItem.repeatMode === 2 ? skin.lcdAmber : (rootItem.repeatMode === 1 ? skin.ledOn : skin.ledOff)
                        }
                        Text { text: rootItem.repeatMode === 2 ? "REP1" : "REP"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                    }
                    MouseArea { id: repMouse; anchors.fill: parent; enabled: rootItem.hasPlayer; cursorShape: Qt.PointingHandCursor; onClicked: rootItem.cycleRepeat() }
                }
            }

            // 5. Upgraded Now Playing Cover + Full Metadata Card (toggled by ART)
            WinBevel {
                visible: deck.showArtDrawer
                Layout.fillWidth: true
                Layout.preferredHeight: skin.sz(96)
                skin: deck.skin
                style: "sunken2"
                fillColor: skin.isWinamp ? "#12141C" : skin.lcdBg

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: skin.sz(6)
                    spacing: skin.sz(10)

                    WinBevel {
                        Layout.preferredWidth: skin.sz(82)
                        Layout.preferredHeight: skin.sz(82)
                        skin: deck.skin
                        style: "raised1"
                        fillColor: "#0B0C10"

                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: rootItem.artUrl || ""
                            fillMode: Image.PreserveAspectCrop
                            smooth: true; mipmap: true; asynchronous: true
                            visible: status === Image.Ready
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !rootItem.artUrl
                            text: "♫"
                            font.pixelSize: skin.fs(26)
                            color: skin.lcdTextDim
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: skin.sz(2)

                        Text {
                            Layout.fillWidth: true
                            text: rootItem.trackTitle || (rootItem.hasPlayer ? "Ready in " + rootItem.playerIdentity : "No active player")
                            font.family: skin.uiFont
                            font.pixelSize: skin.fs(12)
                            font.bold: true
                            color: "#FFFFFF"
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: rootItem.trackArtist || "—"
                            font.family: skin.uiFont
                            font.pixelSize: skin.fs(11)
                            font.bold: true
                            color: skin.lcdText
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: {
                                var p = [];
                                if (rootItem.trackAlbum) p.push(rootItem.trackAlbum);
                                if (rootItem.trackYear) p.push(rootItem.trackYear);
                                if (rootItem.trackGenre) p.push(rootItem.trackGenre);
                                return p.join(" · ");
                            }
                            visible: text.length > 0
                            font.family: skin.uiFont
                            font.pixelSize: skin.fs(9)
                            color: skin.labelText
                            elide: Text.ElideRight
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: {
                                    if (!rootItem.hasPlayer) return "Click ⏏ to launch Sidra";
                                    var st = rootItem.isPlaying ? "▶ Playing" : (rootItem.isPaused ? "❚❚ Paused" : "■ Stopped");
                                    var trk = rootItem.trackNumber > 0 ? (" · Track #" + rootItem.trackNumber) : "";
                                    return st + trk + " · " + rootItem.playerIdentity;
                                }
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(9)
                                color: skin.labelMuted
                                elide: Text.ElideRight
                            }

                            // Quick ★ Pin current track into Winamp Media Library (ML -> Recent / ★)
                            Item {
                                visible: rootItem.trackTitle.length > 0
                                readonly property bool pinned: rootItem.isCurrentTrackPinned
                                Layout.preferredWidth: pinBtnTxt.implicitWidth + 12
                                Layout.preferredHeight: skin.sz(16)
                                WinBevel {
                                    anchors.fill: parent
                                    skin: deck.skin
                                    metallicButton: true
                                    style: (pinMouse.pressed || parent.pinned) ? "sunken1" : "raised1"
                                    fillColor: (pinMouse.pressed || parent.pinned) ? skin.btnPressed : skin.btnFace
                                }
                                Text {
                                    id: pinBtnTxt
                                    anchors.centerIn: parent
                                    text: parent.pinned ? "★ Pinned" : "☆ Pin"
                                    font.family: skin.uiFont
                                    font.pixelSize: skin.fs(8)
                                    font.bold: true
                                    color: parent.pinned ? "#FFE066" : skin.btnGlyph
                                }
                                MouseArea {
                                    id: pinMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: rootItem.togglePinSong({
                                        title: rootItem.trackTitle,
                                        artist: rootItem.trackArtist,
                                        album: rootItem.trackAlbum,
                                        year: rootItem.trackYear,
                                        genre: rootItem.trackGenre,
                                        artUrl: rootItem.artUrl,
                                        appleUrl: rootItem.trackAppleUrl,
                                        lengthText: rootItem.formatUs(rootItem.trackLength)
                                    })
                                }
                            }
                        }
                    }
                }
            }

            // 6. Iconic Winamp 2.x Playlist Editor / Live Queue (toggled by PL, stretches with widget height!)
            ColumnLayout {
                visible: deck.showPlaylistDrawer
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: skin.sz(3)

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: skin.sz(16)
                    radius: skin.radius
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: skin.titleStart }
                        GradientStop { position: 0.5; color: skin.isWinamp ? "#2D3C63" : skin.titleEnd }
                        GradientStop { position: 1.0; color: skin.isWinamp ? skin.titleStart : skin.titleEnd }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 4
                        spacing: 6

                        Item {
                            visible: skin.isWinamp
                            Layout.fillWidth: true; Layout.preferredHeight: 7
                            Rectangle { y: 1; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.7 }
                            Rectangle { y: 5; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.5 }
                        }

                        Text {
                            text: "WINAMP PLAYLIST"
                            font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true
                            font.letterSpacing: 1.0; color: skin.titleText
                        }

                        Item {
                            visible: skin.isWinamp
                            Layout.fillWidth: true; Layout.preferredHeight: 7
                            Rectangle { y: 1; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.7 }
                            Rectangle { y: 5; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.5 }
                        }

                        Item { visible: !skin.isWinamp; Layout.fillWidth: true }

                        Text {
                            text: rootItem.queueLoading ? "…" : "↻"
                            font.family: skin.uiFont; font.pixelSize: skin.fs(10); font.bold: true; color: skin.titleText
                            MouseArea {
                                anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor
                                onClicked: rootItem.refreshQueue()
                            }
                        }
                    }
                }

                WinBevel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: skin.sz(72)
                    Layout.preferredHeight: deck.playlistUserHeight
                    skin: deck.skin
                    style: "sunken2"
                    fillColor: skin.lcdBg

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        visible: deck.filteredQueue.length === 0
                        text: {
                            if (rootItem.queueTracks.length)
                                return "No queued tracks match \"" + deck.queueFilter + "\"";
                            const source = rootItem.player;
                            if (!source) return "Open a music player to see its playlist.";
                            if (rootItem.queueLoading) return "Loading playlist…";
                            if (rootItem.queueSupported)
                                return "Play an album or playlist in " + rootItem.playerIdentity + ".";
                            if (source.hasTrackList)
                                return "Couldn’t load the playlist from " + rootItem.playerIdentity + ". Click refresh to retry.";
                            return rootItem.playerIdentity + " doesn’t share a playlist."
                                + (rootItem.canCyclePlayer ? " Right-click " + rootItem.playerShortName + " to switch players." : "");
                        }
                        font.family: skin.monoFont
                        font.pixelSize: skin.fs(10)
                        color: skin.lcdTextDim
                    }

                    ListView {
                        id: queueList
                        anchors.fill: parent
                        anchors.margins: 3
                        clip: true
                        model: deck.filteredQueue
                        boundsBehavior: Flickable.StopAtBounds
                        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                            id: queueVBar
                            policy: QQC2.ScrollBar.AsNeeded
                        }

                        onModelChanged: {
                            for (var i = 0; i < count; i++) {
                                if (model[i] && model[i].isCurrent) {
                                    positionViewAtIndex(i, ListView.Contain);
                                    break;
                                }
                            }
                        }

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCur: modelData.isCurrent === true
                            width: queueList.width - (queueVBar.visible ? queueVBar.width : 0)
                            height: skin.sz(19)
                            color: isCur
                                ? (skin.isRetro ? "#0000C6" : skin.titleStart)
                                : (rowMouse.containsMouse ? "#122612" : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 5
                                anchors.rightMargin: 6
                                spacing: 5

                                Text {
                                    text: (isCur ? "▶ " : "") + modelData.index + ". " + (modelData.artist ? (modelData.artist + " - ") : "") + modelData.title
                                    font.family: skin.monoFont
                                    font.pixelSize: skin.fs(10)
                                    font.bold: isCur
                                    color: isCur ? "#FFFFFF" : skin.lcdText
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: modelData.lengthText || ""
                                    font.family: skin.monoFont
                                    font.pixelSize: skin.fs(10)
                                    font.bold: isCur
                                    color: isCur ? "#FFFFFF" : skin.lcdAccent
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onDoubleClicked: rootItem.jumpToTrack(modelData.id)
                            }
                        }
                    }
                }

                // Playlist footer: track count + inline quick filter box
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    WinBevel {
                        Layout.preferredWidth: countTxt.implicitWidth + 10
                        Layout.preferredHeight: skin.sz(18)
                        skin: deck.skin
                        style: "sunken1"
                        fillColor: skin.lcdBg
                        Text {
                            id: countTxt
                            anchors.centerIn: parent
                            text: (rootItem.queueTracks || []).length + " tracks · " + rootItem.queueTotalText
                            font.family: skin.monoFont
                            font.pixelSize: skin.fs(9)
                            color: skin.lcdText
                        }
                    }

                    WinBevel {
                        Layout.fillWidth: true
                        Layout.preferredHeight: skin.sz(18)
                        skin: deck.skin
                        style: "sunken1"
                        fillColor: skin.lcdBg

                        TextInput {
                            id: qFilterInput
                            anchors.fill: parent
                            anchors.leftMargin: 5
                            anchors.rightMargin: 5
                            verticalAlignment: TextInput.AlignVCenter
                            color: skin.lcdText
                            font.family: skin.monoFont
                            font.pixelSize: skin.fs(9)
                            clip: true
                            onTextChanged: deck.queueFilter = text

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Filter queue... (double-click to jump)"
                                font.family: qFilterInput.font.family
                                font.pixelSize: qFilterInput.font.pixelSize
                                color: skin.lcdTextDim
                                visible: qFilterInput.text.length === 0
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                // Winamp ridged drag-splitter bar to resize Playlist height directly
                Item {
                    visible: deck.showMediaLibrary
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6

                    Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -1; width: parent.width; height: 1; color: skin.bevelShadow }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 1; width: parent.width; height: 1; color: skin.bevelHi }
                    Row {
                        anchors.centerIn: parent
                        spacing: 3
                        Repeater {
                            model: 5
                            Rectangle { width: 2; height: 2; color: plDrag.containsMouse || plDrag.pressed ? skin.lcdText : skin.labelMuted }
                        }
                    }

                    MouseArea {
                        id: plDrag
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.SizeVerCursor
                        property real startY: 0
                        property int startPl: 150
                        property int startMl: 214
                        onPressed: function(ev) {
                            startY = mapToGlobal(ev.x, ev.y).y;
                            startPl = deck.playlistUserHeight;
                            startMl = deck.mlUserHeight;
                        }
                        onPositionChanged: function(ev) {
                            if (!pressed) return;
                            var dy = Math.round(mapToGlobal(ev.x, ev.y).y - startY);
                            var nextPl = Math.max(72, Math.min(360, startPl + dy));
                            var nextMl = Math.max(120, Math.min(420, startMl - dy));
                            deck.playlistUserHeight = nextPl;
                            deck.mlUserHeight = nextMl;
                        }
                    }
                }
            }

            // 7. Winamp 2.95 Media Library Drawer (toggled by ML, stretches with widget height!)
            MediaLibraryPanel {
                visible: deck.showMediaLibrary
                Layout.fillWidth: true
                Layout.fillHeight: true
                rootItem: deck.rootItem
                skin: deck.skin
                preferredViewportHeight: deck.mlUserHeight
            }
        }
    }
}
