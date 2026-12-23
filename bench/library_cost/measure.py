#!/usr/bin/env python3
"""Reads the cycles and the stack of common library calls from what the build says about them."""

import argparse
import json
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from project_folders import VES  # noqa: E402

BOARD = HERE.parent.parent / "cases" / "chip" / "build.ves"

CALLS = {
    "push_one": ("Queue::push", "Puts one item into a queue of 8"),
    "pop_one": ("Queue::pop", "Takes the next one out"),
    "sort_16": ("List::sort", "Sorts 16 numbers"),
    "find_in_16": ("Map::find", "Finds a value among 16 keys"),
    "has_in_16": ("Set::has", "Looks for an item among 16"),
    "smooth_one": ("Filter::smooth", "Smooths one reading"),
    "median_of_5": ("Filter::median", "Gives the middle of 5 readings"),
    "pid_step": ("PID::step", "Works out the next output"),
    "date_of": ("Date::from_seconds", "Turns seconds into a date"),
    "number_to_line": ("Text::add_number", "Writes a number into a line of text"),
    "number_from_line": ("Text::read_number", "Reads a number from a line of 32 letters"),
    "sine_of": ("Float32::sine", "Gives the sine of an angle"),
    "crc32_of_64": ("Checksum::crc32", "Sums up 64 bytes"),
}

LIMITS = ("cycles", "stack")
COST = re.compile(r"^error\[V042[04]\]: (\w+) (?:can take|needs|takes) ([\d,]+) ", re.M)


def build_with_limit(folder, limit):
    """Builds the calls with a limit of 1, so that the build refuses each and names its cost."""
    (folder / "src").mkdir(parents=True)
    (folder / "build.ves").write_text(BOARD.read_text())
    text = (HERE / "main.ves").read_text().replace("LIMIT 1", f"{limit} 1")
    (folder / "src" / "main.ves").write_text(text)
    done = subprocess.run([VES, "build", folder, "all"], capture_output=True, text=True)

    return done.stdout + done.stderr


def read_costs(work_folder, limit):
    message = build_with_limit(work_folder / limit, limit)
    costs = {name: int(count.replace(",", "")) for name, count in COST.findall(message)}

    # The build accepts a call that needs no stack, so it says nothing about it.
    if limit == "stack":
        costs = {name: costs.get(name, 0) for name in CALLS}

    missing = [name for name in CALLS if name not in costs]

    if missing:
        sys.exit(f"{limit}: nothing said about {', '.join(missing)}\n{message[:1500]}")

    return costs


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="VES names the compiler.",
    )

    parser.add_argument("folder", type=pathlib.Path, help="empty folder for the projects")

    return parser.parse_args()


def main():
    folder = read_arguments().folder
    costs = {limit: read_costs(folder, limit) for limit in LIMITS}
    rows = [
        {"call": call, "about": about, **{limit: costs[limit][name] for limit in LIMITS}}
        for name, (call, about) in CALLS.items()
    ]

    (HERE.parent / "library_cost.json").write_text(json.dumps(rows, indent=1) + "\n")

    for row in rows:
        print(row)


if __name__ == "__main__":
    main()
