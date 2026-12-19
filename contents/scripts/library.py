#!/usr/bin/env python3
"""Winamp 2.95 Media Library backend for Plasma2000 Winamp.

Subcommands:
  search <query>               Search Apple Music catalog (albums + songs) via iTunes Search API
  album <collection_id>        Fetch full album metadata & tracklist
  open <apple_url> [hint]      Play an Apple Music song/album URL in Sidra via MPRIS2 OpenUri
  history-log <json_payload>   Record a played track/album into local Winamp library cache
  history-list [filter]        List local Recent + Pinned songs & albums
  pin-toggle <json_payload>    Pin/unpin a track or album in local Winamp library
"""

from __future__ import annotations

import concurrent.futures
import fcntl
import json
import os
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from contextlib import contextmanager
from pathlib import Path
from typing import Any

CACHE_DIR = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "org.plasma2000.winamp"
LIB_FILE = CACHE_DIR / "library.json"
MAX_RECENT_SONGS = 150
MAX_RECENT_ALBUMS = 80


def _fmt_ms(ms: int | float | None) -> str:
    if not ms:
        return ""
    sec = max(0, round(float(ms) / 1000.0))
    m, s = divmod(sec, 60)
    h, m = divmod(m, 60)
    return f"{h}:{m:02d}:{s:02d}" if h > 0 else f"{m}:{s:02d}"


def _clean_apple_url(url: str | None) -> str:
    if not url:
        return ""
    # Strip ?uo=4 tracking suffix while preserving ?i=<trackId> if present
    parsed = urllib.parse.urlsplit(url)
    qs = urllib.parse.parse_qs(parsed.query)
    keep = {}
    if "i" in qs and qs["i"]:
        keep["i"] = qs["i"][0]
    new_query = urllib.parse.urlencode(keep)
    return urllib.parse.urlunsplit((parsed.scheme, parsed.netloc, parsed.path, new_query, ""))


def _hi_res_art(url: str | None, size: int = 300) -> str:
    if not url:
        return ""
    return re.sub(r"/\d+x\d+bb\.", f"/{size}x{size}bb.", url)


def _fetch_json(url: str, timeout: float = 8.0) -> dict[str, Any]:
    req = urllib.request.Request(url, headers={"User-Agent": "Plasma2000-Winamp/0.2"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _load_lib() -> dict[str, Any]:
    try:
        if LIB_FILE.exists():
            data = json.loads(LIB_FILE.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                data.setdefault("songs", [])
                data.setdefault("albums", [])
                return data
    except Exception:
        pass
    return {"songs": [], "albums": []}


@contextmanager
def _library_writer():
    # Queue refreshes and pin clicks run in separate helpers. Lock a stable
    # sibling file across the whole read/modify/replace cycle.
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    with LIB_FILE.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def _save_lib(data: dict[str, Any]) -> None:
    tmp = LIB_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
    tmp.replace(LIB_FILE)


def _search_entity(term: str, entity: str, limit: int) -> list[dict[str, Any]]:
    qs = urllib.parse.urlencode({"term": term, "media": "music", "entity": entity, "limit": limit})
    data = _fetch_json(f"https://itunes.apple.com/search?{qs}")
    return data.get("results", []) if isinstance(data, dict) else []


def cmd_search(query: str) -> int:
    q = query.strip()
    if not q:
        print(json.dumps({"ok": True, "query": "", "albums": [], "songs": []}))
        return 0

    try:
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
            f_alb = pool.submit(_search_entity, q, "album", 18)
            f_sng = pool.submit(_search_entity, q, "song", 30)
            raw_albums = f_alb.result(timeout=10)
            raw_songs = f_sng.result(timeout=10)
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc), "query": q, "albums": [], "songs": []}))
        return 0

    albums: list[dict[str, Any]] = []
    seen_alb: set[str] = set()
    for r in raw_albums:
        cid = str(r.get("collectionId") or "")
        if not cid or cid in seen_alb:
            continue
        seen_alb.add(cid)
        albums.append(
            {
                "id": cid,
                "album": str(r.get("collectionName") or ""),
                "artist": str(r.get("artistName") or ""),
                "year": str(r.get("releaseDate") or "")[:4],
                "genre": str(r.get("primaryGenreName") or ""),
                "trackCount": int(r.get("trackCount") or 0),
                "artUrl": _hi_res_art(r.get("artworkUrl100"), 300),
                "appleUrl": _clean_apple_url(r.get("collectionViewUrl")),
            }
        )

    songs: list[dict[str, Any]] = []
    seen_sng: set[str] = set()
    for r in raw_songs:
        tid = str(r.get("trackId") or "")
        if not tid or tid in seen_sng:
            continue
        seen_sng.add(tid)
        songs.append(
            {
                "id": tid,
                "collectionId": str(r.get("collectionId") or ""),
                "title": str(r.get("trackName") or ""),
                "artist": str(r.get("artistName") or ""),
                "album": str(r.get("collectionName") or ""),
                "year": str(r.get("releaseDate") or "")[:4],
                "genre": str(r.get("primaryGenreName") or ""),
                "trackNumber": int(r.get("trackNumber") or 0),
                "lengthText": _fmt_ms(r.get("trackTimeMillis")),
                "artUrl": _hi_res_art(r.get("artworkUrl100"), 300),
                "appleUrl": _clean_apple_url(r.get("trackViewUrl")),
            }
        )

    print(json.dumps({"ok": True, "query": q, "albums": albums, "songs": songs}, separators=(",", ":")))
    return 0


