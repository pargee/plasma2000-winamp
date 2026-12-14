import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    id: skin

    // "winamp" (Classic 2.x Base Skin) | "plasma2000" (Win2000 Putty Chrome) | "system"
    property string mode: "winamp"
    property int fontScalePct: 115

    readonly property bool isWinamp: mode === "winamp"
    readonly property bool isClassic2k: mode === "plasma2000"
    readonly property bool isRetro: mode !== "system"
    readonly property real scale: Math.max(0.85, Math.min(1.5, fontScalePct / 100.0))

    function fs(px) {
        return Math.max(8, Math.round(px * scale));
    }
    function sz(px) {
        return Math.max(1, Math.round(px * scale));
    }

    // Chassis / face colors
    readonly property color chassis: isWinamp ? "#282B38" : (isClassic2k ? "#D4D0C8" : Kirigami.Theme.backgroundColor)
    readonly property color chassisAlt: isWinamp ? "#343849" : (isClassic2k ? "#DCD8D0" : Kirigami.Theme.alternateBackgroundColor)
    readonly property color btnFace: isWinamp ? "#9BA2B4" : (isClassic2k ? "#D4D0C8" : Kirigami.Theme.backgroundColor)
    readonly property color btnHover: isWinamp ? "#AEB5C7" : (isClassic2k ? "#E2DFD8" : Kirigami.Theme.hoverColor)
    readonly property color btnPressed: isWinamp ? "#757B8C" : (isClassic2k ? "#C2BEB6" : Qt.darker(Kirigami.Theme.backgroundColor, 1.15))

    // Bevel colors
    readonly property color bevelHi: isWinamp ? "#565C73" : (isClassic2k ? "#FFFFFF" : Qt.lighter(Kirigami.Theme.backgroundColor, 1.25))
    readonly property color bevelLight: isWinamp ? "#3F4459" : (isClassic2k ? "#ECE9E2" : Qt.lighter(Kirigami.Theme.backgroundColor, 1.12))
    readonly property color bevelShadow: isWinamp ? "#181A24" : (isClassic2k ? "#808080" : Qt.darker(Kirigami.Theme.backgroundColor, 1.35))
    readonly property color bevelDark: isWinamp ? "#0C0D12" : (isClassic2k ? "#404040" : Qt.darker(Kirigami.Theme.backgroundColor, 1.7))

    // Button-specific bevels (brighter metallic silver in Winamp mode)
    readonly property color btnBevelHi: isWinamp ? "#DCE0EB" : bevelHi
    readonly property color btnBevelShadow: isWinamp ? "#4A4F60" : bevelShadow
    readonly property color btnGlyph: isWinamp ? "#181B24" : (isClassic2k ? "#000000" : Kirigami.Theme.textColor)

    // Titlebar
    readonly property color titleStart: isWinamp ? "#1A2340" : (isClassic2k ? "#0A246A" : Kirigami.Theme.highlightColor)
    readonly property color titleEnd: isWinamp ? "#3E517C" : (isClassic2k ? "#A6CAF0" : Qt.lighter(Kirigami.Theme.highlightColor, 1.25))
    readonly property color titleAccent: isWinamp ? "#C9AE5D" : (isClassic2k ? "#FFFFFF" : Kirigami.Theme.highlightedTextColor)
    readonly property color titleText: isWinamp ? "#F5E9B8" : (isClassic2k ? "#FFFFFF" : Kirigami.Theme.highlightedTextColor)

    // Sunken LCD display (always dark phosphor in both retro skins!)
    readonly property color lcdBg: isRetro ? "#000000" : Qt.darker(Kirigami.Theme.backgroundColor, 1.25)
    readonly property color lcdText: isRetro ? "#00EA00" : Kirigami.Theme.positiveTextColor
    readonly property color lcdTextDim: isRetro ? "#144A14" : Kirigami.Theme.disabledTextColor
    readonly property color lcdAccent: isRetro ? "#48FF66" : Kirigami.Theme.highlightColor
    readonly property color lcdAmber: isRetro ? "#FFB800" : Kirigami.Theme.neutralTextColor

    // Labels on chassis
    readonly property color labelText: isWinamp ? "#C4C9D6" : (isClassic2k ? "#000000" : Kirigami.Theme.textColor)
    readonly property color labelMuted: isWinamp ? "#7E859A" : (isClassic2k ? "#595750" : Kirigami.Theme.disabledTextColor)

    // Toggle LED active indicator
    readonly property color ledOn: "#00F000"
    readonly property color ledOff: isWinamp ? "#1F3320" : "#595750"

    readonly property string uiFont: isRetro ? "Liberation Sans" : Kirigami.Theme.defaultFont.family
    readonly property string monoFont: isRetro ? "Liberation Mono" : "monospace"
    readonly property int radius: isRetro ? 0 : 4
}
