#!/usr/bin/env python3
"""Asks the build what library calls cost at most on an STM32F405 and writes library_cost.json.

usage: VES=/path/to/ves python3 bench/library_cost/measure.py EMPTY_FOLDER

Each call stands in a function whose limit is too low. The build then names the true one. The
program is built once for cycles and once for bytes of stack.
"""

import json
import os
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ["VES"]
BOARD = HERE.parent.parent / "cases" / "chip" / "build.ves"
NAMES = {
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
    "sine_of": ("Float32::sine", "Gives the sine of an angle"),
}
SAID = re.compile(r"^error\[V042[04]\]: (\w+) (?:can take|needs|takes) ([\d,]+) ", re.M)


def ask(base, limit):
    folder = base / limit
    (folder / "src").mkdir(parents=True)
    (folder / "build.ves").write_text(BOARD.read_text())
    text = (HERE / "main.ves").read_text().replace("LIMIT 1", f"{limit} 1")
    (folder / "src" / "main.ves").write_text(text)
    done = subprocess.run([VES, "build", folder, "all"], capture_output=True, text=True)
    said = done.stdout + done.stderr
    found = {name: int(count.replace(",", "")) for name, count in SAID.findall(said)}
    if limit == "stack":
        found = {name: found.get(name, 0) for name in NAMES}
    missing = [name for name in NAMES if name not in found]
    if missing:
        sys.exit(f"{limit}: nothing said about {', '.join(missing)}\n{said[:1500]}")
    return found


def main():
    base = pathlib.Path(sys.argv[1])
    held = {limit: ask(base, limit) for limit in ("cycles", "stack")}
    rows = [
        {"call": call, "about": about, **{limit: held[limit][name] for limit in held}}
        for name, (call, about) in NAMES.items()
    ]
    (HERE.parent / "library_cost.json").write_text(json.dumps(rows, indent=1) + "\n")
    for row in rows:
        print(row)


if __name__ == "__main__":
    main()
