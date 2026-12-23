"""The page of what works and what's missing."""

import re

from builder.words import make_slug, mark_code
from builder.works_groups import NOT_THERE, WORKS, group_parts

PART_ANCHORS = {"Lost updates": "gap", "Journals": "journals"}

PART_KINDS = {
    "all": lambda row: True,
    "whole": lambda row: not row["missing"],
    "gap": lambda row: row["missing"] and row["works on"],
    "none": lambda row: not row["works on"],
}


def keep_names_whole(text):
    """Keeps the name of a processor on one line."""
    return re.sub(r"\b(RISC-V|Arm) (32|64)\b", r'<span class="s">\1 \2</span>', mark_code(text))


def make_cell_text(text):
    text = keep_names_whole(text)

    if text.startswith(("<", "x86")):
        return text

    return text[:1].upper() + text[1:]


def tally_parts(rows):
    if not any(row["works on"] for row in rows):
        return f"{len(rows)} parts"

    whole_count = sum(not row["missing"] for row in rows)
    gap_count = len(rows) - whole_count
    tallies = []

    if whole_count:
        tallies.append(f"{whole_count} complete")

    if gap_count:
        tallies.append(f"{gap_count} with a gap")

    return ", ".join(tallies)


def make_anchor(group):
    return "missing" if group == NOT_THERE else make_slug(group)


def make_jump_list():
    items = "".join(
        f'<li><a href="#{make_anchor(group)}">{group}</a><span>{tally_parts(rows)}</span></li>'
        for group, rows in group_parts().items()
    )

    return f'<ul class="jump">{items}</ul>'


def make_id(part):
    anchors = (anchor for start, anchor in PART_ANCHORS.items() if part.startswith(start))
    anchor = next(anchors, None)

    return f' id="{anchor}"' if anchor else ""


def make_part(row):
    works_on = row["works on"]
    proof = row["proven by"]
    gap = row["missing"]

    target_line = f'<p class="on">For {keep_names_whole(works_on)}</p>' if works_on else ""
    proof_line = f"<p>{make_cell_text(proof)}</p>" if proof else ""
    gap_line = f'<p class="lacks"><b>Missing</b>{make_cell_text(gap)}</p>' if gap else ""

    return (
        f'<div class="part"{make_id(row["part"])}>'
        f'<div><h3>{make_cell_text(row["part"])}</h3>{target_line}</div>'
        f"<div>{proof_line}{gap_line}</div></div>"
    )


def make_group(group, rows):
    parts = "\n".join(map(make_part, rows))

    return (
        f'<details class="group" id="{make_anchor(group)}" open><summary><h2>{group}</h2>'
        f"<span>{tally_parts(rows)}</span></summary>{parts}</details>"
    )


def make_part_list():
    return "\n".join(make_group(group, rows) for group, rows in group_parts().items())


def count_parts(kind="all"):
    is_kind = PART_KINDS[kind]

    return str(sum(1 for row in WORKS["rows"] if is_kind(row)))


def make_figure():
    """The count of simulated power cuts, if the row on journals gives it with 0 wrong."""
    proofs = [row["proven by"] for row in WORKS["rows"] if row["part"].startswith("Journals")]
    found = re.search(r"([\d,]+) cuts and [\d,]+ histories, 0 wrong", " ".join(proofs))

    if not found:
        return ""

    return (
        f'<a class="figure" href="#journals"><b>{found.group(1)}</b>'
        "<span>simulated power cuts during a flash write or erase, 0 wrong</span></a>"
    )


def say_date():
    return WORKS["when"]
