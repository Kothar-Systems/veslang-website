#!/usr/bin/env python3
"""Measures the version 6 compiler: the time to build the twelve jobs, its size and a hello program.

usage: VES=/path/to/ves python3 bench/version6_sizes.py WORK
"""

import json
import os
import pathlib
import resource
import subprocess
import sys

import expect
from run import size
from version6 import BUILD, HERE, VES

HELLO = """reactor Main {
    owns out: Stdout = stdout

    on start {
        Linux::write_bytes(out, "Hello\\n")
        Linux::exit(0)
    }
}
"""


def folder_for(work, name, files):
    folder = work / name
    (folder / "src").mkdir(parents=True, exist_ok=True)
    (folder / "build.ves").write_text(BUILD % "LinuxX86_64")
    for file, text in files.items():
        (folder / "src" / file).write_text(text)
    return folder


def spent():
    use = resource.getrusage(resource.RUSAGE_CHILDREN)
    return use.ru_utime + use.ru_stime


def main():
    work = pathlib.Path(sys.argv[1])
    main_text = (HERE / "start" / "six.ves").read_text()
    jobs = [
        folder_for(
            work,
            f"time-{job.__name__}",
            {"main.ves": main_text, "job.ves": (HERE / job.__name__ / "six.ves").read_text()},
        )
        for job in expect.ALL
    ]
    times = []
    for _ in range(3):
        before = spent()
        for folder in jobs:
            subprocess.run([VES, "build", folder], check=True, capture_output=True)
        times.append(spent() - before)
    hello = folder_for(work, "hello", {"main.ves": HELLO})
    subprocess.run([VES, "build", hello], check=True, capture_output=True)
    said = subprocess.run([hello / "build" / "program"], capture_output=True, text=True).stdout
    assert said == "Hello\n", said
    beside = pathlib.Path(VES).resolve().parent.parent
    files = [
        f.stat().st_size
        for name in ("library", "targets", "boards", "chips")
        for f in (beside / name).rglob("*.ves")
    ]
    found = {
        "build": round(min(times), 3),
        "compiler": pathlib.Path(VES).stat().st_size,
        "library": sum(files),
        "hello": size(hello / "build" / "program"),
    }
    (HERE / os.environ.get("OUT", "version6_sizes.json")).write_text(json.dumps(found) + "\n")
    print(found, [round(t, 3) for t in times])


if __name__ == "__main__":
    main()
