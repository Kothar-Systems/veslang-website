"""The chapters of the guide."""

import hashlib
import re

import markdown

from builder.cases import make_case
from builder.error_codes import make_error_tables
from builder.frame import frame_page
from builder.functions import make_call_chapters
from builder.library import make_directory
from builder.listings import TODAY, make_listing, read_program
from builder.paths import ROOT
from builder.words import make_slug, mark_code, read_options


def take_fences(text, up):
    """Replaces each fence with a mark and gives the listings that take their place."""
    held = []

    def hold(match):
        words = match.group(1).split(" ", 1)

        if words[0] == "case":
            held.append(make_case(words[1]))

            return f"\n\nHELD{len(held) - 1}HELD\n\n"

        opts = read_options(words[1]) if len(words) > 1 else {}
        source = whole = match.group(2)

        if "run" in opts:
            source = (ROOT / "programs" / opts["run"] / "output.txt").read_text()

        if "file" in opts:
            source = read_program(opts["file"], opts.get("lines"))
            whole = read_program(opts["file"])

        key = hashlib.sha1(whole.rstrip("\n").encode()).hexdigest()[:12]
        held.append(
            make_listing(
                words[0], source, opts.get("title", ""), opts.get("mark", ""),
                opts.get("stop", ""), up, level=opts.get("level", ""), today=TODAY.get(key),
            )
        )

        return f"\n\nHELD{len(held) - 1}HELD\n\n"

    text = re.sub(r"^```(\S+[^\n]*)\n(.*?)^```$", hold, text, flags=re.S | re.M)

    return text, held


def read_chapter(name):
    text = (ROOT / "guide" / f"{name}.md").read_text()
    title = re.match(r"# (.*)\n", text).group(1)
    about = re.search(r"^> (.*)\n", text, re.M).group(1)
    text = re.sub(r"\A# .*\n> .*\n", "", text)

    for kind in ("builds", "stops"):
        count = sum(one["verdict"] == kind for one in TODAY.values())
        text = text.replace(f"TODAY_{kind.upper()}", str(count))

    text, held = take_fences(text, "../")
    body = markdown.markdown(text, extensions=["tables", "sane_lists"])
    body = re.sub(r"<code>[^<]*</code>", lambda found: found.group().replace("\\|", "|"), body)
    body = body.replace("<table>", '<div class="scroll"><table>').replace(
        "</table>", "</table></div>"
    )
    body = re.sub(
        r"<table>(?=\s*<thead>\s*<tr>(?:(?!</tr>).)*<th>(?:Chapter|Example)</th>\s*</tr>)",
        '<table class="index">', body, flags=re.S,
    )
    body = re.sub(r"<p>HELD(\d+)HELD</p>", lambda found: held[int(found.group(1))], body)
    body = body.replace("<p>@@errors@@</p>", make_error_tables())
    body = body.replace("<p>@@library@@</p>", make_directory())
    parts = []

    def head(match):
        anchor = make_slug(match.group(1))
        parts.append((anchor, re.sub(r"<.*?>", "", match.group(1))))

        return f'<h2 id="{anchor}"><a href="#{anchor}">{match.group(1)}</a></h2>'

    body = re.sub(r"<h2>(.*?)</h2>", head, body)

    return {"name": name, "title": title, "about": about, "body": body, "parts": parts}


def read_contents():
    groups = []
    lines = (ROOT / "guide" / "contents.txt").read_text().splitlines()

    for group, names in zip(lines[::2], lines[1::2]):
        groups.append((group, [read_chapter(name) for name in names.split()]))

        if group == "Standard library":
            groups.append(("Every call", make_call_chapters()))

    return groups


def make_side(groups, current):
    out = []

    for group, chapters in groups:
        label = f"in-{make_slug(group)}"
        out.append(f'<p id="{label}">{group}</p>\n<ul aria-labelledby="{label}">')

        for one in chapters:
            here = one["name"] == current
            attr = ' aria-current="page"' if here else ""
            item = f'<li><a href="{one["name"]}.html"{attr}>{one["title"]}</a>'

            if here and one["parts"] and one["name"] != "errors":
                subs = "".join(
                    f'<li><a href="#{anchor}">{title}</a></li>' for anchor, title in one["parts"]
                )
                item += f"\n<ul>{subs}</ul>"

            out.append(item + "</li>")

        out.append("</ul>")

    return "\n".join(out)


def make_turn(kind, one):
    label = "Previous" if kind == "prev" else "Next"

    if not one:
        return "<span></span>"

    return (
        f'<a class="{kind}" href="{one["name"]}.html"><span>{label}</span>'
        f'{one["title"]}</a>'
    )


GUIDE_SCRIPTS = ("guide.js", "find.js", "copy.js")


def write_guide(groups):
    flat = [one for _, chapters in groups for one in chapters]

    for place, one in enumerate(flat):
        before = flat[place - 1] if place else None
        after = flat[place + 1] if place + 1 < len(flat) else None
        nav = make_side(groups, one["name"])
        body = f"""<div class="book wrap">
<aside class="side">
<div class="find">
<label for="find">Search the guide</label>
<input id="find" type="search" placeholder="Search" autocomplete="off">
<ol id="found" hidden></ol>
</div>
<details class="toc" open>
<summary>Contents</summary>
<nav aria-label="Guide">
{nav}
</nav>
</details>
<script>
document.querySelector(".toc").open = !matchMedia("(max-width: 800px)").matches;
</script>
</aside>
<main id="main">
<h1>{one["title"]}</h1>
<p class="about">{mark_code(one["about"])}</p>
{one["body"]}
<nav class="turn" aria-label="Chapters">
{make_turn("prev", before)}
{make_turn("next", after)}
</nav>
</main>
</div>
"""
        title = f'{one["title"]}, Ves guide'
        page = frame_page(title, "guide", "guide", body, "../", one["about"], GUIDE_SCRIPTS)
        (ROOT / "guide" / f'{one["name"]}.html').write_text(page)
