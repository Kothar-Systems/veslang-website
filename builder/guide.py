"""The pages of the guide."""

from builder.frame import frame_page
from builder.paths import ROOT
from builder.words import mark_code

SCRIPTS = ("guide_contents", "guide_tables", "copy")
PAGE = """<div class="book wrap">
<aside class="side">
<details class="toc" open>
<summary>Contents</summary>
<nav aria-label="Guide">
{contents}
</nav>
</details>
<script>
document.querySelector(".toc").open = !matchMedia("(max-width: 800px)").matches;
</script>
</aside>
<main id="main">
<h1>{title}</h1>
<p class="about">{about}</p>
{body}
<nav class="turn" aria-label="Chapters">
{previous_link}
{next_link}
</nav>
</main>
</div>
"""


def list_section_links(chapter):
    links = "".join(
        f'<li><a href="#{anchor}">{title}</a></li>' for anchor, title in chapter["sections"]
    )

    return f"\n<ul>{links}</ul>"


def make_contents_item(chapter, current):
    """The link to a chapter, with its sections under it where the reader is in it."""
    is_current = chapter["name"] == current
    current_mark = ' aria-current="page"' if is_current else ""
    link = f'<a href="{chapter["name"]}.html"{current_mark}>{chapter["title"]}</a>'

    has_sections = chapter["sections"] and chapter["name"] != "errors"
    sections = list_section_links(chapter) if is_current and has_sections else ""

    return f"<li>{link}{sections}</li>"


def make_contents(groups, current):
    """Every group of the guide, with only the one open that the reader is in."""
    folds = []

    for title, chapters in groups:
        is_open = any(chapter["name"] == current for chapter in chapters)
        state = " open" if is_open else ""
        items = "\n".join(make_contents_item(chapter, current) for chapter in chapters)
        folds.append(f"<details{state}><summary>{title}</summary>\n<ul>{items}</ul></details>")

    return "\n".join(folds)


def make_turn_link(kind, label, chapter):
    """The way to a chapter beside this one. The first and the last chapter lack one."""
    if chapter is None:
        return "<span></span>"

    return (
        f'<a class="{kind}" href="{chapter["name"]}.html"><span>{label}</span>'
        f'{chapter["title"]}</a>'
    )


def make_guide_page(groups, chapter, previous_chapter, next_chapter):
    body = PAGE.format(
        contents=make_contents(groups, chapter["name"]),
        title=chapter["title"],
        about=mark_code(chapter["about"]),
        body=chapter["body"],
        previous_link=make_turn_link("prev", "Previous", previous_chapter),
        next_link=make_turn_link("next", "Next", next_chapter),
    )

    title = f'{chapter["title"]}, Ves guide'

    return frame_page(title, "guide", "guide", body, "../", chapter["about"], SCRIPTS)


def write_guide(groups):
    chapters = [chapter for _, members in groups for chapter in members]
    neighbours = zip([None, *chapters], chapters, [*chapters[1:], None])

    for previous_chapter, chapter, next_chapter in neighbours:
        page = make_guide_page(groups, chapter, previous_chapter, next_chapter)
        (ROOT / "guide" / f'{chapter["name"]}.html').write_text(page)
