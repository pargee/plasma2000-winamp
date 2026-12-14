import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: cfgPage

    property string cfg_skinMode: "winamp"
    property string cfg_visualizerMode: "bars"
    property alias cfg_fontScalePct: scaleSpin.value
    property alias cfg_showArtDrawer: artCheck.checked
    property alias cfg_showPlaylistDrawer: plCheck.checked
    property alias cfg_showMediaLibrary: mlCheck.checked
    property alias cfg_launchCommand: launchField.text

    onCfg_skinModeChanged: {
        var idx = skinCombo.indexOfValue(cfg_skinMode);
        if (idx >= 0 && skinCombo.currentIndex !== idx) skinCombo.currentIndex = idx;
    }

    onCfg_visualizerModeChanged: {
        var idx = visCombo.indexOfValue(cfg_visualizerMode);
        if (idx >= 0 && visCombo.currentIndex !== idx) visCombo.currentIndex = idx;
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: skinCombo
            Kirigami.FormData.label: "Skin:"
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "Winamp 2.x Classic (Dark Metallic)", value: "winamp" },
                { text: "Plasma2000 (Windows 2000 Putty)", value: "plasma2000" },
                { text: "Follow System Plasma Theme", value: "system" }
            ]
            Component.onCompleted: {
                var idx = indexOfValue(cfgPage.cfg_skinMode);
                currentIndex = idx >= 0 ? idx : 0;
            }
            onActivated: cfgPage.cfg_skinMode = currentValue
        }

        QQC2.SpinBox {
            id: scaleSpin
            Kirigami.FormData.label: "Text & UI scale (%):"
            from: 85
            to: 150
            stepSize: 5
        }

        QQC2.ComboBox {
            id: visCombo
            Kirigami.FormData.label: "Default visualizer:"
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "19-band Spectrum Analyzer (PipeWire FFT)", value: "bars" },
                { text: "Oscilloscope Waveform", value: "osc" },
                { text: "Off", value: "off" }
            ]
            Component.onCompleted: {
                var idx = indexOfValue(cfgPage.cfg_visualizerMode);
                currentIndex = idx >= 0 ? idx : 0;
            }
            onActivated: cfgPage.cfg_visualizerMode = currentValue
        }

        QQC2.CheckBox {
            id: plCheck
            Kirigami.FormData.label: "Layout:"
            text: "Show Winamp Playlist / Queue drawer (PL) by default"
        }

        QQC2.CheckBox {
            id: mlCheck
            text: "Show Winamp 2.95 Media Library (ML) by default"
        }

        QQC2.CheckBox {
            id: artCheck
            text: "Show Album Art & Now Playing card (ART) by default"
        }

        QQC2.TextField {
            id: launchField
            Kirigami.FormData.label: "Eject (⏏) launch command:"
            placeholderText: "sidra"
        }
    }
}
