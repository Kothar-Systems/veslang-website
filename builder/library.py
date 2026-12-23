"""The directory of the standard library and the list of tasks."""

import re

from builder.functions import list_calls
from builder.paths import DATA, read_json
from builder.words import make_slug, mark_code

LIBRARY = read_json(DATA / "library.json")
CALLS = list_calls()


def list_families():
    """The families of the library with the suites first, then what is still to come."""
    families = sorted(LIBRARY["there"], key=lambda family: family["title"] != "Suites")

    for title, planned in (("Being written", False), ("Planned", True)):
        rows = [row for row in LIBRARY["coming"] if row["planned"] == planned]
        families.append({"title": title, "rows": rows})

    return [family for family in families if family["rows"]]


def link_module(row, up):
    names = row["name"].split()

    if row.get("link"):
        name = " ".join(f"<code>{one.replace('::', '::<wbr>')}</code>" for one in names)

        return f'<a href="{up}{row["link"]}">{name}</a>'

    return " ".join(
        f'<a href="{up}{CALLS[(one, "")]}"><code>{one.replace("::", "::<wbr>")}</code></a>'
        if (one, "") in CALLS else f"<code>{one.replace('::', '::<wbr>')}</code>"
        for one in names
    )


def link_call(module, name):
    """The name of a function, with a link to its entry where a page has one."""
    place = next(
        (CALLS[(one, name)] for one in module.split() if (one, name) in CALLS), None
    )
    code = f"<code>{name}</code>"

    return f'<a href="{place}">{code}</a>' if place else code


def make_directory():
    """Every module under its family, with what it does and its functions, for the guide."""
    out = []

    for family in list_families():
        rows = []

        for row in family["rows"]:
            names = row.get("functions", "").split()
            calls = " ".join(link_call(row["name"], one) for one in names)
            calls = f'<span class="calls">{calls}</span>' if calls else ""
            rows.append(f'<div><dt>{link_module(row, "")}</dt>'
                        f'<dd>{mark_code(row["does"])}.{calls}</dd></div>')

        title = family["title"]
        out.append(f'<div class="family" id="{make_slug(title)}"><h3>{title}</h3>'
                   f'<dl>{"".join(rows)}</dl></div>')

    return f'<div class="directory">{"".join(out)}</div>'


def make_task_list():
    """What a reader wants to do, with the page that teaches it and the names it takes."""
    out = []

    for group in read_json(DATA / "tasks.json"):
        rows = []

        for text, link, names in group["tasks"]:
            used = re.findall(r"\$ves \w+|[\w:]+", names)
            used = "".join(f"<li><code>{one.lstrip('$')}</code></li>" for one in used)
            rows.append(f'<div><dt><a href="{link}">{text}</a></dt><dd><ul>{used}</ul></dd></div>')

        title = group["title"]
        out.append(f'<div class="family"><h3>{title}</h3><dl>{"".join(rows)}</dl></div>')

    return f'<div class="directory tasks">{"".join(out)}</div>'
