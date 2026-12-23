"""The plan of the library, as its report in the folder of the compiler states it."""

import re


def split_cells(line):
    return [cell.strip() for cell in line.strip().strip("|").split("|")]


def read_plan_row(line):
    """The planned names, their purpose and the modules that do the job today."""
    cells = split_cells(line)

    if len(cells) != 4 or not re.fullmatch(r"`\w+`(, `\w+`)*", cells[0]):
        return None

    planned_names = re.findall(r"`([\w:]+)`", cells[0])
    present_names = re.findall(r"`([\w:]+)`", cells[3])

    return planned_names, cells[1], present_names


def read_families(plan):
    """Each heading of the plan that has a table, with the rows of the table."""

    for section in re.split(r"^## ", plan, flags=re.M)[1:]:
        title, body = section.split("\n", 1)
        rows = [read_plan_row(line) for line in body.splitlines()]
        rows = [row for row in rows if row]

        if rows:
            yield title, rows


def find_plan_faults(plan, words):
    """Names whose words stand for a text the plan has changed or dropped."""
    purposes = {
        planned_names[0]: purpose
        for _, rows in read_families(plan)
        for planned_names, purpose, _ in rows
    }

    changed = [
        f"{name} says something else in the plan: {purposes[name]}"
        for name, word in words["modules"].items()
        if name in purposes and word.get("was", purposes[name]) != purposes[name]
    ]

    dropped = [
        f"the plan has no {name} any more" for name in words["modules"] if name not in purposes
    ]

    return changed + dropped
