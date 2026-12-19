#!/usr/bin/env python3
"""MPRIS2 TrackList queue helper for Plasma2000 Winamp.

Uses `busctl --user --json=short` (zero external Python dependencies) to:
  - list [player_hint]: Return JSON array of queued tracks + current track ID
  - goto <track_id> [player_hint]: Jump directly to a queued track via TrackList.GoTo
"""

from __future__ import annotations

import json
import subprocess
import sys
from typing import Any

OBJ_PATH = "/org/mpris/MediaPlayer2"
IFACE_PLAYER = "org.mpris.MediaPlayer2.Player"
IFACE_TRACKLIST = "org.mpris.MediaPlayer2.TrackList"


def _run_busctl(args: list[str]) -> Any:
    proc = subprocess.run(
        ["busctl", "--user", "--json=short", *args],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    if proc.returncode != 0 or not proc.stdout.strip():
        return None
    try:
        return json.loads(proc.stdout)
    except Exception:
        return None


def _find_player_bus(hint: str = "") -> str | None:
    proc = subprocess.run(
        ["busctl", "--user", "list", "--no-legend"],
        capture_output=True,
        text=True,
        timeout=4,
        check=False,
    )
    if proc.returncode != 0:
        return None
    buses: list[str] = []
    for line in proc.stdout.splitlines():
        parts = line.split()
        if parts and parts[0].startswith("org.mpris.MediaPlayer2."):
            buses.append(parts[0])
    if not buses:
        return None

    low_hint = hint.strip().lower()
    if low_hint:
        for b in buses:
            if low_hint in b.lower():
                return b
    # Prefer sidra if present, otherwise first available MPRIS player
    for b in buses:
        if "sidra" in b.lower():
            return b
    return buses[0]


def _fmt_sec(sec: int) -> str:
    sec = max(0, sec)
    m, s = divmod(sec, 60)
    h, m = divmod(m, 60)
    if h > 0:
        return f"{h}:{m:02d}:{s:02d}"
    return f"{m}:{s:02d}"


def _extract_val(meta: dict[str, Any], key: str, default: Any = "") -> Any:
    entry = meta.get(key)
    if not isinstance(entry, dict):
        return default
    val = entry.get("data", default)
    if isinstance(val, list):
        return ", ".join(str(x) for x in val if x)
    return val


def cmd_list(hint: str = "") -> int:
    bus = _find_player_bus(hint)
    if not bus:
        print(json.dumps({"supported": False, "bus": "", "tracks": [], "totalText": "0:00"}))
        return 0

    tracks_prop = _run_busctl(["get-property", bus, OBJ_PATH, IFACE_TRACKLIST, "Tracks"])
    if not tracks_prop or not isinstance(tracks_prop.get("data"), list):
        print(json.dumps({"supported": False, "bus": bus, "tracks": [], "totalText": "0:00"}))
        return 0

    track_ids: list[str] = [str(t) for t in tracks_prop["data"] if t]
    if not track_ids:
        print(json.dumps({"supported": True, "bus": bus, "tracks": [], "totalText": "0:00"}))
        return 0

    # Cap at 100 tracks so massive queues stay fast and snappy in QML
    track_ids = track_ids[:100]

    # Current track metadata (for highlighting + year/genre/url/trackNumber)
    cur_meta = _run_busctl(["get-property", bus, OBJ_PATH, IFACE_PLAYER, "Metadata"])
    cur_id = ""
    cur_info: dict[str, Any] = {}
    if isinstance(cur_meta, dict) and isinstance(cur_meta.get("data"), dict):
        md = cur_meta["data"]
        cur_id = str(_extract_val(md, "mpris:trackid", ""))
        created = str(_extract_val(md, "xesam:contentCreated", ""))
        cur_len_us = int(_extract_val(md, "mpris:length", 0) or 0)
        cur_info = {
            "id": cur_id,
            "title": str(_extract_val(md, "xesam:title", "")),
            "artist": str(_extract_val(md, "xesam:artist", "")),
            "album": str(_extract_val(md, "xesam:album", "")),
            "genre": str(_extract_val(md, "xesam:genre", "")),
            "year": created[:4] if len(created) >= 4 else "",
            "trackNumber": int(_extract_val(md, "xesam:trackNumber", 0) or 0),
            "discNumber": int(_extract_val(md, "xesam:discNumber", 0) or 0),
            "appleUrl": str(_extract_val(md, "xesam:url", "")),
            "artUrl": str(_extract_val(md, "mpris:artUrl", "")),
            "lengthText": _fmt_sec(round(cur_len_us / 1_000_000)) if cur_len_us > 0 else "",
        }
        if cur_info.get("title"):
            try:
                import library

                library.record_history_item(cur_info, deduplicate=True)
            except Exception:
                pass

    # Fetch track metadata in batches of 40
    all_meta: list[dict[str, Any]] = []
    batch_size = 40
    for i in range(0, len(track_ids), batch_size):
        chunk = track_ids[i : i + batch_size]
        res = _run_busctl(["call", bus, OBJ_PATH, IFACE_TRACKLIST, "GetTracksMetadata", "ao", str(len(chunk)), *chunk])
        if isinstance(res, dict) and isinstance(res.get("data"), list) and res["data"]:
            rows = res["data"][0]
            if isinstance(rows, list):
                all_meta.extend(r for r in rows if isinstance(r, dict))

    tracks_out: list[dict[str, Any]] = []
    total_sec = 0
    for idx, meta in enumerate(all_meta, start=1):
        tid = str(_extract_val(meta, "mpris:trackid", ""))
        title = str(_extract_val(meta, "xesam:title", "")) or f"Track {idx}"
        artist = str(_extract_val(meta, "xesam:artist", ""))
        album = str(_extract_val(meta, "xesam:album", ""))
        length_us = int(_extract_val(meta, "mpris:length", 0) or 0)
        length_sec = max(0, round(length_us / 1_000_000))
        total_sec += length_sec
        tracks_out.append(
            {
                "id": tid,
                "index": idx,
                "title": title,
                "artist": artist,
                "album": album,
                "lengthSec": length_sec,
                "lengthText": _fmt_sec(length_sec) if length_sec > 0 else "",
                "isCurrent": (tid != "" and tid == cur_id),
            }
        )

    print(
        json.dumps(
            {
                "supported": True,
                "bus": bus,
                "currentId": cur_id,
                "currentMeta": cur_info,
                "count": len(tracks_out),
                "totalText": _fmt_sec(total_sec),
                "tracks": tracks_out,
            },
            separators=(",", ":"),
        )
    )
    return 0


def cmd_goto(track_id: str, hint: str = "") -> int:
    bus = _find_player_bus(hint)
    if not bus or not track_id:
        print(json.dumps({"ok": False}))
        return 1
    proc = subprocess.run(
        ["busctl", "--user", "call", bus, OBJ_PATH, IFACE_TRACKLIST, "GoTo", "o", track_id],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    print(json.dumps({"ok": proc.returncode == 0, "bus": bus, "trackId": track_id}))
    return 0 if proc.returncode == 0 else 1


def main() -> int:
    if len(sys.argv) < 2:
        return cmd_list("")
    action = sys.argv[1].lower()
    if action == "list":
        hint = sys.argv[2] if len(sys.argv) > 2 else ""
        return cmd_list(hint)
    if action == "goto" and len(sys.argv) >= 3:
        tid = sys.argv[2]
        hint = sys.argv[3] if len(sys.argv) > 3 else ""
        return cmd_goto(tid, hint)
    return cmd_list("")


if __name__ == "__main__":
    sys.exit(main())
