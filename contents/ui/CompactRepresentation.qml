import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid

// Classic Winamp "WindowShade" mini-bar for the KDE Plasma taskbar!
Item {
    id: shade

    required property var rootItem
    required property var skin

    Layout.fillHeight: true
    Layout.minimumWidth: shadeRow.implicitWidth + 8
    Layout.preferredWidth: shadeRow.implicitWidth + 8
    Layout.maximumWidth: shadeRow.implicitWidth + 8

    WinBevel {
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        skin: shade.skin
        style: rootItem.expanded ? "sunken1" : "raised1"
        fillColor: skin.chassis
    }

    RowLayout {
        id: shadeRow
        anchors.centerIn: parent
        spacing: 3

        // Mini transport controls right in the taskbar
        TransportButton {
            skin: shade.skin
            kind: "prev"
            implicitWidth: 18
            implicitHeight: 18
            enabledControl: rootItem.hasPlayer && rootItem.canGoPrevious
            onClicked: rootItem.previous()
        }
        TransportButton {
            skin: shade.skin
            kind: rootItem.isPlaying ? "pause" : "play"
            activeGlow: rootItem.isPlaying
            implicitWidth: 18
            implicitHeight: 18
            enabledControl: rootItem.hasPlayer
            onClicked: rootItem.playPause()
        }
        TransportButton {
            skin: shade.skin
            kind: "next"
            implicitWidth: 18
            implicitHeight: 18
            enabledControl: rootItem.hasPlayer && rootItem.canGoNext
            onClicked: rootItem.next()
        }

        // Sunken green-on-black LCD mini strip (click opens full Winamp deck popup)
        WinBevel {
            Layout.preferredWidth: Math.min(180, Math.max(96, miniLcdTxt.implicitWidth + 12))
            Layout.preferredHeight: 18
            skin: shade.skin
            style: "sunken1"
            fillColor: skin.lcdBg

            Text {
                id: miniLcdTxt
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 5
                anchors.rightMargin: 5
                elide: Text.ElideRight
                text: rootItem.hasPlayer
                    ? (rootItem.trackTitle
                        ? (rootItem.formattedTime + " " + rootItem.trackTitle)
                        : (rootItem.playerShortName + " Ready"))
                    : "WINAMP"
                font.family: skin.monoFont
                font.pixelSize: 10
                font.bold: true
                color: rootItem.hasPlayer ? skin.lcdText : skin.lcdTextDim
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: rootItem.expanded = !rootItem.expanded
            }
        }
    }
}
