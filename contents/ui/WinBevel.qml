import QtQuick

Item {
    id: box

    required property var skin
    // "raised2" | "sunken2" | "raised1" | "sunken1"
    property string style: "raised2"
    property color fillColor: skin.chassis
    property bool metallicButton: false

    readonly property color hi: metallicButton ? skin.btnBevelHi : skin.bevelHi
    readonly property color sh: metallicButton ? skin.btnBevelShadow : skin.bevelShadow
    readonly property bool isSunken: style === "sunken2" || style === "sunken1"
    readonly property bool isDouble: style === "raised2" || style === "sunken2"

    Rectangle {
        anchors.fill: parent
        color: box.fillColor
        radius: box.skin.radius
        border.width: box.skin.isRetro ? 0 : 1
        border.color: box.skin.isRetro ? "transparent" : Qt.rgba(box.skin.bevelShadow.r, box.skin.bevelShadow.g, box.skin.bevelShadow.b, 0.35)
    }

    // Outer 1px bevel
    Rectangle {
        visible: box.skin.isRetro
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        height: 1
        color: box.isSunken ? box.sh : (box.isDouble ? box.skin.bevelLight : box.hi)
    }
    Rectangle {
        visible: box.skin.isRetro
        anchors.top: parent.top; anchors.left: parent.left; anchors.bottom: parent.bottom
        width: 1
        color: box.isSunken ? box.sh : (box.isDouble ? box.skin.bevelLight : box.hi)
    }
    Rectangle {
        visible: box.skin.isRetro
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
        height: 1
        color: box.isSunken ? box.hi : (box.isDouble ? box.skin.bevelDark : box.sh)
    }
    Rectangle {
        visible: box.skin.isRetro
        anchors.top: parent.top; anchors.right: parent.right; anchors.bottom: parent.bottom
        width: 1
        color: box.isSunken ? box.hi : (box.isDouble ? box.skin.bevelDark : box.sh)
    }

    // Inner 2nd pixel for raised2/sunken2
    Rectangle {
        visible: box.skin.isRetro && box.isDouble
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        anchors.margins: 1
        height: 1
        color: box.isSunken ? box.skin.bevelDark : box.hi
    }
    Rectangle {
        visible: box.skin.isRetro && box.isDouble
        anchors.top: parent.top; anchors.left: parent.left; anchors.bottom: parent.bottom
        anchors.margins: 1
        width: 1
        color: box.isSunken ? box.skin.bevelDark : box.hi
    }
    Rectangle {
        visible: box.skin.isRetro && box.isDouble
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
        anchors.margins: 1
        height: 1
        color: box.isSunken ? box.skin.bevelLight : box.sh
    }
    Rectangle {
        visible: box.skin.isRetro && box.isDouble
        anchors.top: parent.top; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.margins: 1
        width: 1
        color: box.isSunken ? box.skin.bevelLight : box.sh
    }
}
