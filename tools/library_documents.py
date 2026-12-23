"""Reads the modules and their calls from the library documents of the compiler."""

import re

MODULE_HEADS = {"crypto_reference.md": "##"}


def join_lines(text):
    return re.sub(r"\s*\n\s*", " ", text.strip())


def read_dash_entries(body):
    """Entries written as a list, with the signature in code and the rest behind a colon."""
    entries = []

    for item in re.findall(r"^- (`.*?)(?=\n- |\n\n|\Z)", body, re.M | re.S):
        match = re.match(r"(`+)(.*?)\1(?:: (.*))?$", join_lines(item), re.S)

        if match:
            entries.append([match.group(2).strip(), match.group(3) or ""])

    return entries


def read_block_entries(body):
    """Entries written as a block of code with a paragraph below it."""
    parts = re.split(r"^```\n(.*?)^```\n", body, flags=re.M | re.S)

    return [
        [code.rstrip("\n"), join_lines(words)] for code, words in zip(parts[1::2], parts[2::2])
    ]


def read_module(section):
    name, rest = section.split("\n", 1)
    body = re.split(r"^#+ ", rest, flags=re.M)[0]
    is_dashed = re.search(r"^- `", body, re.M)

    return {
        "name": name,
        "about": join_lines(re.split(r"^(?:- `|```)", body, flags=re.M)[0]),
        "entries": read_dash_entries(body) if is_dashed else read_block_entries(body),
    }


def read_modules(text, head):
    sections = re.split(rf"^{head} ", text, flags=re.M)[1:]
    modules = [read_module(section) for section in sections]

    return [module for module in modules if module["entries"]]


def read_chapter_modules(title, chapter):
    """The modules of a chapter, each with its chip if the chapter is about one."""
    modules = read_modules(chapter, "###")
    chip = re.match(r"The ((?:STM32|RP)\w+)$", title)

    return [{**module, "chip": chip.group(1)} for module in modules] if chip else modules


def read_document(path, titles):
    """The modules below the chapters with these titles, or all of them if there are none."""
    text = path.read_text()

    if titles is None:
        return read_modules(text, MODULE_HEADS.get(path.name, "###"))

    chapters = dict(
        section.split("\n", 1) for section in re.split(r"^## ", text, flags=re.M)[1:]
    )

    return [module for title in titles for module in read_chapter_modules(title, chapters[title])]
