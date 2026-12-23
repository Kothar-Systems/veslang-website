#!/usr/bin/env python3
"""Runs three boards through every loss and return of one board, and writes cluster.json."""

import argparse
import functools
import json
import pathlib
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from commands import run_command  # noqa: E402
from project_folders import build_project, write_project  # noqa: E402


def read_changes(text):
    """Rows of a time in ms, a duty and the boards that have it from then on, one bit each."""
    return [[int(number) for number in line.split()] for line in text.splitlines()]


def record_change(work_folder, case):
    """Lets one board go or come at 3,000 ms and records which board has each duty."""
    before, board = case
    after = before ^ (1 << board)
    folder = work_folder / f"from-{before}-board-{board}"
    folder.mkdir(parents=True)

    text = (HERE / "main.ves").read_text()
    text = text.replace("BEFORE", str(before)).replace("AFTER", str(after))
    write_project(folder, "LinuxX86_64", {"main.ves": text})
    changes = read_changes(run_command([build_project(folder)]))

    return {"before": before, "board": board, "changes": changes}


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="VES names the compiler.",
    )

    parser.add_argument("folder", type=pathlib.Path, help="empty folder for the projects")

    return parser.parse_args()


def main():
    folder = read_arguments().folder
    cases = [(before, board) for before in range(8) for board in range(3)]

    with ThreadPoolExecutor(3) as pool:
        rows = list(pool.map(functools.partial(record_change, folder), cases))

    text = ",\n".join(json.dumps(row) for row in rows)
    (HERE / "cluster.json").write_text(f"[\n{text}\n]\n")


if __name__ == "__main__":
    main()
