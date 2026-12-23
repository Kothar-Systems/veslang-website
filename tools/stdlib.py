#!/usr/bin/env python3
"""python3 tools/stdlib.py VESLANG_FOLDER [--check] writes or compares data/library.json."""

import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SUITES = {
    "Math", "Random", "Net", "Alph", "Crypto", "Signal", "Telemetry", "Encoding", "Modbus",
}


def git(folder, *words):
    return subprocess.run(["git", "-C", folder, *words], capture_output=True, text=True).stdout


def modules(folder):
    """Every name a program can put before :: in the last commit."""
    found = git(folder, "grep", "-hoE", r"^(module|driver|device) [A-Z][A-Za-z0-9:]*", "HEAD", "--",
                "core", "stdlib", "chips")
    names = {line.split()[1].rstrip(":") for line in found.splitlines()}
    suites = {name.split("::")[0] for name in names} & SUITES
    told = git(folder, "show", "HEAD:docs/reference.md")
    names |= set(re.findall(r"\b([A-Z]\w+)::[a-z]", told))
    chips = git(folder, "grep", "-hE", r"^    ([A-Z]\w*::\w+\(|\w+: [A-Z]\w* at 0x)", "HEAD", "--",
                "chips")
    names |= set(re.findall(r"^    (?:\w+: )?([A-Z]\w*)(?:::| at )", chips, re.M))

    return names | suites


def drafts(folder):
    """The modules that lie in the working folder, in a commit or not."""
    files = [path for name in ("core", "stdlib") for path in (folder / name).rglob("*.ves")]

    return {name for path in files
            for name in re.findall(r"^module ([A-Z][A-Za-z0-9:]*)", path.read_text(), re.M)}


def families(plan):
    for part in re.split(r"^## ", plan, flags=re.M)[1:]:
        title, body = part.split("\n", 1)
        rows = []

        for line in body.splitlines():
            cells = [cell.strip() for cell in line.strip().strip("|").split("|")]

            if len(cells) == 4 and re.fullmatch(r"`\w+`(, `\w+`)*", cells[0]):
                named, today = (re.findall(r"`([\w:]+)`", cells[at]) for at in (0, 3))
                rows.append((named, cells[1], today))

        if rows:
            yield title, rows


def read_words():
    return json.loads((ROOT / "data" / "library_words.json").read_text())


def planned_rows(plan, words, there, begun):
    """Sorts the names of the plan into families that are there and names still to come."""
    families_there, coming = [], []

    for title, rows in families(plan):
        held = []

        for named, does, today in rows:
            word = words["modules"].get(named[0], {})
            does = word.get("does", does[0].upper() + does[1:])
            used = [name for name in named if name in there]
            used = used or [name for name in today if name in there]

            if used:
                links = {part: word.get(part, "") for part in ("link", "functions")}
                held.append({"name": " ".join(used), "does": does, **links})
            else:
                started = next((name for name in named + today if name in begun), None)
                coming.append(
                    {"name": started or named[0], "does": does, "planned": not started}
                )

        title = words["titles"].get(title, title)
        held = words["more"].get(title, []) + held

        if held:
            families_there.append({"title": title, "rows": held})

    return families_there, coming


def plan_faults(plan, words):
    """Names whose words stand for a text the plan has changed or dropped."""
    told = {named[0]: does for _, rows in families(plan) for named, does, _ in rows}
    changed = [
        f"{name} says something else in the plan: {told[name]}"
        for name, word in words["modules"].items()
        if name in told and word.get("was", told[name]) != told[name]
    ]
    gone = [f"the plan has no {name} any more" for name in words["modules"] if name not in told]

    return changed + gone


def missing_names(words, there):
    """Names that a page uses and the last commit lacks."""
    groups = json.loads((ROOT / "data" / "tasks.json").read_text())
    used = [name for group in groups for _, _, names in group["tasks"] for name in names.split()]
    used += [row["name"] for rows in words["more"].values() for row in rows]
    missing = [name for name in used if name[0].isupper() and name not in there]

    return [f"{name} is not in the last commit" for name in missing]


def gather(folder):
    words = read_words()
    plan = (folder / "reports" / "Stdlib modules.md").read_text()
    there, coming = planned_rows(plan, words, modules(folder), drafts(folder))
    faults = plan_faults(plan, words) + missing_names(words, modules(folder))

    return {"there": there, "coming": coming}, faults


def names(library):
    return {name for family in library["there"] for row in family["rows"]
            for name in row["name"].split()}


def main():
    library, faults = gather(pathlib.Path(sys.argv[1]))
    path = ROOT / "data" / "library.json"
    old = json.loads(path.read_text()) if path.exists() else {"there": [], "coming": []}
    print("new in the library:", ", ".join(sorted(names(library) - names(old))) or "nothing")
    print("gone or renamed:", ", ".join(sorted(names(old) - names(library))) or "nothing")

    for fault in faults:
        print("fault:", fault)

    if "--check" in sys.argv:
        sys.exit(1 if faults or library != old else 0)

    path.write_text(json.dumps(library, indent=1, ensure_ascii=False) + "\n")
    print(len(names(library)), "there,", len(library["coming"]), "to come")
    sys.exit(1 if faults else 0)


if __name__ == "__main__":
    main()
