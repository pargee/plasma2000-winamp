#!/usr/bin/env python3
"""Lightweight PipeWire/PulseAudio FFT + waveform HTTP bridge for Plasma2000 Winamp.

Captures mono PCM from `@DEFAULT_MONITOR@` via `parec`, computes 19 logarithmic
Winamp-style spectrum bands + 32-point oscilloscope waveform, and serves the
latest frame in-memory over loopback HTTP (`http://127.0.0.1:<port>/fft`) so
Qt6 QML XMLHttpRequest can poll at ~25 FPS with zero disk I/O and zero file://
XHR restrictions.

Auto-exits cleanly if no QML client polls `/fft` or `/ping` for >10 seconds.
"""

from __future__ import annotations

import argparse
import json
import os
import signal
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

try:
    import numpy as np
except ImportError:
    np = None  # type: ignore[assignment]


NUM_BANDS = 19
WAVE_POINTS = 32
SAMPLE_RATE = 44100
CHUNK_SAMPLES = 1470  # ~30 FPS
FFT_SIZE = 2048
IDLE_TIMEOUT_SEC = 10.0
DEFAULT_PORT = 18975


def _runtime_dir() -> Path:
    return Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp")


def _build_band_edges(fft_bins: int, sample_rate: int, num_bands: int) -> list[tuple[int, int]]:
    freqs = np.geomspace(50.0, 14000.0, num_bands + 1)
    bin_hz = sample_rate / float(FFT_SIZE)
    edges: list[tuple[int, int]] = []
    for i in range(num_bands):
        lo = max(1, int(freqs[i] / bin_hz))
        hi = max(lo + 1, min(fft_bins - 1, int(freqs[i + 1] / bin_hz)))
        edges.append((lo, hi))
    return edges


class _State:
    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.last_touch = time.monotonic()
        self.payload = json.dumps(
            {
                "ok": np is not None,
                "ts": time.time(),
                "bands": [0.0] * NUM_BANDS,
                "peaks": [0.0] * NUM_BANDS,
                "wave": [0.0] * WAVE_POINTS,
            },
            separators=(",", ":"),
        ).encode("utf-8")

    def touch(self) -> None:
        with self.lock:
            self.last_touch = time.monotonic()

    def set_frame(self, data: dict) -> None:
        raw = json.dumps(data, separators=(",", ":")).encode("utf-8")
        with self.lock:
            self.payload = raw

    def get_frame(self) -> bytes:
        with self.lock:
            self.last_touch = time.monotonic()
            return self.payload

    def idle_seconds(self) -> float:
        with self.lock:
            return time.monotonic() - self.last_touch


