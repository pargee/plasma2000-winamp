import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Authentic Winamp 2.95 Media Library (ML) drawer:
// - Apple Music catalog search (Albums Grid + Songs metadata table)
// - Click any album -> full Album Tracklist drill-down + Play in Sidra (OpenUri)
// - Auto-logged Recent & Pinned personal library
ColumnLayout {
    id: ml

    required property var rootItem
    required property var skin
    property int preferredViewportHeight: skin.sz(214)

    // "albums" | "songs" | "recent"
    property string activeTab: "albums"
    property bool recentAlbumsView: true
    property bool inAlbumDetail: false

    // Filter one cached result instead of starting a helper per keystroke.
    function filterRecent(items, limit) {
        const query = searchInput.text.trim().toLowerCase();
        if (!query) return items.slice(0, limit);
        return items.filter(item => [item.title, item.artist, item.album, item.genre]
            .some(value => value && value.toLowerCase().includes(query))).slice(0, limit);
    }

    spacing: skin.sz(4)

    // 1. Gold-pinstriped WINAMP MEDIA LIBRARY header bar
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
            anchors.rightMargin: 6
            spacing: 6

            Item {
                visible: skin.isWinamp
                Layout.fillWidth: true
                Layout.preferredHeight: 7
                Rectangle { y: 1; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.7 }
                Rectangle { y: 5; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.5 }
            }

            Text {
                text: "WINAMP MEDIA LIBRARY"
                font.family: skin.uiFont
                font.pixelSize: skin.fs(8)
                font.bold: true
                font.letterSpacing: 1.0
                color: skin.titleText
            }

            Item {
                visible: skin.isWinamp
                Layout.fillWidth: true
                Layout.preferredHeight: 7
                Rectangle { y: 1; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.7 }
                Rectangle { y: 5; width: parent.width; height: 1; color: "#C9AE5D"; opacity: 0.5 }
            }

            Item { visible: !skin.isWinamp; Layout.fillWidth: true }
        }
    }

    // 2. Classic Winamp Search Bar + Tab Buttons
    RowLayout {
        Layout.fillWidth: true
        spacing: skin.sz(4)

        WinBevel {
            Layout.fillWidth: true
            Layout.preferredHeight: skin.sz(22)
            skin: ml.skin
            style: "sunken1"
            fillColor: skin.lcdBg

            TextInput {
                id: searchInput
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: clearBtn.visible ? 18 : 6
                verticalAlignment: TextInput.AlignVCenter
                color: skin.lcdText
                selectionColor: "#0000C6"
                selectedTextColor: "#FFFFFF"
                font.family: skin.monoFont
                font.pixelSize: skin.fs(10)
                clip: true

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    text: ml.activeTab === "recent" ? "Filter recent & pinned..." : "Search Apple Music albums & songs..."
                    font.family: searchInput.font.family
                    font.pixelSize: searchInput.font.pixelSize
                    color: skin.lcdTextDim
                    visible: searchInput.text.length === 0
                    elide: Text.ElideRight
                }

                onAccepted: {
                    ml.inAlbumDetail = false;
                    if (ml.activeTab === "recent") rootItem.loadRecentLibrary();
                    else rootItem.searchCatalog(text);
                }
            }

            // Tiny inline clear button
            Text {
                id: clearBtn
                visible: searchInput.text.length > 0
                anchors.right: parent.right
                anchors.rightMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                text: "×"
                font.family: skin.uiFont
                font.pixelSize: skin.fs(12)
                font.bold: true
                color: skin.labelMuted
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -3
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        searchInput.text = "";
                    }
                }
            }
        }

        // Metallic Search / Go button
        Item {
            Layout.preferredWidth: skin.sz(42)
            Layout.preferredHeight: skin.sz(22)

            WinBevel {
                anchors.fill: parent
                skin: ml.skin
                metallicButton: true
                style: goMouse.pressed ? "sunken1" : "raised1"
                fillColor: goMouse.pressed ? skin.btnPressed : skin.btnFace
            }
            Text {
                anchors.centerIn: parent
                text: rootItem.mlLoading ? "…" : "Search"
                font.family: skin.uiFont
                font.pixelSize: skin.fs(9)
                font.bold: true
                color: skin.btnGlyph
            }
            MouseArea {
                id: goMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ml.inAlbumDetail = false;
                    if (ml.activeTab === "recent") {
                        ml.activeTab = "albums";
                    }
                    rootItem.searchCatalog(searchInput.text);
                }
            }
        }
    }

    // 3. Winamp 2.95 Library View Tabs (Albums | Songs | Recent)
    RowLayout {
        Layout.fillWidth: true
        spacing: skin.sz(3)

        Repeater {
            model: [
                { id: "albums", label: "Albums (" + (rootItem.searchAlbums || []).length + ")" },
                { id: "songs",  label: "Songs (" + (rootItem.searchSongs || []).length + ")" },
                { id: "recent", label: "Recent / ★" }
            ]
            delegate: Item {
                required property var modelData
                readonly property bool isSel: ml.activeTab === modelData.id
                Layout.preferredWidth: tabTxt.implicitWidth + 14
                Layout.preferredHeight: skin.sz(18)

                WinBevel {
                    anchors.fill: parent
                    skin: ml.skin
                    metallicButton: true
                    style: isSel ? "sunken1" : "raised1"
                    fillColor: isSel ? skin.btnPressed : skin.btnFace
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 3
                    Rectangle {
                        width: 4; height: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: isSel ? skin.ledOn : skin.ledOff
                    }
                    Text {
                        id: tabTxt
                        text: modelData.label
                        font.family: skin.uiFont
                        font.pixelSize: skin.fs(8)
                        font.bold: isSel
                        color: skin.btnGlyph
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ml.activeTab = modelData.id;
                        ml.inAlbumDetail = false;
                        if (modelData.id === "recent") {
                            rootItem.loadRecentLibrary();
                        }
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        // Recent sub-toggle (Grid vs List)
        Item {
            visible: ml.activeTab === "recent" && !ml.inAlbumDetail
            Layout.preferredWidth: subTxt.implicitWidth + 10
            Layout.preferredHeight: skin.sz(18)

            WinBevel {
                anchors.fill: parent
                skin: ml.skin
                metallicButton: true
                style: subMouse.pressed ? "sunken1" : "raised1"
                fillColor: skin.btnFace
            }
            Text {
                id: subTxt
                anchors.centerIn: parent
                text: ml.recentAlbumsView ? "Grid" : "List"
                font.family: skin.uiFont
                font.pixelSize: skin.fs(8)
                font.bold: true
                color: skin.btnGlyph
            }
            MouseArea {
                id: subMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ml.recentAlbumsView = !ml.recentAlbumsView
            }
        }
    }

    // 4. Main Sunken Media Library Viewport (stretches smoothly when widget is resized!)
    WinBevel {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: skin.sz(120)
        Layout.preferredHeight: ml.preferredViewportHeight
        skin: ml.skin
        style: "sunken2"
        fillColor: skin.lcdBg

        // --- VIEW A: Album Detail Drill-Down (tracks + Play Album + Pin) ---
        ColumnLayout {
            visible: ml.inAlbumDetail
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 7

                // Back button
                Item {
                    Layout.preferredWidth: skin.sz(38)
                    Layout.preferredHeight: skin.sz(18)
                    Layout.alignment: Qt.AlignTop
                    WinBevel { anchors.fill: parent; skin: ml.skin; metallicButton: true; style: "raised1"; fillColor: skin.btnFace }
                    Text { anchors.centerIn: parent; text: "← Back"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ml.inAlbumDetail = false }
                }

                // Cover thumbnail
                WinBevel {
                    Layout.preferredWidth: skin.sz(54)
                    Layout.preferredHeight: skin.sz(54)
                    skin: ml.skin
                    style: "raised1"
                    fillColor: "#0B0C10"
                    Image {
                        anchors.fill: parent
                        anchors.margins: 1
                        source: (rootItem.selectedAlbum && rootItem.selectedAlbum.artUrl) ? rootItem.selectedAlbum.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        smooth: true; mipmap: true; asynchronous: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: (rootItem.selectedAlbum && rootItem.selectedAlbum.album) ? rootItem.selectedAlbum.album : "Loading album..."
                        font.family: skin.uiFont
                        font.pixelSize: skin.fs(11)
                        font.bold: true
                        color: "#FFFFFF"
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: (rootItem.selectedAlbum && rootItem.selectedAlbum.artist) ? rootItem.selectedAlbum.artist : ""
                        font.family: skin.uiFont
                        font.pixelSize: skin.fs(10)
                        color: skin.lcdText
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: {
                            var a = rootItem.selectedAlbum || {};
                            var p = [];
                            if (a.year) p.push(a.year);
                            if (a.genre) p.push(a.genre);
                            if (a.trackCount) p.push(a.trackCount + " tracks");
                            return p.join(" · ");
                        }
                        font.family: skin.monoFont
                        font.pixelSize: skin.fs(9)
                        color: skin.labelMuted
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        spacing: 4
                        Item {
                            Layout.preferredWidth: skin.sz(66)
                            Layout.preferredHeight: skin.sz(16)
                            WinBevel { anchors.fill: parent; skin: ml.skin; metallicButton: true; style: "raised1"; fillColor: skin.btnFace }
                            Text { anchors.centerIn: parent; text: "▶ Play Album"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.btnGlyph }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (rootItem.selectedAlbum && rootItem.selectedAlbum.appleUrl) {
                                        rootItem.openAppleUrl(rootItem.selectedAlbum.appleUrl);
                                    }
                                }
                            }
                        }
                        Item {
                            readonly property bool pinned: rootItem.isAlbumPinned(rootItem.selectedAlbum)
                            Layout.preferredWidth: albPinTxt.implicitWidth + 12
                            Layout.preferredHeight: skin.sz(16)
                            WinBevel {
                                anchors.fill: parent
                                skin: ml.skin
                                metallicButton: true
                                style: (albPinMouse.pressed || parent.pinned) ? "sunken1" : "raised1"
                                fillColor: (albPinMouse.pressed || parent.pinned) ? skin.btnPressed : skin.btnFace
                            }
                            Text {
                                id: albPinTxt
                                anchors.centerIn: parent
                                text: parent.pinned ? "★ Pinned" : "☆ Pin"
                                font.family: skin.uiFont
                                font.pixelSize: skin.fs(8)
                                font.bold: true
                                color: parent.pinned ? "#FFE066" : skin.btnGlyph
                            }
                            MouseArea {
                                id: albPinMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (rootItem.selectedAlbum) {
                                        rootItem.togglePinAlbum(rootItem.selectedAlbum);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Album tracks list
            ListView {
                id: albTrackList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: rootItem.selectedAlbumTracks || []
                boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: albVBar; policy: QQC2.ScrollBar.AsNeeded }

                delegate: Rectangle {
                    required property var modelData
                    width: albTrackList.width - (albVBar.visible ? albVBar.width : 0)
                    height: skin.sz(18)
                    color: atMouse.containsMouse ? "#0000C6" : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 5
                        anchors.rightMargin: 6
                        spacing: 5
                        Text {
                            text: modelData.trackNumber + ". " + modelData.title
                            font.family: skin.monoFont
                            font.pixelSize: skin.fs(10)
                            color: atMouse.containsMouse ? "#FFFFFF" : skin.lcdText
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: modelData.lengthText || ""
                            font.family: skin.monoFont
                            font.pixelSize: skin.fs(9)
                            color: atMouse.containsMouse ? "#FFFFFF" : skin.lcdAccent
                        }
                    }

                    MouseArea {
                        id: atMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onDoubleClicked: rootItem.openAppleUrl(modelData.appleUrl)
                    }
                }
            }
        }

        // --- VIEW B: Album Cover Grid (Search Albums OR Recent Albums) ---
        Item {
            visible: !ml.inAlbumDetail && (ml.activeTab === "albums" || (ml.activeTab === "recent" && ml.recentAlbumsView))
            anchors.fill: parent
            anchors.margins: 3

            readonly property var albumList: ml.activeTab === "albums"
                ? (rootItem.searchAlbums || [])
                : ml.filterRecent(rootItem.recentAlbums || [], 60)

            Text {
                anchors.centerIn: parent
                width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                visible: parent.albumList.length === 0
                text: rootItem.mlLoading
                    ? "Searching Apple Music..."
                    : (ml.activeTab === "albums"
                        ? "Type an artist or album above and hit Search\n(double-click any album to play in Sidra)"
                        : "Play tracks in Sidra or ★ Pin albums to build your Winamp Album Grid")
                font.family: skin.monoFont
                font.pixelSize: skin.fs(10)
                color: skin.lcdTextDim
            }

            GridView {
                id: albumGrid
                anchors.fill: parent
                clip: true
                model: parent.albumList
                cellWidth: Math.floor(width / 3)
                cellHeight: Math.round(cellWidth * 1.24)
                boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AsNeeded }

                delegate: Item {
                    required property var modelData
                    width: albumGrid.cellWidth
                    height: albumGrid.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        color: tileMouse.containsMouse ? "#0000A8" : "#0A0C10"
                        border.width: 1
                        border.color: tileMouse.containsMouse ? skin.lcdText : "#222634"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 4
                            spacing: 2

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Image {
                                    anchors.fill: parent
                                    source: modelData.artUrl || ""
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true; mipmap: true; asynchronous: true
                                }

                                // Pinned star badge
                                Text {
                                    visible: modelData.pinned === true
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 2
                                    text: "★"
                                    font.pixelSize: skin.fs(10)
                                    color: "#FFD23F"
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.album || ""
                                font.family: skin.uiFont
                                font.pixelSize: skin.fs(9)
                                font.bold: true
                                color: tileMouse.containsMouse ? "#FFFFFF" : skin.lcdText
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: (modelData.artist || "") + (modelData.year ? (" · " + modelData.year) : "")
                                font.family: skin.uiFont
                                font.pixelSize: skin.fs(8)
                                color: tileMouse.containsMouse ? "#DCE8FF" : skin.labelMuted
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.id) {
                                    ml.inAlbumDetail = true;
                                    rootItem.inspectAlbum(modelData);
                                } else if (modelData.appleUrl) {
                                    rootItem.openAppleUrl(modelData.appleUrl);
                                }
                            }
                            onDoubleClicked: {
                                if (modelData.appleUrl) {
                                    rootItem.openAppleUrl(modelData.appleUrl);
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- VIEW C: Winamp 2.95 Songs Metadata Table (Search Songs OR Recent Songs) ---
        ColumnLayout {
            visible: !ml.inAlbumDetail && (ml.activeTab === "songs" || (ml.activeTab === "recent" && !ml.recentAlbumsView))
            anchors.fill: parent
            anchors.margins: 2
            spacing: 0

            readonly property var songList: ml.activeTab === "songs"
                ? (rootItem.searchSongs || [])
                : ml.filterRecent(rootItem.recentSongs || [], 100)

            // Classic Winamp 2.95 metallic column header strip
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: skin.sz(16)
                color: skin.chassisAlt
                border.width: 1
                border.color: skin.bevelShadow

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 5
                    anchors.rightMargin: 6
                    spacing: 4
                    Text { text: "Artist - Title"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.labelText; Layout.fillWidth: true }
                    Text { text: "Album"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.labelMuted; Layout.preferredWidth: skin.sz(88); elide: Text.ElideRight }
                    Text { text: "Year"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.labelMuted; Layout.preferredWidth: skin.sz(30) }
                    Text { text: "Time"; font.family: skin.uiFont; font.pixelSize: skin.fs(8); font.bold: true; color: skin.labelMuted; Layout.preferredWidth: skin.sz(32); horizontalAlignment: Text.AlignRight }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 20
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    visible: parent.parent.songList.length === 0
                    text: rootItem.mlLoading
                        ? "Searching Apple Music..."
                        : (ml.activeTab === "songs"
                            ? "Search any artist, song, or album above\n(double-click a song to play immediately in Sidra)"
                            : "No recent tracks yet — start playing in Sidra!")
                    font.family: skin.monoFont
                    font.pixelSize: skin.fs(10)
                    color: skin.lcdTextDim
                }

                ListView {
                    id: songTable
                    anchors.fill: parent
                    anchors.margins: 2
                    clip: true
                    model: parent.parent.songList
                    boundsBehavior: Flickable.StopAtBounds
                    QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: songVBar; policy: QQC2.ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        required property var modelData
                        width: songTable.width - (songVBar.visible ? songVBar.width : 0)
                        height: skin.sz(19)
                        color: sMouse.containsMouse ? "#0000C6" : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 4
                            anchors.rightMargin: 5
                            spacing: 4

                            // Quick star pin toggle
                            Text {
                                text: modelData.pinned ? "★" : "☆"
                                font.pixelSize: skin.fs(10)
                                color: modelData.pinned ? "#FFD23F" : (sMouse.containsMouse ? "#FFFFFF" : skin.lcdTextDim)
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -2
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: rootItem.togglePinSong(modelData)
                                }
                            }

                            Text {
                                text: (modelData.artist ? (modelData.artist + " - ") : "") + (modelData.title || "")
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(9)
                                color: sMouse.containsMouse ? "#FFFFFF" : skin.lcdText
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: modelData.album || ""
                                font.family: skin.uiFont
                                font.pixelSize: skin.fs(9)
                                color: sMouse.containsMouse ? "#DCE8FF" : skin.labelMuted
                                elide: Text.ElideRight
                                Layout.preferredWidth: skin.sz(88)
                            }

                            Text {
                                text: modelData.year || ""
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(9)
                                color: sMouse.containsMouse ? "#DCE8FF" : skin.labelMuted
                                Layout.preferredWidth: skin.sz(30)
                            }

                            Text {
                                text: modelData.lengthText || ""
                                font.family: skin.monoFont
                                font.pixelSize: skin.fs(9)
                                color: sMouse.containsMouse ? "#FFFFFF" : skin.lcdAccent
                                Layout.preferredWidth: skin.sz(32)
                                horizontalAlignment: Text.AlignRight
                            }
                        }

                        MouseArea {
                            id: sMouse
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onDoubleClicked: rootItem.openAppleUrl(modelData.appleUrl)
                        }
                    }
                }
            }
        }
    }

    // 5. Status footer
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
            text: ml.inAlbumDetail
                ? "Double-click track to play in Sidra"
                : (ml.activeTab === "albums"
                    ? "Click album for tracks · Double-click to play"
                    : "Double-click song to play in Sidra · ☆ to pin")
            font.family: skin.uiFont
            font.pixelSize: skin.fs(9)
            color: skin.labelMuted
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }
}
