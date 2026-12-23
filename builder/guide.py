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
from builder.practice import make_question
from builder.words import make_slug, mark_code, read_options


def find_verdict(source):
    key = hashlib.sha1(source.rstrip("\n").encode()).hexdigest()[:12]

    return TODAY.get(key, {})


def make_guide_listing(language, options, source, up):
    whole = source

    if "run" in options:
        source = (ROOT / "programs" / options["run"] / "output.txt").read_text()

    if "file" in options:
        source = read_program(options["file"], options.get("lines"))
        whole = read_program(options["file"])

    return make_listing(
        language, source, options.get("title", ""), options.get("mark", ""),
        options.get("stop", ""), up, level=options.get("level", ""), today=find_verdict(whole),
    )


def take_fences(text, up):
    """Replaces each fence with a mark and gives the listings that take their place."""
    held = []
    asked = []

    def hold(match):
        language, _, words = match.group(1).partition(" ")
        source = match.group(2)

        if words.split(" ")[0] == "ask":
            asked.append(source)

            return ""

        if language == "answer":
            question = asked.pop()
            held.append(make_question(question, find_verdict(question), source.strip()))
        elif language == "case":
            held.append(make_case(words))
        else:
            held.append(make_guide_listing(language, read_options(words), source, up))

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


def make_side_item(chapter, current):
    """The link to a chapter, with its sections under it where the reader is in it."""
    here = chapter["name"] == current
    attr = ' aria-current="page"' if here else ""
    item = f'<li><a href="{chapter["name"]}.html"{attr}>{chapter["title"]}</a>'

    if here and chapter["parts"] and chapter["name"] != "errors":
        subs = "".join(
            f'<li><a href="#{anchor}">{title}</a></li>' for anchor, title in chapter["parts"]
        )
        item += f"\n<ul>{subs}</ul>"

    return item + "</li>"


def make_side(groups, current):
    """The contents, with only the part open that the reader is in."""
    out = []

    for group, chapters in groups:
        is_open = " open" if any(one["name"] == current for one in chapters) else ""
        items = "\n".join(make_side_item(one, current) for one in chapters)
        out.append(f"<details{is_open}><summary>{group}</summary>\n<ul>{items}</ul></details>")

    return "\n".join(out)


def make_turn(kind, one):
    label = "Previous" if kind == "prev" else "Next"

    if not one:
        return "<span></span>"

    return (
        f'<a class="{kind}" href="{one["name"]}.html"><span>{label}</span>'
        f'{one["title"]}</a>'
    )


GUIDE_SCRIPTS = ("guide_contents", "guide_tables", "copy")


def write_guide(groups):
    flat = [one for _, chapters in groups for one in chapters]

    for place, one in enumerate(flat):
        before = flat[place - 1] if place else None
        after = flat[place + 1] if place + 1 < len(flat) else None
        nav = make_side(groups, one["name"])
        body = f"""<div class="book wrap">
<aside class="side">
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
