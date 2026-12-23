#!/usr/bin/env python3
"""Reads the plan of the standard library and writes data/library.json for the pages that list it.

usage: python3 tools/stdlib.py VESLANG_FOLDER [--check]

The plan is reports/Stdlib modules.md, with a table of names under each family. A page names a
module as the last commit has it: by its planned name once that builds, by its older name until
then. A name the commit lacks is being written when the working folder has a file for it, and
planned otherwise. data/library_words.json holds functions, links and plainer words. With --check
nothing is written, and a difference stops with 1.
"""

import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SUITES = {"Math", "Random", "Net", "Alph", "Crypto"}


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


def gather(folder):
    words = json.loads((ROOT / "data" / "library_words.json").read_text())
    there, begun = modules(folder), drafts(folder)
    known, faults = set(), []
    out = {"there": [], "coming": []}
    for title, rows in families((folder / "reports" / "Stdlib modules.md").read_text()):
        held = []
        for named, does, today in rows:
            name = named[0]
            known.add(name)
            word = words["modules"].get(name, {})
            if "was" in word and word["was"] != does:
                faults.append(f"{name} says something else in the plan: {does}")
            does = word.get("does", does[0].upper() + does[1:])
            used = [one for one in named if one in there] or [one for one in today if one in there]
            if used:
                held.append({"name": " ".join(used), "does": does, "link": word.get("link", ""),
                             "functions": word.get("functions", "")})
            else:
                started = next((one for one in named + today if one in begun), None)
                out["coming"].append({"name": started or name, "does": does,
                                      "planned": not started})
        title = words["titles"].get(title, title)
        held = words["more"].get(title, []) + held
        if held:
            out["there"].append({"title": title, "rows": held})
    known_titles = {family["title"] for family in out["there"]}
    for title, rows in words["more"].items():
        if title not in known_titles:
            out["there"].append({"title": title, "rows": rows})
        faults += [f"{row['name']} is not in the last commit" for row in rows
                   if row["name"][0].isupper() and row["name"] not in there]
    for group in json.loads((ROOT / "data" / "tasks.json").read_text()):
        for text, _, used in group["tasks"]:
            faults += [f"{name}, for {text!r}, is not in the last commit"
                       for name in used.split() if name[0].isupper() and name not in there]
    for row in words["coming"]:
        out["coming"].append({**row, "planned": row["name"] not in begun})
        if row["name"] in there:
            faults.append(f"{row['name']} is in the library, so library_words.json can let it go")
    faults += [f"the plan has no {name} any more" for name in words["modules"] if name not in known]
    return out, faults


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
