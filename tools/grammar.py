#!/usr/bin/env python3
"""Reads every listing of the guide by the rules of the grammar page."""

import re
import sys
from concurrent.futures import ProcessPoolExecutor

from grammar_parser import ROOT, follow_rules, read_rules
from grammar_tokens import read_tokens
from guide_listings import find_chapters, read_listings

FORM_ERROR = "V0110"
REFUSED = {"cases/thruster/stop.ves"}
RULES = read_rules((ROOT / "guide" / "grammar.md").read_text())


def find_guide_listings():
    """Each listing with its name and whether the build stops it for its form."""

    for chapter_path in find_chapters():
        for options, source in read_listings(chapter_path):
            if source.strip():
                yield chapter_path.name, source, f"stop={FORM_ERROR}" in options


def find_programs():
    for pattern in ("programs/**/*.ves", "cases/**/*.ves", "bench/**/six.ves"):
        for path in sorted(ROOT.glob(pattern)):
            name = str(path.relative_to(ROOT))
            yield name, path.read_text().rstrip("\n"), name in REFUSED


def count_open_brackets(line):
    unquoted = re.sub(r'"(?:\\.|[^"\\])*"', "", line)
    opened = sum(unquoted.count(bracket) for bracket in "([{")
    closed = sum(unquoted.count(bracket) for bracket in ")]}")

    return opened - closed


def split_items(source):
    """The items of a file one by one, so a long file takes no longer than its parts."""
    items = []
    item_lines = []
    depth = 0
    is_doc = False

    for line in source.split("\n"):
        item_lines.append(line)
        is_doc ^= line.count('"""') == 1

        if not is_doc:
            depth += count_open_brackets(line)

        if not line.strip() and depth == 0 and not is_doc:
            items.append("\n".join(item_lines))
            item_lines = []

    items.append("\n".join(item_lines))

    return [item for item in items if item.strip()]


def join_texts(tokens):
    return " ".join(text for _, text in tokens).strip()


def find_unread_place(source):
    """Where the rules stop reading, or nothing if they read the whole source."""

    for item in split_items(source):
        tokens = read_tokens(item)
        count, is_whole = follow_rules(RULES, "file", tokens)

        if not is_whole:
            before = join_texts(tokens[max(0, count - 8):count])
            after = join_texts(tokens[count:count + 5])

            return f"read {before!r} and then met {after!r}"

    return ""


def find_fault(listing):
    name, source, is_wrong = listing
    unread_place = find_unread_place(source)

    if is_wrong:
        return "" if unread_place else f"{name}: the rules take a listing that the build refuses"

    return f"{name}: {unread_place}" if unread_place else ""


def main():
    listings = [*find_guide_listings(), *find_programs()]

    with ProcessPoolExecutor(4) as pool:
        faults = [fault for fault in pool.map(find_fault, listings, chunksize=4) if fault]

    print("\n".join(faults))
    print(f"{len(listings)} listings, {len(faults)} that the grammar page does not read")
    sys.exit(bool(faults))


if __name__ == "__main__":
    main()
