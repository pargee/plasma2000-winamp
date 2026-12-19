"""Dispatch a widget request without putting tracks or queries in command names."""

from __future__ import annotations

import configparser
import json
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

import library
import tracklist


def dispatch(location: str) -> int:
    url = urlsplit(location)
    if url.scheme != "file" or url.netloc:
        raise ValueError("Expected a local request")
    settings = configparser.ConfigParser(interpolation=None)
    with Path(unquote(url.path)).open(encoding="utf-8") as stream:
        settings.read_file(stream)
    request = json.loads(unquote(settings["General"]["payload"], errors="strict"))
    action = request["action"]
    if action == "list":
        return tracklist.cmd_list(request["hint"])
    if action == "goto":
        return tracklist.cmd_goto(request["track"], request["hint"])
    if action == "open":
        return library.cmd_open(request["url"], request["hint"])
    if action == "search":
        return library.cmd_search(request["query"])
    if action == "album":
        return library.cmd_album(str(request["id"]))
    if action == "recent":
        return library.cmd_history_list(full=True)
    if action == "pin":
        return library.cmd_pin_toggle(json.dumps(request["item"]), full=True)
    raise ValueError("Unknown Winamp request")


if __name__ == "__main__":
    try:
        sys.exit(dispatch(sys.argv[1]))
    except (OSError, ValueError, KeyError, TypeError, configparser.Error) as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        sys.exit(1)
