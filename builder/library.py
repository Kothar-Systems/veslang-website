"""The directory of the standard library."""

from builder.functions import list_call_addresses
from builder.paths import DATA, read_json
from builder.words import make_slug, mark_code

LIBRARY = read_json(DATA / "library.json")
ADDRESSES = list_call_addresses()


def count_modules():
    rows = [row for family in LIBRARY["there"] for row in family["rows"]]

    return str(sum(len(row["name"].split()) for row in rows))


def list_families():
    families = sorted(LIBRARY["there"], key=lambda family: family["title"] != "Suites")

    for title, is_planned in (("Being written", False), ("Planned", True)):
        rows = [row for row in LIBRARY["coming"] if row["planned"] == is_planned]
        families.append({"title": title, "rows": rows})

    return [family for family in families if family["rows"]]


def make_link(address, code):
    """The code alone where no page has it."""
    return f'<a href="{address}">{code}</a>' if address else code


def mark_module_name(name):
    """A long name may break after its colons."""
    return f"<code>{name.replace('::', '::<wbr>')}</code>"


def link_modules(row):
    """A row names one module or several. They share a link, or each has its own."""
    names = row["name"].split()

    if row.get("link"):
        return make_link(row["link"], " ".join(map(mark_module_name, names)))

    return " ".join(
        make_link(ADDRESSES.get((name, "")), mark_module_name(name)) for name in names
    )


def link_call(modules, call):
    """The link goes to the first of the modules that has an entry for the call."""
    addresses = [ADDRESSES[(name, call)] for name in modules if (name, call) in ADDRESSES]

    return make_link(addresses[0] if addresses else None, f"<code>{call}</code>")


def make_directory_row(row):
    modules = row["name"].split()
    links = " ".join(link_call(modules, call) for call in row.get("functions", "").split())
    calls = f'<span class="calls">{links}</span>' if links else ""

    return f"<div><dt>{link_modules(row)}</dt><dd>{mark_code(row['does'])}.{calls}</dd></div>"


def make_family(family):
    title = family["title"]
    rows = "".join(map(make_directory_row, family["rows"]))

    return f'<div class="family" id="{make_slug(title)}"><h3>{title}</h3><dl>{rows}</dl></div>'


def make_directory():
    families = "".join(map(make_family, list_families()))

    return f'<div class="directory">{families}</div>'