def _make_handler(state: _State):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802
            if self.path.startswith("/fft"):
                body = state.get_frame()
            elif self.path.startswith("/ping"):
                state.touch()
                body = b'{"ok":true}'
            else:
                self.send_response(404)
                self.end_headers()
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, format: str, *args: object) -> None:  # noqa: A002
            return

    return Handler


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def main() -> int:
    parser = argparse.ArgumentParser(description="PipeWire FFT HTTP bridge for Plasma2000 Winamp")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    parser.add_argument("--device", default="@DEFAULT_MONITOR@")
    parser.add_argument("--pidfile", default=str(_runtime_dir() / "plasma2000-winamp-fft.pid"))
    args = parser.parse_args()

    pid_path = Path(args.pidfile)
    state = _State()

    # Try binding loopback HTTP server; if port is already bound by an active worker, exit cleanly.
    try:
        server = ReusableThreadingHTTPServer(("127.0.0.1", args.port), _make_handler(state))
    except OSError:
        return 0

    pid_path.write_text(str(os.getpid()), encoding="utf-8")
    running = True

    def _stop(_sig: int, _frame: object) -> None:
        nonlocal running
        running = False

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)

    srv_thread = threading.Thread(target=server.serve_forever, kwargs={"poll_interval": 0.25}, daemon=True)
    srv_thread.start()

    if np is None:
        try:
            while running and state.idle_seconds() < IDLE_TIMEOUT_SEC:
                time.sleep(0.5)
        finally:
            server.shutdown()
            pid_path.unlink(missing_ok=True)
        return 0

    proc: subprocess.Popen[bytes] | None = None
    try:
        proc = subprocess.Popen(
            [
                "parec",
                f"--device={args.device}",
                "--format=s16le",
                f"--rate={SAMPLE_RATE}",
                "--channels=1",
                "--latency-msec=30",
            ],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )
        assert proc.stdout is not None

        ring = np.zeros(FFT_SIZE, dtype=np.float32)
        window = np.hanning(FFT_SIZE).astype(np.float32)
        band_edges = _build_band_edges(FFT_SIZE // 2 + 1, SAMPLE_RATE, NUM_BANDS)

        smooth_bands = np.zeros(NUM_BANDS, dtype=np.float32)
        peaks = np.zeros(NUM_BANDS, dtype=np.float32)
        peak_hold = np.zeros(NUM_BANDS, dtype=np.int32)
        # Gentle treble lift so upper bands stay lively like classic Winamp 2.x
        band_boost = np.linspace(0.95, 2.15, NUM_BANDS).astype(np.float32)
        chunk_bytes = CHUNK_SAMPLES * 2

        while running:
            if state.idle_seconds() > IDLE_TIMEOUT_SEC:
                break

            raw = proc.stdout.read(chunk_bytes)
            if not raw or len(raw) < 4:
                break

            samples = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
            n = len(samples)
            if n >= FFT_SIZE:
                ring[:] = samples[-FFT_SIZE:]
            else:
                ring = np.roll(ring, -n)
                ring[-n:] = samples

            spec = np.abs(np.fft.rfft(ring * window)) / (FFT_SIZE * 0.22)
            raw_bands = np.zeros(NUM_BANDS, dtype=np.float32)
            for idx, (lo, hi) in enumerate(band_edges):
                val = float(np.max(spec[lo:hi])) if hi > lo else float(spec[lo])
                db = 20.0 * np.log10(max(val, 1e-6))
                norm = (db + 58.0) / 46.0
                raw_bands[idx] = max(0.0, min(1.0, norm * float(band_boost[idx])))

            for i in range(NUM_BANDS):
                target = raw_bands[i]
                if target >= smooth_bands[i]:
                    smooth_bands[i] = 0.72 * target + 0.28 * smooth_bands[i]
                else:
                    smooth_bands[i] = max(0.0, smooth_bands[i] - 0.08)

                if smooth_bands[i] >= peaks[i]:
                    peaks[i] = smooth_bands[i]
                    peak_hold[i] = 5
                elif peak_hold[i] > 0:
                    peak_hold[i] -= 1
                else:
                    peaks[i] = max(0.0, peaks[i] - 0.035)

            stride = max(1, len(samples) // WAVE_POINTS)
            wave_slice = samples[::stride][:WAVE_POINTS]
            wave_out = [round(float(max(-1.0, min(1.0, x * 2.4))), 3) for x in wave_slice]

            state.set_frame(
                {
                    "ok": True,
                    "ts": round(time.time(), 3),
                    "bands": [round(float(v), 3) for v in smooth_bands],
                    "peaks": [round(float(v), 3) for v in peaks],
                    "wave": wave_out,
                }
            )
    finally:
        if proc is not None:
            try:
                proc.terminate()
                proc.wait(timeout=1.5)
            except Exception:
                try:
                    proc.kill()
                except Exception:
                    pass
        try:
            server.shutdown()
            server.server_close()
        except Exception:
            pass
        try:
            if pid_path.exists() and pid_path.read_text(encoding="utf-8").strip() == str(os.getpid()):
                pid_path.unlink(missing_ok=True)
        except Exception:
            pass

    return 0


if __name__ == "__main__":
    sys.exit(main())
