"""The pages with every call of the standard library."""

import re

from builder.highlight import highlight
from builder.paths import DATA, read_json
from builder.words import make_slug, mark_code

BOOKS = read_json(DATA / "functions.json")


def find_name(signature):
    """The name that an entry declares: of a type, a function or a value."""
    return re.match(r"(?:type )?([\w:]+)", signature).group(1).rstrip(":")


def make_entry(module, signature, words):
    anchor = make_slug(f"{module}-{find_name(signature)}")
    does = f"<dd>{mark_code(words)}</dd>" if words else ""
    code = highlight(signature, "ves")

    return f'<div id="{anchor}"><dt><code>{code}</code></dt>{does}</div>'


def name_module(module):
    """The name of a module, with its chip where each chip has its own."""
    is_apart = "chip" in module and not module["name"].startswith("Chips::")

    return f"{module['name']} on the {module['chip']}" if is_apart else module["name"]


def make_module(module):
    name = name_module(module)
    seen = set()
    entries = []

    for signature, words in module["entries"]:
        entry = make_entry(name, signature, words)
        anchor = re.match(r'<div id="([^"]+)"', entry).group(1)

        if anchor in seen:
            entry = entry.replace(f' id="{anchor}"', "", 1)

        seen.add(anchor)
        entries.append(entry)

    anchor = make_slug(name)

    return (
        f'<h2 id="{anchor}"><a href="#{anchor}">{name}</a></h2>'
        f'<p>{mark_code(module["about"])}</p><dl class="entries">{"".join(entries)}</dl>'
    )


def list_calls():
    """The address of each call, by the name of its module and its own."""
    places = {}

    for book in BOOKS:
        for module in book["modules"]:
            for signature, _ in module["entries"]:
                name = find_name(signature)
                anchor = make_slug(f"{name_module(module)}-{name}")
                places.setdefault((module["name"], name), f"{book['slug']}.html#{anchor}")

            anchor = make_slug(name_module(module))
            places.setdefault((module["name"], ""), f"{book['slug']}.html#{anchor}")

    return places


def make_call_chapters():
    """The books as chapters of the guide."""
    chapters = []

    for book in BOOKS:
        chapters.append({
            "name": book["slug"],
            "title": book["title"],
            "about": f"{book['about']} Each entry shows how to call it.",
            "body": "".join(make_module(module) for module in book["modules"]),
            "parts": [
                (make_slug(name_module(module)), name_module(module)) for module in book["modules"]
            ],
            "rows": make_rows(book),
        })

    return chapters


def make_rows(book):
    """One row of the search for each module and for each of its calls."""
    rows = []

    for module in book["modules"]:
        name = name_module(module)
        link = f"guide/{book['slug']}.html#{make_slug(name)}"
        rows.append(["module", book["title"], name, link, module["about"], ""])
        told = set()

        for signature, words in module["entries"]:
            call = find_name(signature)

            if call not in told:
                told.add(call)
                rows.append(["call", name, f"{module['name']}::{call}", f"{link}-{make_slug(call)}",
                             (words or signature)[:200], ""])

    return rows
