#!/usr/bin/env python3
"""Compares the reports that the guide prints with those of the compiler in VES."""

import pathlib
import re
import subprocess
import sys
import tempfile

from page_programs import PROGRAMS
from ves_projects import ROOT, VES, write_project

GUIDE = ROOT / "guide"
BOARD = ROOT / "cases" / "chip" / "build.ves"
PRINTED_REPORT = re.compile(r"^```text\n((?:Memory|Deadlines).*?)^```$", re.S | re.M)
STOPPED_LISTING = re.compile(r"^```ves stop=V0427:\d+\n(.*?)^```$", re.S | re.M)

FUNCTION_LINE = re.compile(
    r"^ +(?P<bytes>\d+) +(?P<stack>\d+)  \w+ +(?P<cycles>\d+|unknown)"
    r"(?:  (?P<proof>proven|untested))? +(?P<name>\S.*)$",
    re.M,
)


def read_receiver():
    return (PROGRAMS / "console.ves").read_text()


def read_blinky():
    """The listing of the guide with a deadline that it can keep."""
    listing = STOPPED_LISTING.search((GUIDE / "reactors.md").read_text()).group(1)

    return listing.replace("deadline 1us", "deadline 500us")


def write_report(source):
    with tempfile.TemporaryDirectory() as temporary:
        folder = pathlib.Path(temporary)
        write_project(folder, BOARD.read_text(), {"main.ves": source})
        done = subprocess.run([VES, "report", folder], capture_output=True, text=True, check=True)

    return done.stdout


def make_table_row(function):
    """A function of the report as the guide writes it into a table."""
    name = function["name"] if " schedule" in function["name"] else f"`{function['name']}`"
    cycles = ", ".join(filter(None, [function["cycles"], function["proof"]]))

    return f"| {name} | {function['bytes']} | {function['stack']} | {cycles} |"


def find_stale_lines(chapter, report):
    """The lines of the printed report and of its table that the compiler does not say."""
    text = (GUIDE / chapter).read_text()
    table_rows = {make_table_row(function) for function in FUNCTION_LINE.finditer(report)}
    printed_lines = PRINTED_REPORT.search(text).group(1).splitlines()
    printed_rows = re.findall(r"^\| .* \| \d+ \| \d+ \| .* \|$", text, re.M)

    stale_lines = [line for line in printed_lines if line not in report.splitlines()]

    return stale_lines + [row for row in printed_rows if row not in table_rows]


def main():
    reports = {
        "proofs.md": write_report(read_receiver()),
        "reactors.md": write_report(read_blinky()),
    }

    stale_lines = [
        f"{chapter}: {line}"
        for chapter, report in reports.items()
        for line in find_stale_lines(chapter, report)
    ]

    print("\n".join(stale_lines) or "both reports are as the compiler prints them")
    sys.exit(bool(stale_lines))


if __name__ == "__main__":
    main()
