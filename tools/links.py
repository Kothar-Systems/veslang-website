#!/usr/bin/env python3
"""Checks that each link and picture of the built pages leads to something."""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAGE_PLACES = ("*.html", "guide/*.html", "results/*.html")
ADDRESS = re.compile(r'(?:href|src|poster|data-(?:src|big|small|wide|tall|index))="([^"]+)"')
OUTSIDE = re.compile(r"https?:|mailto:|data:")
ANCHOR = re.compile(r'\bid="([^"]+)"')


def read_pages():
    """The text of each page. 404.html is left out, since its links hold for the live address."""
    paths = [path for place in PAGE_PLACES for path in sorted(ROOT.glob(place))]

    return {path: path.read_text() for path in paths if path.name != "404.html"}


def find_target(page_path, address):
    """The file that an address leads to, and the place in it."""
    file, _, place = address.partition("#")
    file_name = file.split("?")[0]

    return (page_path.parent / file_name).resolve() if file_name else page_path, place


def is_dead(target_path, place, anchors):
    if not target_path.exists():
        return True

    return bool(place) and target_path in anchors and place not in anchors[target_path]


def list_inner_addresses(pages):
    return [
        (path, address)
        for path, text in pages.items()
        for address in ADDRESS.findall(text)
        if not OUTSIDE.match(address)
    ]


def main():
    pages = read_pages()
    anchors = {path: set(ANCHOR.findall(text)) for path, text in pages.items()}
    addresses = list_inner_addresses(pages)

    dead_links = [
        f"{path.relative_to(ROOT)}: {address}"
        for path, address in addresses
        if is_dead(*find_target(path, address), anchors)
    ]

    for link in dead_links:
        print(link)

    print(f"{len(addresses)} links, {len(dead_links)} dead")
    sys.exit(bool(dead_links))


if __name__ == "__main__":
    main()
