#!/usr/bin/env python3
"""Writes data/library.json from the plan of the library and the last commit of the compiler."""

import argparse
import json
import pathlib
import sys

from library_modules import read_committed_names, read_draft_names
from library_plan import find_plan_faults, read_families

DATA = pathlib.Path(__file__).resolve().parent.parent / "data"
LIBRARY = DATA / "library.json"


def read_words():
    return json.loads((DATA / "library_words.json").read_text())


def read_library():
    if not LIBRARY.exists():
        return {"there": [], "coming": []}

    return json.loads(LIBRARY.read_text())


def find_present_names(row, committed):
    planned_names, _, present_names = row

    return (
        [name for name in planned_names if name in committed]
        or [name for name in present_names if name in committed]
    )


def describe_module(row, words):
    planned_names, purpose, _ = row
    word = words["modules"].get(planned_names[0], {})

    return word.get("does", purpose[0].upper() + purpose[1:])


def make_present_row(row, names, words):
    planned_names, _, _ = row
    word = words["modules"].get(planned_names[0], {})

    return {
        "name": " ".join(names),
        "does": describe_module(row, words),
        "link": word.get("link", ""),
        "functions": word.get("functions", ""),
    }


def make_coming_row(row, drafts, words):
    planned_names, _, present_names = row
    draft = next((name for name in planned_names + present_names if name in drafts), None)

    return {
        "name": draft or planned_names[0],
        "does": describe_module(row, words),
        "planned": not draft,
    }


def sort_plan(plan, words, committed, drafts):
    """Sorts the names of the plan into families that are there and names still to come."""
    present_families = []
    coming = []

    for plan_title, plan_rows in read_families(plan):
        present_rows = []

        for row in plan_rows:
            names = find_present_names(row, committed)

            if names:
                present_rows.append(make_present_row(row, names, words))
            else:
                coming.append(make_coming_row(row, drafts, words))

        title = words["titles"].get(plan_title, plan_title)
        present_rows = words["more"].get(title, []) + present_rows

        if present_rows:
            present_families.append({"title": title, "rows": present_rows})

    return {"there": present_families, "coming": coming}


def find_missing_names(words, committed):
    """Names that a page uses and the last commit lacks."""
    groups = json.loads((DATA / "tasks.json").read_text())
    used = [name for group in groups for _, _, names in group["tasks"] for name in names.split()]
    used += [row["name"] for rows in words["more"].values() for row in rows]
    missing = [name for name in used if name[0].isupper() and name not in committed]

    return [f"{name} is not in the last commit" for name in missing]


def list_names(library):
    return {
        name
        for family in library["there"]
        for row in family["rows"]
        for name in row["name"].split()
    }


def print_changes(library, old_library):
    names = list_names(library)
    old_names = list_names(old_library)

    print("new in the library:", ", ".join(sorted(names - old_names)) or "nothing")
    print("gone or renamed:", ", ".join(sorted(old_names - names)) or "nothing")


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=pathlib.Path, help="the folder of the compiler")
    parser.add_argument(
        "--check",
        action="store_true",
        help="compare data/library.json and leave it as it is",
    )

    return parser.parse_args()


def main():
    arguments = read_arguments()
    folder = arguments.folder
    plan = (folder / "reports" / "Stdlib modules.md").read_text()
    words = read_words()
    committed = read_committed_names(folder)

    library = sort_plan(plan, words, committed, read_draft_names(folder))
    old_library = read_library()
    print_changes(library, old_library)

    faults = find_plan_faults(plan, words) + find_missing_names(words, committed)

    for fault in faults:
        print("fault:", fault)

    if arguments.check:
        sys.exit(1 if faults or library != old_library else 0)

    LIBRARY.write_text(json.dumps(library, indent=1, ensure_ascii=False) + "\n")
    print(len(list_names(library)), "there,", len(library["coming"]), "to come")
    sys.exit(1 if faults else 0)


if __name__ == "__main__":
    main()
