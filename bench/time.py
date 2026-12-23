#!/usr/bin/env python3
"""Times one round of the twelve jobs on this computer and writes time.json, in nanoseconds.

usage: VES=/path/to/ves STEP=x python3 bench/time.py EMPTY_FOLDER [job ...]

Every build runs the same number of rounds and has to print the same answer. The builds take turns
on one processor, and the best of all turns counts. A run of one round is taken off.
"""

import json
import os
import pathlib
import subprocess
import sys
import time

import expect
import run
from version6_sizes import HERE, VES, folder_for

TURNS = 15
WORK = 80_000_000
MODES = ("GCC -O2", "GCC -O3", "Clang -O3", "opt-level=3", "GNAT -O2")


def ves_program(base, job):
    files = {
        "main.ves": (HERE / "start" / "timed.ves").read_text(),
        "job.ves": (HERE / job / "six.ves").read_text(),
    }
    folder = folder_for(base, f"ves-{job}", files)
    subprocess.run([VES, "build", folder], check=True, capture_output=True)
    return folder / "build" / "program"


def once(command):
    begin = time.perf_counter_ns()
    done = subprocess.run(command, capture_output=True, text=True, check=True)
    return time.perf_counter_ns() - begin, done.stdout.strip()


def main():
    base = pathlib.Path(sys.argv[1])
    base.mkdir(parents=True)
    cpus = os.environ.get("TURN_CPUS")
    if cpus:
        os.sched_setaffinity(0, {int(cpus.split(",")[0])})
    counted = {
        r["job"]: r["instructions"]
        for r in json.loads((HERE / "results.json").read_text())
        if r["platform"] == "x86-64" and r["language"] == "C" and r["mode"] == "GCC -O2"
    }
    kinds = [kind for kind in run.KINDS if kind[1] in MODES]
    run.ada_runtime(base)
    found = {}
    for job in sys.argv[2:] or [one.__name__ for one in expect.ALL]:
        rounds = WORK // counted[job]
        program = ves_program(base, job)
        commands = {"Ves": ([program, str(rounds)], [program, "1"])}
        for kind in kinds:
            commands[f"{kind[0]} {kind[1]}"] = (
                [run.build(base, "x86-64", kind, job, rounds)],
                [run.build(base, "x86-64", kind, job, 1)],
            )
        best, answers = {}, set()
        for _ in range(TURNS):
            for name, (many, one) in commands.items():
                spent, answer = once(many)
                answers.add(answer)
                least = once(one)[0]
                held = best.setdefault(name, [spent, least])
                held[:] = min(held[0], spent), min(held[1], least)
        assert len(answers) == 1, (job, answers)
        found[job] = {
            name: round((many - one) / (rounds - 1), 1) for name, (many, one) in best.items()
        }
        print(job, rounds, found[job], flush=True)
    if not sys.argv[2:]:
        (HERE / "time.json").write_text(json.dumps(found, indent=1) + "\n")


if __name__ == "__main__":
    main()
