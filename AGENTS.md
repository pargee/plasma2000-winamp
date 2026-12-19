# Plasma2000 Winamp Contributor & Agent Guide

This repository contains the standalone KDE Plasma 6 **Plasma2000 Winamp** plasmoid (`org.plasma2000.winamp`) with QML UI in `contents/ui/` and Python helpers in `contents/scripts/` (`fft_worker.py`, `tracklist.py`, `library.py`).

## Plasma 6 Runtime & `plasmashell` Hygiene

This widget runs inside the long-lived `plasmashell` process:

- **Stable `Plasma5Support.DataSource` (`executable`) source names:** Never append monotonic counters (`#seq=`, `#qlist=`, `#ml*=`) or per-track payloads to `connectSource(cmd)`. `DataSource` retains every distinct `sourceName` permanently in a `QQmlPropertyMap` even after `disconnectSource()`. Keep track-history logging inside `tracklist.py` rather than passing per-track JSON through `DataSource`.
- **In-flight guards + bounded `timeout`:** Guard every `connectSource(cmd)` with `connectedSources.indexOf(cmd) === -1` (or `connectedSources.length > 0`) and wrap blocking `python3` helper calls with `timeout -k 2 <sec>` (`10s` local/D-Bus, `15s` catalog API).
- **Gate active-only timers:** Keep visualizer (`fftPollTimer`), marquee, and position timers strictly gated on active playback / visibility so the widget does zero polling when idle or paused.

## Verification Before Committing

Run the automated verifier (also enforced in `.github/workflows/ci.yml`):

```bash
python3 scripts/verify.py
```
