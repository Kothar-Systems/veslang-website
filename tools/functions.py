#!/usr/bin/env python3
"""Writes data/functions.json from the library documents."""

import argparse
import json
import pathlib

from library_documents import read_document

ROOT = pathlib.Path(__file__).resolve().parent.parent

BOOKS = [
    {
        "slug": "calls-basics",
        "title": "Basic calls",
        "about": "Text, lists, time, memory, control and patterns in text.",
        "sources": {
            "library.md": [
                "On every target", "Text, lists and queues", "Readings, control and dates",
            ],
            "pattern.md": None,
        },
    },
    {
        "slug": "calls-math",
        "title": "Math calls",
        "about": "Numbers, numbers as text and random numbers.",
        "sources": {"library.md": ["Numbers", "Numbers and text", "Random numbers"]},
    },
    {
        "slug": "calls-signals",
        "title": "Signal and data calls",
        "about": "Signals, encodings, Modbus and telemetry.",
        "sources": {"library.md": ["Signals", "Encodings and Modbus"], "telemetry.md": None},
    },
    {
        "slug": "calls-chips",
        "title": "Chip calls",
        "about": "Pins, buses, DMA, sensors, satellite receivers, Linux and single instructions.",
        "sources": {
            "library.md": [
                "On a chip", "The STM32F405", "The RP2350", "Sensors", "A Linux process",
                "Instructions",
            ],
            "nmea.md": None,
        },
    },
    {
        "slug": "calls-crypto",
        "title": "Crypto calls",
        "about": "Each module of the crypto library.",
        "prefix": "Crypto::",
        "sources": {"crypto_reference.md": None},
    },
    {
        "slug": "calls-alph",
        "title": "Alph calls",
        "about": "Each module for links, networks and shared work.",
        "sources": {"alph.md": None},
    },
]


def read_book(folder, book):
    prefix = book.get("prefix", "")
    modules = [
        {**module, "name": prefix + module["name"]}
        for file, titles in book["sources"].items()
        for module in read_document(folder / file, titles)
    ]

    return {
        "slug": book["slug"],
        "title": book["title"],
        "about": book["about"],
        "modules": modules,
    }


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=pathlib.Path, help="the docs folder of the compiler")

    return parser.parse_args()


def main():
    arguments = read_arguments()
    books = [read_book(arguments.folder, book) for book in BOOKS]

    for book in books:
        call_count = sum(len(module["entries"]) for module in book["modules"])
        print(f"{book['title']}: {len(book['modules'])} modules, {call_count} calls")

    text = json.dumps(books, ensure_ascii=False, indent=0)
    (ROOT / "data" / "functions.json").write_text(text + "\n")


if __name__ == "__main__":
    main()
