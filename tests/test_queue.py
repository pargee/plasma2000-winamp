"""Exercise queue refreshes with fake player and library data."""

import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from contextlib import redirect_stdout
from pathlib import Path
from threading import Event
from unittest.mock import patch
from urllib.parse import quote

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "contents/scripts"))

import library
import tracklist
import winamp_request


class QueueTests(unittest.TestCase):
    def test_refresh_while_busy(self):
        tool = shutil.which("pyside6-qml") or shutil.which("qml6")
        if not tool:
            if os.environ.get("CI"):
                self.fail("Missing QML test runner")
            self.skipTest("Install Qt 6 QML tools to test queue changes")
        env = dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                   QT_FORCE_STDERR_LOGGING="1")
        with tempfile.TemporaryDirectory() as tmp:
            env["XDG_RUNTIME_DIR"] = tmp
            subprocess.run([tool, ROOT / "tests/qml/HelperRequestTest.qml"], env=env, timeout=10, check=True)

    def test_private_channel_routes_requests_without_shell_expansion(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "private request.ini"

            def send(**args):
                payload = quote(json.dumps(args, ensure_ascii=False))
                path.write_text("[General]\npayload=" + payload, encoding="utf-8")
                return winamp_request.dispatch(path.as_uri())

            value = "L'été #1 50% & ☕"
            with patch.object(library, "cmd_search", return_value=0) as search:
                self.assertEqual(send(action="search", query=value), 0)
                search.assert_called_once_with(value)
            with patch.object(tracklist, "cmd_goto", return_value=0) as goto:
                self.assertEqual(send(action="goto", track="/a", hint="mock"), 0)
                goto.assert_called_once_with("/a", "mock")
            with self.assertRaises(ValueError):
                send(action="unknown")

    def test_pin_during_a_queue_refresh_preserves_both_updates(self):
        # Hold the history writer between reading and replacing the cache.
        started, release = Event(), Event()
        save = library._save_lib

        def pause_history(data):
            if data["songs"][0]["title"] == "Playing":
                started.set()
                release.wait(timeout=2)
            save(data)

        with tempfile.TemporaryDirectory() as tmp, \
                patch.object(library, "CACHE_DIR", Path(tmp)), \
                patch.object(library, "LIB_FILE", Path(tmp) / "library.json"), \
                patch.object(library, "_save_lib", side_effect=pause_history), \
                redirect_stdout(io.StringIO()), ThreadPoolExecutor(max_workers=2) as pool:
            playing = pool.submit(library.record_history_item, {"title": "Playing"})
            self.assertTrue(started.wait(timeout=2))
            pin = pool.submit(library.cmd_pin_toggle, json.dumps({"title": "Favorite"}))
            try:
                self.assertRaises(TimeoutError, pin.result, timeout=0.1)
            finally:
                release.set()
            self.assertTrue(playing.result(timeout=2))
            self.assertEqual(pin.result(timeout=2), 0)
            songs = library._load_lib()["songs"]
            self.assertEqual({s["title"]: s["pinned"] for s in songs}, {"Playing": False, "Favorite": True})

    def test_recent_filter_can_reach_items_beyond_the_display_limit(self):
        with tempfile.TemporaryDirectory() as tmp, \
                patch.object(library, "CACHE_DIR", Path(tmp)), \
                patch.object(library, "LIB_FILE", Path(tmp) / "library.json"):
            library._save_lib({"songs": [{"title": str(i)} for i in range(101)], "albums": []})
            with redirect_stdout(io.StringIO()) as cli:
                library.cmd_history_list()
            with redirect_stdout(io.StringIO()) as widget:
                library.cmd_history_list(full=True)
            self.assertEqual(len(json.loads(cli.getvalue())["songs"]), 100)
            self.assertEqual(json.loads(widget.getvalue())["songs"][-1]["title"], "100")

    def test_repeated_refreshes_log_each_track_change_once(self):
        def busctl(args):
            if args[-1] == "Tracks":
                return {"data": ["/track/1", "/track/2"]}
            if args[-1] == "Metadata":
                return {"data": {"xesam:title": {"data": title}}}
            return {"data": [[]]}

        with tempfile.TemporaryDirectory() as tmp, \
                patch.object(library, "CACHE_DIR", Path(tmp)), \
                patch.object(library, "LIB_FILE", Path(tmp) / "library.json"), \
                patch.object(tracklist, "_find_player_bus", return_value="mock"), \
                patch.object(tracklist, "_run_busctl", side_effect=busctl), \
                redirect_stdout(io.StringIO()):
            for title in ("A", "A", "B", "A"):
                self.assertEqual(tracklist.cmd_list("mock"), 0)
            songs = library._load_lib()["songs"]
            self.assertEqual({s["title"]: s["plays"] for s in songs}, {"A": 2, "B": 1})
