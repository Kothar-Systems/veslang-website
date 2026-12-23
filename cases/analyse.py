#!/usr/bin/env python3
"""python3 cases/analyse.py runs three checkers of C on each bug and prints their warnings."""

import pathlib
import re
import subprocess

HERE = pathlib.Path(__file__).resolve().parent
CHECKERS = {
    "GCC -fanalyzer": ["gcc", "-std=c11", "-O2", "-fanalyzer", "-c", "-o", "/dev/null"],
    "Clang's analyzer": ["clang", "--analyze", "-std=c11", "-o", "/dev/null"],
    "clang-tidy": ["clang-tidy", "--quiet", "--checks=-*,bugprone-*,cert-*,misc-*"],
}


def warn(command, source):
    after = ["--", "-std=c11"] if command[0] == "clang-tidy" else []
    done = subprocess.run([*command, str(source), *after], capture_output=True, text=True)

    return re.findall(r":(\d+):\d+: warning: (.*)", done.stdout + done.stderr)


def main():
    for source in sorted(HERE.glob("*/bug.c")):
        for name, command in CHECKERS.items():
            for line, words in dict.fromkeys(warn(command, source)):
                print(f"{source.parent.name}, line {line}, {name}: {words}")


if __name__ == "__main__":
    main()
