"""Run Godot integration tests with an isolated save directory on Linux."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as temp:
    env = dict(os.environ, XDG_DATA_HOME=temp)
    def run(phase):
        result = subprocess.run(["godot", "--headless", "--path", str(ROOT / "eq"), "--script",
                                 str(ROOT / "qa/run_game_test.gd"), "--", phase],
                                env=env, capture_output=True, text=True, timeout=45)
        print(result.stdout, result.stderr, flush=True)
        if result.returncode or "SCRIPT ERROR" in result.stderr or "ERROR:" in result.stderr:
            raise SystemExit(f"Failed phase: {phase}")
    run("start")
    run("resume")
    slots = list(Path(temp).rglob("bench_*.json"))
    assert len(slots) == 2
    newest = max(slots, key=lambda p: json.loads(p.read_text())["revision"])
    newest.write_text("{incomplete")
    run("recover")
    for slot in slots:
        slot.write_text("{incomplete")
    run("damaged")
    assert all(slot.read_text() == "{incomplete" for slot in slots)
    run("layout")