def cmd_album(collection_id: str) -> int:
    cid = collection_id.strip()
    if not cid:
        print(json.dumps({"ok": False, "error": "Missing collection ID"}))
        return 0

    try:
        qs = urllib.parse.urlencode({"id": cid, "entity": "song"})
        data = _fetch_json(f"https://itunes.apple.com/lookup?{qs}")
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        return 0

    results = data.get("results", []) if isinstance(data, dict) else []
    album_info: dict[str, Any] = {}
    tracks: list[dict[str, Any]] = []

    for r in results:
        wtype = r.get("wrapperType")
        if wtype == "collection":
            album_info = {
                "id": str(r.get("collectionId") or cid),
                "album": str(r.get("collectionName") or ""),
                "artist": str(r.get("artistName") or ""),
                "year": str(r.get("releaseDate") or "")[:4],
                "genre": str(r.get("primaryGenreName") or ""),
                "trackCount": int(r.get("trackCount") or 0),
                "artUrl": _hi_res_art(r.get("artworkUrl100"), 300),
                "appleUrl": _clean_apple_url(r.get("collectionViewUrl")),
            }
        elif wtype == "track" and r.get("kind") == "song":
            tracks.append(
                {
                    "id": str(r.get("trackId") or ""),
                    "trackNumber": int(r.get("trackNumber") or len(tracks) + 1),
                    "discNumber": int(r.get("discNumber") or 1),
                    "title": str(r.get("trackName") or ""),
                    "artist": str(r.get("artistName") or ""),
                    "album": str(r.get("collectionName") or ""),
                    "year": str(r.get("releaseDate") or "")[:4],
                    "genre": str(r.get("primaryGenreName") or ""),
                    "lengthText": _fmt_ms(r.get("trackTimeMillis")),
                    "artUrl": _hi_res_art(r.get("artworkUrl100"), 300),
                    "appleUrl": _clean_apple_url(r.get("trackViewUrl")),
                }
            )

    tracks.sort(key=lambda t: (t["discNumber"], t["trackNumber"]))
    print(json.dumps({"ok": True, "album": album_info, "tracks": tracks}, separators=(",", ":")))
    return 0


def _find_player_bus(hint: str = "") -> str | None:
    proc = subprocess.run(["busctl", "--user", "list", "--no-legend"], capture_output=True, text=True, timeout=4, check=False)
    if proc.returncode != 0:
        return None
    buses = [line.split()[0] for line in proc.stdout.splitlines() if line.split() and line.split()[0].startswith("org.mpris.MediaPlayer2.")]
    if not buses:
        return None
    low = hint.strip().lower()
    if low:
        for b in buses:
            if low in b.lower():
                return b
    for b in buses:
        if "sidra" in b.lower():
            return b
    return buses[0]


