#!/usr/bin/env python3
"""Writes data/works.json from the report of the compiler."""

import argparse
import json
import pathlib
import re
import sys

DATA = pathlib.Path(__file__).resolve().parent.parent / "data"
HEADS = ["part", "works on", "proven by", "missing"]
NOTHING = {"", "none", "nothing", "no"}

TEAM_NOTE = re.compile(
    r"tests/|reports/|\d\d:\d\d|full test|[Nn]o report|`\w+\.py`|\bB\d+\b|\(\d\d\)"
)

PART_NAMES = {
    "Programs that build and should be refused": "Refusing wrong programs",
    "Machine code that computes something wrong": "Right machine code",
    "`ves trace`: records every answer of the system to a Linux program, and `ves debug` runs from "
    "the file again, forwards and backwards":
        "`ves trace` keeps what a program reads, and `ves replay` runs it again",
}

MEASURED = ("Size with", "Instructions run", "Vector loops against")


def split_cells(line):
    return [cell.strip() for cell in re.split(r"(?<!\\)\|", line.strip().strip("|"))]


def read_rows(report):
    """The rows of each table that has all four heads, in any order."""
    columns = None

    for line in report.split("\n"):
        if not line.lstrip().startswith("|"):
            columns = None
            continue

        cells = split_cells(line)
        heads = [cell.lower().strip("*` ") for cell in cells]

        if all(head in heads for head in HEADS):
            columns = [heads.index(head) for head in HEADS]
        elif columns and not set("".join(cells)) <= set("-: "):
            yield {head: cells[column] for head, column in zip(HEADS, columns)}


def apply_edits(row, edits):
    """Puts the words of the site into a row and marks each edit that fits the report."""
    for edit in edits:
        if row["part"] == edit["part"] and row[edit["field"]] == edit["was"]:
            edit["used"] = True
            row[edit["field"]] = edit["now"]


def tidy_row(row):
    row["part"] = PART_NAMES.get(row["part"], row["part"])

    if row["missing"].lower().rstrip(".") in NOTHING:
        row["missing"] = ""


def refuse_team_notes(rows):
    parts = [row["part"] for row in rows if TEAM_NOTE.search(" ".join(row.values()))]

    if parts:
        sys.exit("these parts hold notes of the compiler's team: " + "; ".join(parts))


def refuse_stale_edits(edits):
    stale_edits = [edit for edit in edits if "used" not in edit]

    for edit in stale_edits:
        print("the report changed:", edit["part"][:60], "/", edit["field"])

    if stale_edits:
        sys.exit("works.json stays as it was, until works_edits.json fits the report")


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=pathlib.Path, help="the report on what works")
    parser.add_argument("date", help="the date of the report, as the page shows it")

    return parser.parse_args()


def main():
    arguments = read_arguments()
    rows = list(read_rows(arguments.report.read_text()))

    if not rows:
        sys.exit("no table with the heads Part, Works on, Proven by and Missing")

    edits = json.loads((DATA / "works_edits.json").read_text())
    rows = [row for row in rows if not row["part"].startswith(MEASURED)]

    for row in rows:
        apply_edits(row, edits)
        tidy_row(row)

    refuse_team_notes(rows)
    refuse_stale_edits(edits)

    works = {"when": arguments.date, "rows": rows}
    (DATA / "works.json").write_text(json.dumps(works, indent=1) + "\n")

    whole_count = sum(not row["missing"] for row in rows)
    print(f"{len(rows)} parts, {whole_count} with nothing missing")


if __name__ == "__main__":
    main()
