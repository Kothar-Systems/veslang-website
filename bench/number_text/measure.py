#!/usr/bin/env python3
"""Counts the instructions that turn numbers into text and back in four languages."""

import argparse
import json
import pathlib
import sys

from inputs import COUNT, make_inputs, read_bits, write_inputs
from programs import BUILDERS, READ_CALLS

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from commands import run_command  # noqa: E402
from image_size import read_loaded_size  # noqa: E402
from tracing import EMULATOR, count_instructions  # noqa: E402

FEW, MANY = 20, COUNT

JOBS = {
    1: "f32 to text", 2: "f64 to text", 3: "u64 to text",
    4: "text to f32", 5: "text to f64", 6: "text to u64",
}

EMPTY_JOB, ALL_JOBS = 0, 7


def is_right(job, lines, inputs):
    """Whether each text gives its number back, or each number is the nearest to its text."""

    if job == 1:
        return [read_bits(float(line), "f") for line in lines] == inputs["singles"]

    if job == 2:
        return [read_bits(float(line), "d") for line in lines] == inputs["doubles"]

    name = {3: "wholes", 4: "singles", 5: "doubles", 6: "wholes"}[job]

    return [int(line) for line in lines] == inputs[name]


def count_call(folder, language, job):
    """The mean instructions of a call, with those of the loop."""
    few, many = (
        count_instructions(BUILDERS[language](folder, job, count, False), folder / "trace")
        for count in (FEW, MANY)
    )

    return (many - few) / (MANY - FEW)


def measure_language(folder, language, inputs):
    """The mean instructions of each call, and the mean length of the texts of a float."""
    counts = {}

    for job, title in JOBS.items():
        program = BUILDERS[language](folder, job, MANY, True)
        lines = run_command([*EMULATOR, program]).split()[:MANY]
        counts[job] = count_call(folder, language, job)

        # In Ves the program that reads a text writes it first, so that part comes off.
        if language == "Ves" and job in READ_CALLS:
            _, _, write_job = READ_CALLS[job]
            counts[job] -= counts[write_job]

        row = {
            "job": title,
            "language": language,
            "instructions": round(counts[job]),
            "right": is_right(job, lines, inputs),
        }

        if job < 3:
            row["letters"] = round(sum(map(len, lines)) / MANY, 1)

        yield row


def measure_instructions(work_folder):
    rows = []

    for kind in ("any", "short"):
        folder = work_folder / kind
        folder.mkdir(parents=True)
        inputs = make_inputs(kind)
        write_inputs(folder, inputs)

        for language in BUILDERS:
            for row in measure_language(folder, language, inputs):
                rows.append({**row, "numbers": kind})
                print(rows[-1], flush=True)

    return rows


def measure_sizes(folder):
    """The bytes that all six calls add to a program with one number of each kind."""
    folder.mkdir()
    inputs = {name: cells[:1] for name, cells in make_inputs("any").items()}
    write_inputs(folder, inputs)
    rows = []

    for language, build in BUILDERS.items():
        empty_size, full_size = (
            read_loaded_size(build(folder, job, 1, False)) for job in (EMPTY_JOB, ALL_JOBS)
        )

        rows.append({"job": "all six", "language": language, "bytes": full_size - empty_size})
        print(rows[-1], empty_size, flush=True)

    return rows


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="VES names the compiler.",
    )

    parser.add_argument("folder", type=pathlib.Path, help="empty folder for the programs")

    return parser.parse_args()


def main():
    folder = read_arguments().folder
    rows = measure_instructions(folder) + measure_sizes(folder / "one")

    if not all(row.get("right", True) for row in rows):
        sys.exit("a wrong answer, so nothing is written")

    (HERE.parent / "number_text.json").write_text(json.dumps(rows, indent=1) + "\n")


if __name__ == "__main__":
    main()
