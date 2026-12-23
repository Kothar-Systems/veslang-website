"""The names and the addresses of the modules and calls of the library."""

import re

from builder.paths import DATA, read_json
from builder.words import make_slug

BOOKS = read_json(DATA / "functions.json")


def find_call_name(signature):
    """The name that an entry declares: of a type, a function or a value."""
    return re.match(r"(?:type )?([\w:]+)", signature).group(1).rstrip(":")


def name_module(module):
    """The name of a module, with its chip where each chip has a module of that name."""
    is_apart = "chip" in module and not module["name"].startswith("Chips::")

    return f"{module['name']} on the {module['chip']}" if is_apart else module["name"]


def list_call_addresses():
    """By the names of a module and a call, or "" for the module itself.
    Modules of several chips can share a name, and the first one keeps it."""
    addresses = {}

    for book in BOOKS:
        for module in book["modules"]:
            page = f"{book['slug']}.html"
            title = name_module(module)
            addresses.setdefault((module["name"], ""), f"{page}#{make_slug(title)}")

            for signature, _ in module["entries"]:
                call = find_call_name(signature)
                address = f"{page}#{make_slug(f'{title}-{call}')}"
                addresses.setdefault((module["name"], call), address)

    return addresses
