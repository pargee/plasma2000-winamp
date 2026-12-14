#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ID="org.plasma2000.winamp"
DEST_DIR="${HOME}/.local/share/plasma/plasmoids/${PLUGIN_ID}"
ICON_DIR="${HOME}/.local/share/icons/hicolor/scalable/apps"
ICON_FILE="${ICON_DIR}/plasma2000-winamp.svg"

usage() {
    cat <<EOF
Usage: ./install.sh [OPTIONS]

Options:
  --preview         Launch standalone preview window via plasmawindowed after install
  --restart-shell   Restart plasma-plasmashell.service after install
  --uninstall       Remove installed plasmoid
  -h, --help        Show this help
EOF
}

PREVIEW=0
RESTART=0
UNINSTALL=0

for arg in "$@"; do
    case "$arg" in
        --preview) PREVIEW=1 ;;
        --restart-shell) RESTART=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; usage; exit 1 ;;
    esac
done

if [[ "$UNINSTALL" -eq 1 ]]; then
    if kpackagetool6 --type Plasma/Applet --show "$PLUGIN_ID" >/dev/null 2>&1; then
        kpackagetool6 --type Plasma/Applet --remove "$PLUGIN_ID"
    else
        rm -rf "$DEST_DIR"
    fi
    rm -f "$ICON_FILE"
    echo "Removed ${PLUGIN_ID}."
    exit 0
fi

chmod +x "${SCRIPT_DIR}/contents/scripts/fft_worker.py" "${SCRIPT_DIR}/contents/scripts/tracklist.py" "${SCRIPT_DIR}/contents/scripts/library.py"

mkdir -p "$ICON_DIR"
cp "${SCRIPT_DIR}/contents/icons/plasma2000-winamp.svg" "$ICON_FILE"
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "${HOME}/.local/share/icons/hicolor" >/dev/null 2>&1 || true
fi

if kpackagetool6 --type Plasma/Applet --show "$PLUGIN_ID" >/dev/null 2>&1; then
    echo "Upgrading ${PLUGIN_ID}..."
    kpackagetool6 --type Plasma/Applet --upgrade "$SCRIPT_DIR"
else
    echo "Installing ${PLUGIN_ID}..."
    kpackagetool6 --type Plasma/Applet --install "$SCRIPT_DIR"
fi

echo "Installed to ${DEST_DIR}"

if [[ "$RESTART" -eq 1 ]]; then
    echo "Restarting plasmashell..."
    systemctl --user restart plasma-plasmashell.service
fi

if [[ "$PREVIEW" -eq 1 ]]; then
    echo "Launching preview window..."
    exec plasmawindowed "$PLUGIN_ID"
fi
