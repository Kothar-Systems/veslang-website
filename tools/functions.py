#!/usr/bin/env python3
"""python3 tools/functions.py DOCS_FOLDER writes data/functions.json from the library documents."""

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BOOKS = [
    ("calls-basics", "Basic calls", "Text, lists, time, memory and control.", [
        ("library.md", [
            "On every target", "Text, lists and queues", "Readings, control and dates",
        ]),
    ]),
    ("calls-math", "Math calls", "Numbers, numbers as text and random numbers.", [
        ("library.md", ["Numbers", "Numbers and text", "Random numbers"]),
    ]),
    ("calls-signals", "Signal and data calls", "Signals, encodings, Modbus and telemetry.", [
        ("library.md", ["Signals", "Encodings and Modbus"]), ("telemetry.md", None),
    ]),
    ("calls-chips", "Chip calls", "Pins, buses, DMA, sensors, Linux and single instructions.", [
        ("library.md", [
            "On a chip", "The STM32F405", "The RP2350", "Sensors", "A Linux process",
            "Instructions",
        ]),
    ]),
    ("calls-crypto", "Crypto calls", "Each module of the crypto library.", [
        ("crypto_reference.md", None),
    ]),
    ("calls-alph", "Alph calls", "Each module for links, networks and shared work.", [
        ("alph.md", None),
    ]),
]


def join_lines(text):
    return re.sub(r"\s*\n\s*", " ", text.strip())


def read_dashes(body):
    """Entries written as a list, with the signature in code and the rest behind a colon."""
    entries = []

    for line in re.findall(r"^- (`.*?)(?=\n- |\n\n|\Z)", body, re.M | re.S):
        match = re.match(r"(`+)(.*?)\1(?:: (.*))?$", join_lines(line), re.S)

        if match:
            entries.append([match.group(2).strip(), match.group(3) or ""])

    return entries


def read_blocks(body):
    """Entries written as a block of code with a paragraph below it."""
    parts = re.split(r"^```\n(.*?)^```\n", body, flags=re.M | re.S)

    return [
        [code.rstrip("\n"), join_lines(words)] for code, words in zip(parts[1::2], parts[2::2])
    ]


def read_modules(text, level):
    modules = []

    for part in re.split(rf"^{level} ", text, flags=re.M)[1:]:
        name, body = part.split("\n", 1)
        body = re.split(r"^#+ ", body, flags=re.M)[0]
        is_dashed = re.search(r"^- `", body, re.M)
        entries = read_dashes(body) if is_dashed else read_blocks(body)
        about = re.split(r"^(?:- `|```)", body, flags=re.M)[0]

        if entries:
            modules.append({"name": name, "about": join_lines(about), "entries": entries})

    return modules


def read_source(folder, file, titles):
    text = (folder / file).read_text()

    if titles is None:
        return read_modules(text, "##" if file == "crypto_reference.md" else "###")

    found = dict(
        part.split("\n", 1) for part in re.split(r"^## ", text, flags=re.M)[1:]
    )

    modules = []

    for title in titles:
        for module in read_modules(found[title], "###"):
            chip = re.match(r"The ((?:STM32|RP)\w+)$", title)
            modules.append({**module, "chip": chip.group(1)} if chip else module)

    return modules


def main():
    folder = pathlib.Path(sys.argv[1])
    books = []

    for slug, title, about, sources in BOOKS:
        modules = [
            module for file, titles in sources for module in read_source(folder, file, titles)
        ]
        prefix = "Crypto::" if slug == "calls-crypto" else ""

        for module in modules:
            module["name"] = prefix + module["name"]

        books.append({"slug": slug, "title": title, "about": about, "modules": modules})
        count = sum(len(module["entries"]) for module in modules)
        print(f"{title}: {len(modules)} modules, {count} calls")

    text = json.dumps(books, ensure_ascii=False, indent=0)
    (ROOT / "data" / "functions.json").write_text(text + "\n")


if __name__ == "__main__":
    main()
