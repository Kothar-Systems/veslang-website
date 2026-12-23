"""The page of what works and what's missing."""

import re

from builder.paths import DATA, read_json
from builder.words import make_slug, mark_code

WORKS_GROUPS = {
    "Rules and proofs": [
        "Types with rules", "Units and frames", "Single owner", "Generators", "Data from outside",
        "Bits from raw memory",
    ],
    "Reactors and faults": [
        "Reactors", "Lost updates", "Deadlines", "Faults and restarts", "Journals",
        "Pins and devices", "Watchdog",
    ],
    "Boards and devices": [
        "Startup", "Bare RISC-V", "UART", "DMA with", "Log over USB", "Wheel encoder",
        "Sensor drivers",
    ],
    "Secrets": [
        "Cryptography", "Secrets never", "Secrets are cleared", "`Boot::jump`", "A secret becomes",
        "A raw read",
    ],
    "Numbers": [
        "Floats", "Math functions", "Whole number", "Numbers to text", "Random numbers",
        "Vector loops",
    ],
    "Machine code and limits": [
        "Tail recursion", "Calls of C", "`asm` blocks", "`reserve`", "Regions for", "Stack",
        "Cycles", "Bytes",
        "Energy", "Values the compiler",
    ],
    "The compiler and its tools": [
        "`ves check`", "`ves run`", "`ves put`", "`ves show`", "`ves explain`", "`ves new`",
        "`ves serve`",
        "Grammar", "The compiler", "Refusing wrong", "Right machine code",
    ],
}
WORKS_ANCHORS = {"Lost updates": "gap", "Journals": "journals"}


WORKS = read_json(DATA / "works.json")


def keep_names_whole(text):
    return re.sub(r"\b(RISC-V|Arm) (32|64)\b", r'<span class="s">\1 \2</span>', mark_code(text))


def make_cell_text(text):
    """A cell of the report with a capital at its start and each processor's name on one line."""
    text = keep_names_whole(text)

    return text if text.startswith(("<", "x86")) else text[:1].upper() + text[1:]


def group_parts():
    """The rows of works.json by subject, each group with the parts that lack nothing first."""
    rows = WORKS["rows"]
    held = {name: [] for name in [*WORKS_GROUPS, "Other parts", "Not there yet"]}

    for row in rows:
        homes = [
            name for name, starts in WORKS_GROUPS.items() if row["part"].startswith(tuple(starts))
        ]
        home = homes[0] if homes else "Other parts"
        held[home if row["works on"] else "Not there yet"].append(row)

    return {
        name: sorted(parts, key=lambda row: bool(row["missing"]))
        for name, parts in held.items()
        if parts
    }


def tally_parts(parts):
    whole = sum(not row["missing"] for row in parts)
    gaps = len(parts) - whole

    if not any(row["works on"] for row in parts):
        return f"{len(parts)} parts"

    return ", ".join(
        filter(None, [whole and f"{whole} with no gap", gaps and f"{gaps} with a gap"])
    )


def make_anchor(name):
    return "missing" if name == "Not there yet" else make_slug(name)


def make_jump_list():
    items = "".join(
        f'<li><a href="#{make_anchor(name)}">{name}</a><span>{tally_parts(parts)}</span></li>'
        for name, parts in group_parts().items()
    )

    return f'<ul class="jump">{items}</ul>'


def make_part(row):
    anchor = next((f' id="{name}"' for start, name in WORKS_ANCHORS.items()
                   if row["part"].startswith(start)), "")
    on = f"<p class=\"on\">For {keep_names_whole(row['works on'])}</p>" if row["works on"] else ""
    test = f"<p>{make_cell_text(row['proven by'])}</p>" if row["proven by"] else ""
    lacks = f"<b>Missing</b>{make_cell_text(row['missing'])}" if row["missing"] else ""
    lacks = f'<p class="lacks">{lacks}</p>' if lacks else ""

    return (
        f'<div class="part"{anchor}><div><h3>{make_cell_text(row["part"])}</h3>{on}</div>'
        f"<div>{test}{lacks}</div></div>"
    )


def make_part_list():
    return "\n".join(
        f'<details class="group" id="{make_anchor(name)}" open><summary><h2>{name}</h2>'
        f"<span>{tally_parts(parts)}</span></summary>"
        + "\n".join(map(make_part, parts))
        + "</details>"
        for name, parts in group_parts().items()
    )


def count_parts(kind="all"):
    rows = WORKS["rows"]
    kinds = {
        "all": rows,
        "whole": [row for row in rows if not row["missing"]],
        "gap": [row for row in rows if row["missing"] and row["works on"]],
        "none": [row for row in rows if not row["works on"]],
    }

    return str(len(kinds[kind]))


def make_figure():
    """The count of simulated power cuts, if the row on journals still gives it with 0 wrong."""
    rows = WORKS["rows"]
    text = " ".join(row["proven by"] for row in rows if row["part"].startswith("Journals"))
    found = re.search(r"([\d,]+) cuts and [\d,]+ histories, 0 wrong", text)

    if not found:
        return ""

    return (
        f'<a class="figure" href="#journals"><b>{found.group(1)}</b>'
        "<span>simulated power cuts during a flash write or erase, 0 wrong</span></a>"
    )


def say_date():
    return WORKS["when"]
