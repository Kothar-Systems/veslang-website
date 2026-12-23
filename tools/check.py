#!/usr/bin/env python3
"""Compares each listing and grammar rule with the documents."""

import argparse
import pathlib
import re
import sys

from grammar_reference import find_grammar_faults
from guide_listings import find_chapters, read_listings, read_stop
from listing_form import ERROR_CODES, find_form_faults

ROOT = pathlib.Path(__file__).resolve().parent.parent


def find_guide_listings():
    for chapter_path in find_chapters():
        for options, source in read_listings(chapter_path):
            if source.strip():
                yield chapter_path.name, options, source


def find_programs():
    """The programs in files, with the stop that the page showing them asks for."""
    pages = "".join(page.read_text() for page in (ROOT / "pages").glob("*.html"))

    for path in sorted((ROOT / "programs").glob("**/*.ves")):
        stop = re.search(rf"\{{\{{ves {path.name}[^}}]*(stop=\S+?)\}}", pages)
        options = " " + stop.group(1) if stop else ""
        yield path.name, options, path.read_text().rstrip("\n")


def read_cases(docs):
    """The programs of the documents, each with the sentence behind it that says what happens."""
    cases = {}

    for match in re.finditer(r"```\n(.*?)\n```\n\n([^\n]*)", docs, re.S):
        source, sentence = match.groups()
        cases[source] = cases.get(source, "") + sentence

    return cases


def is_refused(options, sentence):
    return (
        not read_stop(options)
        and "stops with" in sentence
        and "It builds" not in sentence
    )


def print_verdict(name, options, sentence):
    """Prints how a listing stands to what the documents say of the same program."""
    stop = read_stop(options)

    if stop and sentence:
        code, line = stop
        is_same = f"stops with {code} at line {line}" in sentence
        print(f"{name}: {code} " + ("agrees" if is_same else f"BUT {sentence}"))
    elif stop:
        print(f"{name}: {stop[0]} is not a test of its own")
    elif is_refused(options, sentence):
        print(f"{name}: the documents refuse this listing: {sentence}")


def print_own_lines(name, source, known_lines):
    lines = [line.strip() for line in source.split("\n") if line.strip()]
    own_lines = [line for line in lines if line not in known_lines]

    if own_lines:
        print(f"{name}: {len(own_lines)} lines of its own, first {own_lines[0][:70]!r}")


def print_comparison(listings, cases, docs):
    known_lines = {line.strip() for line in docs.split("\n")}

    for name, options, source in listings:
        print_verdict(name, options, cases.get(source, ""))
        print_own_lines(name, source, known_lines)


def find_listing_faults(listings, cases):
    faults = []

    for name, options, source in listings:
        faults += [f"{name}: {fault}" for fault in find_form_faults(source, options)]

        if is_refused(options, cases.get(source, "")):
            faults.append(f"{name}: refused by the documents")

    return faults


def find_page_faults(docs):
    """What the pages of error codes and of the grammar lack beside the documents."""
    documented_codes = set(re.findall(r"^- (V\d{4}) ", docs, re.M))
    missing_codes = sorted(documented_codes - ERROR_CODES)
    code_faults = [f"errors.txt: {code} is missing" for code in missing_codes]

    return code_faults + [f"grammar.md: {fault}" for fault in find_grammar_faults(docs)]


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "documents",
        nargs="*",
        type=pathlib.Path,
        help="documents of the compiler; without them only the form of each listing is checked",
    )

    return parser.parse_args()


def main():
    arguments = read_arguments()
    docs = "\n".join(document.read_text() for document in arguments.documents)
    cases = read_cases(docs)
    listings = [*find_guide_listings(), *find_programs()]
    faults = find_listing_faults(listings, cases)

    if docs:
        print_comparison(listings, cases, docs)
        faults += find_page_faults(docs)

    for fault in faults:
        print(fault)

    print(f"{len(listings)} listings, {len(faults)} faults")
    sys.exit(bool(faults))


if __name__ == "__main__":
    main()
