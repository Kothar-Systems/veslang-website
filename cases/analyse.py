#!/usr/bin/env python3
"""Runs three checkers of C on each bug and prints their warnings."""

import pathlib
import re
import subprocess

HERE = pathlib.Path(__file__).resolve().parent

CHECKERS = {
    "GCC -fanalyzer": ["gcc", "-std=c11", "-O2", "-fanalyzer", "-c", "-o", "/dev/null"],
    "Clang's analyzer": ["clang", "--analyze", "-std=c11", "-o", "/dev/null"],
    "clang-tidy": ["clang-tidy", "--quiet", "--checks=-*,bugprone-*,cert-*,misc-*"],
}

LAST_ARGUMENTS = {"clang-tidy": ["--", "-std=c11"]}


def find_warnings(checker, source):
    """Each warning once, with its line."""
    command = [*CHECKERS[checker], str(source), *LAST_ARGUMENTS.get(checker, [])]
    done = subprocess.run(command, capture_output=True, text=True)
    warnings = re.findall(r":(\d+):\d+: warning: (.*)", done.stdout + done.stderr)

    return dict.fromkeys(warnings)


def main():
    for source in sorted(HERE.glob("*/bug.c")):
        for checker in CHECKERS:
            for line, warning in find_warnings(checker, source):
                print(f"{source.parent.name}, line {line}, {checker}: {warning}")


if __name__ == "__main__":
    main()
