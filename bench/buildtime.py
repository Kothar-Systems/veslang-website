#!/usr/bin/env python3
"""Times the build of the twelve jobs for x86-64 with six compilers and writes buildtime.json.

usage: VES=/path/to/ves python3 bench/buildtime.py EMPTY_FOLDER

The compilers take turns, so other programs on the computer slow each of them alike. Each time is
processor time, the best of three rounds.
"""

import json
import pathlib
import resource
import subprocess
import sys

import expect
import run
from version6_sizes import HERE, VES, folder_for

MODES = ("GCC -O2", "Clang -O2", "opt-level=3", "GNAT -O2")


def spent():
    use = resource.getrusage(resource.RUSAGE_CHILDREN)
    return use.ru_utime + use.ru_stime


def build_ves(folders):
    for folder in folders:
        subprocess.run([VES, "build", folder], check=True, capture_output=True)


def build_others(work, kind):
    for job in run.JOBS:
        run.build(work, "x86-64", kind, job)


def main():
    base = pathlib.Path(sys.argv[1])
    start = (HERE / "start" / "six.ves").read_text()
    folders = [
        folder_for(
            base,
            f"ves-{job.__name__}",
            {"main.ves": start, "job.ves": (HERE / job.__name__ / "six.ves").read_text()},
        )
        for job in expect.ALL
    ]
    kinds = [kind for kind in run.KINDS if kind[1] in MODES]
    times = {}
    for turn in range(3):
        work = base / f"round-{turn}"
        work.mkdir(parents=True)
        run.ada_runtime(work)
        run.start_build(work, "x86-64", 1)
        before = spent()
        build_ves(folders)
        times.setdefault("Ves", []).append(spent() - before)
        for kind in kinds:
            before = spent()
            build_others(work, kind)
            times.setdefault(f"{kind[0]} {kind[1]}", []).append(spent() - before)
    found = {name: round(min(held), 3) for name, held in times.items()}
    (HERE / "buildtime.json").write_text(json.dumps(found) + "\n")
    print(found)


if __name__ == "__main__":
    main()
