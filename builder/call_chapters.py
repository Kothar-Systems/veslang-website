"""The chapters of the guide with every call of the library."""

from builder.call_rows import make_call_rows
from builder.functions import BOOKS, find_call_name, name_module
from builder.highlight import highlight
from builder.words import make_slug, mark_code


def make_entry(signature, words, anchor):
    place = f' id="{anchor}"' if anchor else ""
    meaning = f"<dd>{mark_code(words)}</dd>" if words else ""

    return f'<div{place}><dt><code>{highlight(signature, "ves")}</code></dt>{meaning}</div>'


def make_entries(module):
    """Calls of one name share an anchor, which only the first of them carries."""
    entries = []
    used_anchors = set()

    for signature, words in module["entries"]:
        anchor = make_slug(f"{name_module(module)}-{find_call_name(signature)}")
        entries.append(make_entry(signature, words, "" if anchor in used_anchors else anchor))
        used_anchors.add(anchor)

    return "".join(entries)


def make_module(module):
    title = name_module(module)
    anchor = make_slug(title)
    breakable_title = title.replace("::", "::<wbr>")

    return (
        f'<h2 id="{anchor}"><a href="#{anchor}">{breakable_title}</a></h2>'
        f'<p>{mark_code(module["about"])}</p><dl class="entries">{make_entries(module)}</dl>'
    )


def make_call_chapter(book):
    titles = [name_module(module) for module in book["modules"]]

    return {
        "name": book["slug"],
        "title": book["title"],
        "about": f"{book['about']} Each entry shows how to call it.",
        "body": "".join(make_module(module) for module in book["modules"]),
        "sections": [(make_slug(title), title) for title in titles],
        "search_rows": make_call_rows(book),
    }


def make_call_chapters():
    return [make_call_chapter(book) for book in BOOKS]
