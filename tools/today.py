#!/usr/bin/env python3
"""Builds each listing of the guide and each program that a page shows as refused."""

import hashlib
import json
import pathlib
import re
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor

from guide_listings import find_chapters, read_listings, read_stop
from listing_verdicts import judge_listing
from page_programs import PROGRAMS, find_page_programs
from ves_projects import (
    BOARD_BUILD,
    LINUX_BUILD,
    ROOT,
    build_listings,
    build_project,
    run_project,
    write_project,
)

MAIN_FILES = ("board.ves", "test.ves")


def read_option(options, name):
    match = re.search(rf"\b{name}=(\S+)", options)

    return match.group(1) if match else None


def read_source(options, source):
    """The code of a listing, from its file if it names one."""
    place = read_option(options, "file")

    if not place:
        return source

    path = ROOT / place if "/" in place else PROGRAMS / place

    return path.read_text().rstrip("\n")


def read_settings(options):
    settings = f"proof = {read_option(options, 'level') or 'Errors'}"
    unprotected = read_option(options, "unprotected")

    if unprotected:
        settings += f",\n    unprotected = [{unprotected}]"

    return settings


def judge_build_file(source):
    """Tries a build.ves on a small program for the same system."""
    sample = "hex.ves" if "LinuxX86_64" in source else "blinky.ves"
    code, errors, _ = build_listings([(PROGRAMS / sample).read_text()], source)

    return {
        "verdict": "not yet" if code else "builds",
        "first": " ".join(errors[0][:2]) if errors else "",
    }


def read_program_files(folder, main_file):
    files = {
        path.name: path.read_text()
        for path in folder.glob("*.ves")
        if path.name not in MAIN_FILES
    }

    return {**files, "main.ves": (folder / main_file).read_text()}


def judge_program(name):
    """Builds a program of several files for the board and for Linux, and keeps what it prints."""
    program_folder = PROGRAMS / name

    for main_file, build in zip(MAIN_FILES, (BOARD_BUILD, LINUX_BUILD)):
        with tempfile.TemporaryDirectory() as temporary:
            folder = pathlib.Path(temporary)
            write_project(folder, build, read_program_files(program_folder, main_file))
            code, message = build_project(folder)

            if code:
                return {"verdict": "not yet", "first": message.split("\n")[0]}

            if main_file == "test.ves":
                (program_folder / "output.txt").write_text(run_project(folder))

    return {"verdict": "builds", "first": ""}


def judge_code(options, source, above):
    verdict, message, needs = judge_listing(
        source,
        above,
        read_stop(options),
        read_settings(options),
    )

    entry = {"verdict": verdict, "first": message}

    if verdict == "stops":
        entry.update(first="", says=message)

    if needs:
        entry["needs"] = needs

    return entry


def make_key(source):
    return hashlib.sha1(source.encode()).hexdigest()[:12]


def judge_chapter(chapter_path):
    """Tries the listings of one chapter in their order."""
    entries = {}
    above = []

    for options, page_source in read_listings(chapter_path):
        source = read_source(options, page_source)

        if not source.strip() or " shown" in options:
            continue

        program = read_option(options, "project")

        if "title=build.ves" in options:
            entry = judge_build_file(source)
        elif program:
            entry = judge_program(program)
        else:
            entry = judge_code(options, source, above)

            if not read_stop(options) and source not in above:
                above.append(source)

        if "needs" in entry:
            print(f"{chapter_path.stem:16} goes on from {', '.join(entry['needs'])}")

        entries[make_key(source)] = {"chapter": chapter_path.stem, **entry}

    return entries


def judge_refused_programs():
    return {
        make_key(source): {"chapter": path.stem, **judge_code(options, source, [])}
        for path, options, source in find_page_programs()
        if options
    }


def print_summary(entries):
    for entry in entries.values():
        if entry["verdict"] not in ("builds", "stops"):
            print(f'{entry["chapter"]:16} {entry["verdict"]:8} {entry["first"][:100]}')

    print(dict(Counter(entry["verdict"] for entry in entries.values())))


def main():
    entries = judge_refused_programs()

    with ThreadPoolExecutor(3) as pool:
        for chapter_entries in pool.map(judge_chapter, find_chapters()):
            entries.update(chapter_entries)

    (ROOT / "guide" / "today.json").write_text(json.dumps(entries, indent=1) + "\n")
    print_summary(entries)


if __name__ == "__main__":
    main()
