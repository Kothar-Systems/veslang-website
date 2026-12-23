#!/usr/bin/env python3
"""Runs three boards through every loss and return of one board, and writes cluster.json.

usage: VES=/path/to/ves python3 bench/cluster/record.py EMPTY_FOLDER

Each row of changes holds a time, a duty and the boards that have it from then on, one bit each.
The board goes or comes at 3,000 ms.
"""

import json
import os
import pathlib
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = LinuxX86_64,
    proof = Errors,
}
"""


def play(case):
    before, board = case
    after = before ^ (1 << board)
    place = pathlib.Path(sys.argv[1]) / f"from-{before}-board-{board}"
    (place / "src").mkdir(parents=True)
    (place / "build.ves").write_text(BUILD)
    text = (HERE / "main.ves").read_text()
    text = text.replace("BEFORE", str(before)).replace("AFTER", str(after))
    (place / "src" / "main.ves").write_text(text)
    done = subprocess.run([os.environ["VES"], "build", place], capture_output=True, text=True)
    if done.returncode:
        sys.exit(done.stdout + done.stderr)
    ran = subprocess.run([place / "build" / "program"], capture_output=True, text=True, check=True)
    changes = [[int(word) for word in line.split()] for line in ran.stdout.splitlines()]
    return dict(before=before, board=board, changes=changes)


def main():
    cases = [(before, board) for before in range(8) for board in range(3)]
    with ThreadPoolExecutor(3) as pool:
        rows = list(pool.map(play, cases))
    text = ",\n".join(json.dumps(row) for row in rows)
    (HERE / "cluster.json").write_text(f"[\n{text}\n]\n")


if __name__ == "__main__":
    main()
