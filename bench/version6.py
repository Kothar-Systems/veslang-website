#!/usr/bin/env python3
"""Counts the instructions that one round of each job takes in version 6 of Ves."""

import argparse
import json
import math
import os
import pathlib
import subprocess

from expect import JOBS, format_answer
from image_size import read_loaded_size
from project_folders import HERE, VES, write_job_project
from stored_results import read_gcc_counts
from tracing import TRACE, count_trace_lines

PLATFORMS = {
    "x86-64": ("LinuxX86_64", None),
    "rv64": ("LinuxRISCV64", "qemu-riscv64"),
    "sifive": ("LinuxRISCV32", "qemu-riscv32"),
    "stm32f405": ("LinuxThumb", "qemu-arm"),
    "raspi4": ("LinuxArm64", "qemu-aarch64"),
}


def run_with_limit(command):
    return subprocess.run(command, capture_output=True, text=True, timeout=120)


def count_run(program, emulator, rounds, note):
    """Gives the answer and the number of instructions of a run."""
    # A program does one round, and one more for each argument.
    arguments = [str(argument) for argument in range(2, rounds + 1)]

    if emulator is None:
        done = run_with_limit([os.environ["STEP"], program, *arguments])

        return done.stdout.strip(), int(done.stderr)

    done = run_with_limit([emulator, *TRACE, note, program, *arguments])

    return done.stdout.strip(), count_trace_lines(note)


def build_job(folder, target, job):
    """Builds a job, or raises the first line of what the build says."""
    write_job_project(folder, target, job)
    done = subprocess.run([VES, "build", folder], capture_output=True, text=True)

    if done.returncode:
        raise RuntimeError((done.stdout + done.stderr).strip().split("\n")[0])

    return folder / "build" / "program"


def measure_job(work_folder, platform, job):
    """The size of a job and its instructions in one round, without the start of the program."""
    target, emulator = PLATFORMS[platform]
    folder = work_folder / f"{platform}-{job}"
    program = build_job(folder, target, job)
    counts = []

    for rounds in (1, 3):
        answer, count = count_run(program, emulator, rounds, folder / "trace")
        wanted_answer = format_answer(job, rounds)

        if answer != wanted_answer:
            raise RuntimeError(f"{rounds} rounds gave {answer!r}, wanted {wanted_answer}")

        counts.append(count)

    return {
        "job": job,
        "platform": platform,
        "language": "Ves",
        "mode": "version 6",
        "bytes": read_loaded_size(program),
        "instructions": round((counts[1] - counts[0]) / 2),
    }


def measure_platform(work_folder, platform, jobs, gcc_counts):
    rows = []
    ratios = []

    for job in jobs:
        try:
            row = measure_job(work_folder, platform, job)
        except RuntimeError as fault:
            print(platform, job, fault)
            continue

        ratio = row["instructions"] / gcc_counts[job, platform]
        print(platform, job, row["instructions"], f"{ratio:.2f}", row["bytes"], flush=True)
        rows.append(row)
        ratios.append(ratio)

    if ratios:
        mean_ratio = math.prod(ratio ** (1 / len(ratios)) for ratio in ratios)
        print(f"{platform}: {len(ratios)} right, {mean_ratio:.2f} times GCC -O2")

    return rows


def store_rows(path, rows):
    """Writes the rows, and keeps the old ones of jobs that were not measured."""
    measured = {(row["job"], row["platform"]) for row in rows}
    old_rows = json.loads(path.read_text()) if path.exists() else []
    kept_rows = [row for row in old_rows if (row["job"], row["platform"]) not in measured]

    all_rows = sorted(rows + kept_rows, key=lambda row: (row["job"], row["platform"]))
    path.write_text(json.dumps(all_rows, indent=0) + "\n")


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="VES names the compiler and STEP the program that bench/tools/step.c builds. "
        "OUT names the file in bench for the results.",
    )

    parser.add_argument("work", type=pathlib.Path, help="folder for the projects")
    parser.add_argument("jobs", nargs="*", help="jobs to measure; all without them")

    return parser.parse_args()


def main():
    arguments = read_arguments()
    gcc_counts = read_gcc_counts()
    rows = []

    for platform in PLATFORMS:
        rows += measure_platform(
            arguments.work,
            platform,
            arguments.jobs or JOBS,
            gcc_counts,
        )

    store_rows(HERE / os.environ.get("OUT", "version6.json"), rows)


if __name__ == "__main__":
    main()
