#!/usr/bin/env python3
"""(Re)make the golden match logs in tests/golden/ (see scripts/referee.gd).

    python tools/golden.py            # every golden match
    python tools/golden.py bots_v3    # just those named

Run it on purpose, after a change that is *meant* to alter the fight, and put
the new logs in the same commit as the change. tests/test_referee.gd replays
each log and fails when any tick's state hash differs.
"""
import os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = shutil.which("godot") or r"C:\Users\Arthur\Applications\Godot_v4.7.2-stable_win64_console.exe"
OUT = os.path.join(ROOT, "tests", "golden")


def godot(*args, timeout=900):
    return subprocess.run([GODOT, "--headless", "--path", ROOT, "--fixed-fps", "60", "--", *args],
                          capture_output=True, text=True, timeout=timeout)


def main():
    names = re.search(r"GOLDEN (.*)", godot("--golden=list").stdout).group(1).split()
    want = sys.argv[1:] or names
    os.makedirs(OUT, exist_ok=True)

    def one(name):
        path = os.path.join(OUT, name + ".json")
        r = godot(f"--golden={name}", f"--record={path}")
        line = next((l for l in r.stdout.splitlines() if l.startswith("RECORDED")), None)
        return name, line or ("FAILED\n" + r.stdout[-800:] + r.stderr[-800:])

    with ThreadPoolExecutor(3) as ex:
        for name, line in ex.map(one, want):
            print(f"{name:22s} {line}")


if __name__ == "__main__":
    main()
