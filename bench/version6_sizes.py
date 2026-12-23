#!/usr/bin/env python3
"""Measures the size of the version 6 compiler, of its library and of a hello program.

usage: VES=/path/to/ves python3 bench/version6_sizes.py WORK
"""

import json
import os
import pathlib
import subprocess
import sys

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


def main():
    work = pathlib.Path(sys.argv[1])
    hello = folder_for(work, "hello", {"main.ves": HELLO})
    subprocess.run([VES, "build", hello], check=True, capture_output=True)
    said = subprocess.run([hello / "build" / "program"], capture_output=True, text=True).stdout
    assert said == "Hello\n", said
    beside = pathlib.Path(VES).resolve().parent.parent
    files = [
        f.stat().st_size
        for name in ("core", "stdlib", "targets", "boards", "chips")
        for f in (beside / name).rglob("*.ves")
    ]
    found = {
        "compiler": pathlib.Path(VES).stat().st_size,
        "library": sum(files),
        "hello": (hello / "build" / "program").stat().st_size,
    }
    (HERE / os.environ.get("OUT", "version6_sizes.json")).write_text(json.dumps(found) + "\n")
    print(found)


if __name__ == "__main__":
    main()
