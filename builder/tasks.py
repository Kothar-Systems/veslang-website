"""What a reader wants to do, with the page that teaches it and the names it takes."""

import re

from builder.paths import DATA, read_json


def make_task(text, link, names):
    """A name that starts with a dollar sign is a command of two words."""
    codes = "".join(
        f"<li><code>{name.lstrip('$')}</code></li>"
        for name in re.findall(r"\$ves \w+|[\w:]+", names)
    )

    return f'<div><dt><a href="{link}">{text}</a></dt><dd><ul>{codes}</ul></dd></div>'


def make_task_group(group):
    tasks = "".join(make_task(*task) for task in group["tasks"])

    return f'<div class="family"><h3>{group["title"]}</h3><dl>{tasks}</dl></div>'


def make_task_list():
    groups = "".join(map(make_task_group, read_json(DATA / "tasks.json")))

    return f'<div class="directory tasks">{groups}</div>'
