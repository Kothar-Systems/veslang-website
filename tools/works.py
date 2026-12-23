#!/usr/bin/env python3
"""Reads the compiler's report of what works and writes works.json for the page of that name.

usage: python3 tools/works.py REPORT "23 December 2026, 06:30"

It takes every table whose heads are Part, Works on, Proven by and Missing, in any order. Size and
speed stand on the benchmarks page, so their rows are left out. works_edits.json puts some cells in
plainer words, each beside the text it stands for.
"""

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
HEADS = ["part", "works on", "proven by", "missing"]
NOTHING = {"", "none", "nothing", "no"}
INSIDE = re.compile(r"tests/|reports/|\d\d:\d\d|full test|[Nn]o report|`\w+\.py`|\bB\d+\b|\(\d\d\)")
NAMES = {
    "Programs that build and should be refused": "Refusing wrong programs",
    "Machine code that computes something wrong": "Right machine code",
    "`ves test`, `ves debug`, `ves trace`, `ves replay`, `ves costs`, `ves import`, `ves export`":
        "`ves trace`, `ves replay`, `ves costs`, `ves import`, `ves export`",
}
MEASURED = ("Size with", "Instructions run", "Vector loops against")


def cells(line):
    return [cell.strip() for cell in re.split(r"(?<!\\)\|", line.strip().strip("|"))]


def rows(text):
    order = None
    for line in text.split("\n"):
        if not line.lstrip().startswith("|"):
            order = None
            continue
        held = cells(line)
        heads = [cell.lower().strip("*` ") for cell in held]
        if all(head in heads for head in HEADS):
            order = [heads.index(head) for head in HEADS]
        elif order and not set("".join(held)) <= set("-: "):
            yield {head: held[at] for head, at in zip(HEADS, order)}


def main():
    found = list(rows(pathlib.Path(sys.argv[1]).read_text()))
    if not found:
        sys.exit("no table with the heads Part, Works on, Proven by and Missing")
    edits = json.loads((ROOT / "data" / "works_edits.json").read_text())
    found = [row for row in found if not row["part"].startswith(MEASURED)]
    for row in found:
        for edit in edits:
            if row["part"] == edit["part"] and row[edit["field"]] == edit["was"]:
                edit["used"] = True
                row[edit["field"]] = edit["now"]
        row["part"] = NAMES.get(row["part"], row["part"])
        if row["missing"].lower().rstrip(".") in NOTHING:
            row["missing"] = ""
    raw = [row["part"] for row in found if INSIDE.search(" ".join(row.values()))]
    if raw:
        sys.exit("these parts hold notes of the compiler's team: " + "; ".join(raw))
    held = {"when": sys.argv[2], "rows": found}
    (ROOT / "data" / "works.json").write_text(json.dumps(held, indent=1) + "\n")
    stale = [edit for edit in edits if "used" not in edit]
    for edit in stale:
        print("the report changed:", edit["part"][:60], "/", edit["field"])
    if stale:
        sys.exit("works.json stays as it was, until works_edits.json fits the report")
    whole = sum(not row["missing"] for row in found)
    print(f"{len(found)} parts, {whole} with nothing missing")


if __name__ == "__main__":
    main()
