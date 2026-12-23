#!/usr/bin/env python3
"""Tries the sentences in guide/facts."""

import argparse
import pathlib
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

from ves_projects import (
    BOARD_BUILD,
    LINUX_BUILD,
    ROOT,
    build_listings,
    build_project,
    run_project,
    write_project,
)

PRINTER = """

reactor Printer {
    owns out: Stdout = stdout

    on start {
        shown(out)
        Linux::exit(0)
    }
}"""


def read_facts(path):
    """Each sentence of a chapter with the wanted result, the proof level and the program."""

    for entry in re.split(r"^=== ", path.read_text(), flags=re.M)[1:]:
        sentence, result, program = entry.split("\n", 2)
        wanted, level = re.match(
            r"(.*?)(?:; (Flow|Errors|Contracts|Timing))?$",
            result,
        ).groups()

        yield {
            "chapter": path.stem,
            "sentence": sentence,
            "wanted": wanted,
            "level": level or "Errors",
            "program": program.strip("\n"),
        }


def print_text(program):
    """What a program prints on one line, or the first line of what the build says."""

    with tempfile.TemporaryDirectory() as temporary:
        folder = pathlib.Path(temporary)
        write_project(folder, LINUX_BUILD, {"main.ves": program + PRINTER + "\n"})
        code, message = build_project(folder)

        if code:
            return message.split("\n")[0]

        return " / ".join(run_project(folder).split("\n")).strip(" /")


def describe_build(program, build):
    code, errors, _ = build_listings([program], build)

    if code == 0:
        return "builds"

    if not errors:
        return "stops with no code"

    error_code, message, _, line = errors[0]

    return f"stops {error_code} ({message}, line {line})"


def is_wanted(result, wanted):
    if wanted.startswith("says "):
        return wanted.removeprefix("says ") in result

    return result == wanted or result.startswith(wanted + " ")


def find_fault(fact):
    """What is wrong with a sentence, or nothing if it holds."""
    chapter = (ROOT / "guide" / f"{fact['chapter']}.md").read_text()
    wanted = fact["wanted"]

    if fact["sentence"] not in chapter:
        return "is not in the chapter"

    if wanted.startswith("prints"):
        text = print_text(fact["program"])

        return "" if text == wanted[7:] else f"wanted {wanted}, found {text}"

    level = f"proof = {fact['level']}"
    results = [
        describe_build(fact["program"], build.replace("proof = Errors", level))
        for build in (LINUX_BUILD, BOARD_BUILD)
    ]

    if any(is_wanted(result, wanted) for result in results):
        return ""

    return f"wanted {wanted}, found {' and '.join(results)}"


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("chapters", nargs="*", help="chapters to try; all without them")

    return parser.parse_args()


def main():
    chapters = read_arguments().chapters
    facts = [
        fact
        for path in sorted((ROOT / "guide" / "facts").glob("*.txt"))
        if not chapters or path.stem in chapters
        for fact in read_facts(path)
    ]

    with ThreadPoolExecutor(3) as pool:
        faults = list(pool.map(find_fault, facts))

    for fact, fault in zip(facts, faults):
        if fault:
            print(f"{fact['chapter']}: {fact['sentence']}\n    {fault}")

    print(f"{faults.count('')} of {len(facts)} sentences hold")
    sys.exit(any(faults))


if __name__ == "__main__":
    main()