def cmd_open(url: str, hint: str = "") -> int:
    bus = _find_player_bus(hint)
    if not bus or not url:
        print(json.dumps({"ok": False, "error": "No MPRIS player active"}))
        return 1
    proc = subprocess.run(
        ["busctl", "--user", "call", bus, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "OpenUri", "s", url],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    print(json.dumps({"ok": proc.returncode == 0, "bus": bus, "url": url}))
    return 0 if proc.returncode == 0 else 1


@_library_writer()
def record_history_item(item: dict[str, Any], deduplicate: bool = False) -> bool:
    title = str(item.get("title") or "").strip()
    artist = str(item.get("artist") or "").strip()
    album = str(item.get("album") or "").strip()
    apple_url = _clean_apple_url(item.get("appleUrl") or "")
    if not title:
        return False

    now = round(time.time(), 1)
    lib = _load_lib()

    # Upsert song
    s_key = f"{artist.lower()}||{title.lower()}"
    if deduplicate and lib.get("lastLoggedKey") == s_key:
        return False
    lib["lastLoggedKey"] = s_key
    songs: list[dict[str, Any]] = lib["songs"]
    existing = next((s for s in songs if s.get("key") == s_key), None)
    pinned = existing.get("pinned", False) if existing else False
    plays = int(existing.get("plays", 0)) + 1 if existing else 1
    songs = [s for s in songs if s.get("key") != s_key]
    songs.insert(
        0,
        {
            "key": s_key,
            "title": title,
            "artist": artist,
            "album": album,
            "year": str(item.get("year") or ""),
            "genre": str(item.get("genre") or ""),
            "lengthText": str(item.get("lengthText") or ""),
            "artUrl": str(item.get("artUrl") or ""),
            "appleUrl": apple_url or (existing.get("appleUrl", "") if existing else ""),
            "pinned": pinned,
            "plays": plays,
            "lastPlayed": now,
        },
    )
    # Keep pinned + most recent songs
    pinned_s = [s for s in songs if s.get("pinned")]
    unpinned_s = [s for s in songs if not s.get("pinned")][:MAX_RECENT_SONGS]
    lib["songs"] = pinned_s + unpinned_s

    # Upsert album
    if album:
        a_key = f"{artist.lower()}||{album.lower()}"
        albums: list[dict[str, Any]] = lib["albums"]
        ex_a = next((a for a in albums if a.get("key") == a_key), None)
        a_pinned = ex_a.get("pinned", False) if ex_a else False
        albums = [a for a in albums if a.get("key") != a_key]
        albums.insert(
            0,
            {
                "key": a_key,
                "id": str(item.get("collectionId") or (ex_a.get("id", "") if ex_a else "")),
                "album": album,
                "artist": artist,
                "year": str(item.get("year") or (ex_a.get("year", "") if ex_a else "")),
                "genre": str(item.get("genre") or (ex_a.get("genre", "") if ex_a else "")),
                "artUrl": str(item.get("artUrl") or (ex_a.get("artUrl", "") if ex_a else "")),
                "appleUrl": str(item.get("albumUrl") or apple_url or (ex_a.get("appleUrl", "") if ex_a else "")),
                "pinned": a_pinned,
                "lastPlayed": now,
            },
        )
        pinned_a = [a for a in albums if a.get("pinned")]
        unpinned_a = [a for a in albums if not a.get("pinned")][:MAX_RECENT_ALBUMS]
        lib["albums"] = pinned_a + unpinned_a

    _save_lib(lib)
    return True


def cmd_history_log(payload_json: str) -> int:
    try:
        item = json.loads(payload_json)
    except Exception:
        return 1
    record_history_item(item, deduplicate=False)
    print(json.dumps({"ok": True}))
    return 0


@_library_writer()
def cmd_pin_toggle(payload_json: str, *, full: bool = False) -> int:
    try:
        item = json.loads(payload_json)
    except Exception:
        return 1
    kind = str(item.get("kind") or "song")
    lib = _load_lib()
    now = round(time.time(), 1)

    if kind == "album":
        artist = str(item.get("artist") or "").strip()
        album = str(item.get("album") or "").strip()
        if not album:
            return 0
        a_key = f"{artist.lower()}||{album.lower()}"
        albums = lib["albums"]
        ex = next((a for a in albums if a.get("key") == a_key), None)
        if ex:
            ex["pinned"] = not ex.get("pinned", False)
            if item.get("appleUrl"):
                ex["appleUrl"] = _clean_apple_url(item["appleUrl"])
            if item.get("id"):
                ex["id"] = str(item["id"])
        else:
            albums.insert(
                0,
                {
                    "key": a_key,
                    "id": str(item.get("id") or ""),
                    "album": album,
                    "artist": artist,
                    "year": str(item.get("year") or ""),
                    "genre": str(item.get("genre") or ""),
                    "artUrl": str(item.get("artUrl") or ""),
                    "appleUrl": _clean_apple_url(item.get("appleUrl") or ""),
                    "pinned": True,
                    "lastPlayed": now,
                },
            )
    else:
        artist = str(item.get("artist") or "").strip()
        title = str(item.get("title") or "").strip()
        if not title:
            return 0
        s_key = f"{artist.lower()}||{title.lower()}"
        songs = lib["songs"]
        ex = next((s for s in songs if s.get("key") == s_key), None)
        if ex:
            ex["pinned"] = not ex.get("pinned", False)
            if item.get("appleUrl"):
                ex["appleUrl"] = _clean_apple_url(item["appleUrl"])
        else:
            songs.insert(
                0,
                {
                    "key": s_key,
                    "title": title,
                    "artist": artist,
                    "album": str(item.get("album") or ""),
                    "year": str(item.get("year") or ""),
                    "genre": str(item.get("genre") or ""),
                    "lengthText": str(item.get("lengthText") or ""),
                    "artUrl": str(item.get("artUrl") or ""),
                    "appleUrl": _clean_apple_url(item.get("appleUrl") or ""),
                    "pinned": True,
                    "plays": 1,
                    "lastPlayed": now,
                },
            )

    _save_lib(lib)
    return cmd_history_list(full=full)


def cmd_history_list(filt: str = "", *, full: bool = False) -> int:
    lib = _load_lib()
    q = filt.strip().lower()
    songs = lib.get("songs", [])
    albums = lib.get("albums", [])

    if q:
        songs = [
            s for s in songs
            if q in s.get("title", "").lower()
            or q in s.get("artist", "").lower()
            or q in s.get("album", "").lower()
            or q in s.get("genre", "").lower()
        ]
        albums = [
            a for a in albums
            if q in a.get("album", "").lower()
            or q in a.get("artist", "").lower()
            or q in a.get("genre", "").lower()
        ]

    # Sort pinned first, then most recent
    songs.sort(key=lambda s: (0 if s.get("pinned") else 1, -float(s.get("lastPlayed") or 0)))
    albums.sort(key=lambda a: (0 if a.get("pinned") else 1, -float(a.get("lastPlayed") or 0)))

    # The widget filters the full cache locally before applying the display limits.
    if not full:
        songs, albums = songs[:100], albums[:60]
    print(json.dumps({"ok": True, "songs": songs, "albums": albums}, separators=(",", ":")))
    return 0


def main() -> int:
    if len(sys.argv) < 2:
        return cmd_history_list("")
    cmd = sys.argv[1].lower()
    if cmd == "search":
        return cmd_search(" ".join(sys.argv[2:]))
    if cmd == "album" and len(sys.argv) >= 3:
        return cmd_album(sys.argv[2])
    if cmd == "open" and len(sys.argv) >= 3:
        hint = sys.argv[3] if len(sys.argv) >= 4 else ""
        return cmd_open(sys.argv[2], hint)
    if cmd == "history-log" and len(sys.argv) >= 3:
        return cmd_history_log(sys.argv[2])
    if cmd == "history-list":
        return cmd_history_list(" ".join(sys.argv[2:]))
    if cmd == "pin-toggle" and len(sys.argv) >= 3:
        return cmd_pin_toggle(sys.argv[2])
    return 0


if __name__ == "__main__":
    sys.exit(main())
