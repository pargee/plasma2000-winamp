"""Resolve the same MPRIS player for queue reads and playback commands."""

from __future__ import annotations

import subprocess

PREFIX = "org.mpris.MediaPlayer2."


def find_player_bus(hint: str = "") -> str | None:
    proc = subprocess.run(
        ["busctl", "--user", "list", "--acquired", "--no-legend"],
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
        if parts and parts[0].startswith(PREFIX):
            buses.append(parts[0])
    if not buses:
        return None

    # Widget requests identify a specific MPRIS instance. If it just quit,
    # never send a GoTo or OpenUri meant for it to another application.
    if hint.startswith(PREFIX):
        return hint if hint in buses else None

    # Short hints are supported by the standalone command line helpers.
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
