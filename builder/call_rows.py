"""The rows of the search for the modules and calls of the library."""

from builder.functions import find_call_name, name_module
from builder.search_row import make_search_row
from builder.words import make_slug

LONGEST_MEANING = 200


def make_module_rows(book, module):
    title = name_module(module)
    link = f"guide/{book['slug']}.html#{make_slug(title)}"
    rows = [make_search_row("module", book["title"], title, link, module["about"])]
    listed_calls = set()

    for signature, words in module["entries"]:
        call = find_call_name(signature)

        if call in listed_calls:
            continue

        listed_calls.add(call)
        rows.append(
            make_search_row(
                "call",
                title,
                f"{module['name']}::{call}",
                f"{link}-{make_slug(call)}",
                (words or signature)[:LONGEST_MEANING],
            )
        )

    return rows


def make_call_rows(book):
    return [row for module in book["modules"] for row in make_module_rows(book, module)]
