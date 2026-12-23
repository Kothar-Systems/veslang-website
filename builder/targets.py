"""The tables and counts of the page of targets."""

import re

from builder.target_list import CHIPS, COLUMNS, FEATURES, PLANNED

NUMBER_WORDS = "none one two three four five six seven eight nine ten eleven twelve".split()


def count_targets(state=None):
    """Counts the targets in a state, or all of them."""
    states = [target_state for _, targets in CHIPS for *_, target_state in targets]

    return len(states) if state is None else states.count(state)


def spell_target_count(state):
    number = count_targets(state)

    return NUMBER_WORDS[number] if number < len(NUMBER_WORDS) else str(number)


def keep_names_whole(text):
    """Keeps a name with a hyphen on one line."""
    return re.sub(r"\b\w+-\w+\b\+?", r'<span class="s">\g<0></span>', text)


def make_target_item(board, chip, image):
    image = image.replace("Flat", "flat").replace("Disk", "disk")

    return f"<li>{board}<span>{chip} ({image})</span></li>"


def make_state_head(state):
    title, about = COLUMNS[state]

    return (
        f'<th scope="col"><b class="{state}">{title}</b>'
        f"<span>{count_targets(state)} targets</span><p>{about}</p></th>"
    )


def make_state_cell(state, targets):
    items = [
        make_target_item(*target) for *target, target_state in targets if target_state == state
    ]

    if not items:
        return f'<td class="{state}"></td>'

    title, _ = COLUMNS[state]

    return f'<td class="{state}"><b class="{state}">{title}</b><ul>{"".join(items)}</ul></td>'


def make_family_row(family, targets):
    anchor = re.sub(r"[^a-z0-9]", "-", family.lower())
    cells = [make_state_cell(state, targets) for state in COLUMNS]

    return "\n".join(
        [
            f'<tr id="{anchor}"><th scope="row">{keep_names_whole(family)}</th>',
            *cells,
            "</tr>",
        ]
    )


def make_target_table():
    """One row for each processor family and one column for each state."""
    heads = "".join(map(make_state_head, COLUMNS))
    rows = [make_family_row(family, targets) for family, targets in CHIPS]

    return "\n".join(
        [
            '<table class="matrix"><thead><tr><th scope="col"><span class="unseen">'
            f"Processor family</span></th>{heads}</tr></thead><tbody>",
            *rows,
            "</tbody></table>",
        ]
    )


def make_planned_section(title, anchor, rows):
    items = "".join(
        f"<div><dt>{name}</dt><dd>{keep_names_whole(about)}</dd></div>" for name, about in rows
    )

    return f'<section><h2 id="{anchor}">{title}</h2><dl>{items}</dl></section>'


def make_planned_lists():
    return "\n".join(
        [
            '<div class="split planned-lists">',
            make_planned_section("Planned architectures", "planned", PLANNED),
            make_planned_section("Planned processor features", "features", FEATURES),
            "</div>",
        ]
    )
