# Plasma2000 Winamp (Plasma 6 Plasmoid)

A classic **Winamp 2.x / [Plasma2000](https://github.com/pargee/plasma2000)** media player widget (`org.plasma2000.winamp`) for KDE Plasma 6 with native **MPRIS2** playback controls and a real-time **PipeWire FFT 19-band spectrum visualizer**.

Works out of the box with **[Sidra](https://github.com/wimpysworld/sidra)** (Apple Music on Linux), Firefox, Chromium, Spotify, VLC, Audacious, and any other MPRIS2-compatible player.

![Plasma2000 Winamp Desktop Widget](screenshots/winamp.png)

## Features

- **Authentic Winamp 2.95 Deck, Playlist, Media Library & Taskbar WindowShade:**
  - **Desktop Widget:** Classic Winamp metallic chassis with gold titlebar pinstripes, vertical `O A I D V` clutterbar, ghost-LED phosphor digital clock (click to toggle **Elapsed ↔ Remaining**), scrolling green-on-black marquee, smooth seek & mouse-wheel volume sliders, metallic transport buttons (`|<`, `▶`, `||`, `■`, `>|`, `⏏`), and glowing `SHUF` / `REP` LEDs.
  - **Winamp Playlist / Queue (`PL`):** Reads Sidra's live MPRIS2 `TrackList` queue ([tracklist.py](contents/scripts/tracklist.py)) with inline queue filtering, royal-blue active track highlight, and **double-click to jump** straight to any track.
  - **Winamp 2.95 Media Library (`ML`):** Search Apple Music songs & albums right inside Winamp ([library.py](contents/scripts/library.py)), browse an **Album Cover Grid** with full album tracklist drill-down, inspect classic Winamp metadata columns (`Artist`, `Title`, `Album`, `Year`, `Time`), build an auto-logged **Recent / ★ Pinned** local library, and double-click any song or album to play it directly in Sidra via MPRIS2 `OpenUri`.
  - **Expandable Now Playing Cover (`ART`):** Crisp `82×82` mipmapped cover art with Track, Artist, Album, Year, Genre, Track #, and 1-click `★ Pin`.
  - **Taskbar / Panel (`WindowShade`):** Automatically collapses into a compact 32px taskbar mini-player with transport buttons and a green-on-black LCD readout (click to pop open the full deck).
- **Multi-Player MPRIS2 + Wayland Window Focus:**
  - Left-click **`⏏`** or the top-right **`SIDRA`** pill to bring Sidra to the front (un-minimizing via Plasma's `TasksModel` on Wayland, or launching Sidra if closed); right-click the player pill to cycle between multiple active MPRIS2 players.
- **Real PipeWire Audio Visualizer (`fft_worker.py`):**
  - Captures live desktop audio from `@DEFAULT_MONITOR@` via `parec` + NumPy FFT to render classic 19-band green→yellow→red segmented spectrum bars with falling peak caps.
  - Click directly on the visualizer box to cycle **Spectrum Bars → Oscilloscope Waveform → Off**.
  - Runs only while audio is actively playing and auto-exits via heartbeat when paused or closed (zero orphan background processes).
- **Automatic player selection**
  - When several apps are playing, Winamp prefers one that shares a playlist. A looping browser video can keep playing alongside Sidra without taking over the clock or queue. Right-click the player badge to switch players. Cycling through the list returns to automatic selection.
  - After wake, Winamp asks the selected player for its current position and playlist.
- **Three Built-In Skins + HiDPI Scale:**
  - **Winamp 2.x Classic** (dark metallic base skin)
  - **Plasma2000** (Windows 2000 `#D4D0C8` putty chrome + `#0A246A → #A6CAF0` titlebar)
  - **Follow System Plasma Theme** (`Kirigami.Theme`)
  - Configurable **Text & UI scale (`85%`–`150%`)** in widget settings.

## Prerequisites

- KDE Plasma 6 (`kpackagetool6`, `plasma5support`, `org.kde.plasma.private.mpris`)
- For the live spectrum visualizer (optional — widget works without it): `parec` (`pipewire-pulse` / `pulseaudio`) and Python 3 + `numpy`
- Recommended Apple Music client on Linux: **[Sidra](https://github.com/wimpysworld/sidra)** (`paru -S sidra-bin` on Arch/CachyOS)

## Install & Usage

```bash
git clone https://github.com/pargee/plasma2000-winamp.git
cd plasma2000-winamp

# Install or upgrade the plasmoid
./install.sh

# Optional: preview in a standalone window
./install.sh --preview

# Optional: restart plasmashell after upgrading
./install.sh --restart-shell
```

### Add to Your Desktop or Taskbar (Plasma 6)

1. Right-click an empty spot on your desktop (or taskbar) → **Enter Edit Mode**
2. Click **Add or Manage Widgets…**
3. Search **Plasma2000 Winamp** and drag it onto your desktop or panel
4. Right-click the widget → **Configure Plasma2000 Winamp…** to switch skins, adjust UI scale, or configure the `⏏` launch command

### Uninstall

```bash
./install.sh --uninstall
```

## Support

Like this project? [Toss me a tip over at Ko-fi](https://ko-fi.com/pargee) — any support is appreciated! ☕

## License

Licensed under **GPL-3.0-or-later** — see [LICENSE](LICENSE) for details.
