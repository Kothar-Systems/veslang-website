"""The head, the menu and the foot around every page."""

import hashlib
import html
import re

from builder.paths import BENCH, DATA, WEB
from builder.typeset import typeset

PAGES = [
    ("index", "", "Ves, the language for embedded systems"),
    ("why", "Why Ves", "Why Ves"),
    ("benchmarks", "Benchmarks", "Benchmarks of Ves"),
    ("ecosystem", "Ecosystem", "The ecosystem of Ves"),
    ("targets", "Targets", "Targets of Ves"),
    ("sponsor", "Sponsor", "Sponsor Ves"),
    ("results", "", "Every benchmark result of Ves"),
]
if (DATA / "works.json").exists():
    PAGES.append(("works", "", "What works in Ves"))
if (BENCH / "math.json").exists():
    PAGES.append(("math", "", "The math library of Ves"))
HEAD = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark">
<meta name="theme-color" content="#07080a">
<meta name="description" content="{about}">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{about}">
<meta property="og:image" content="https://kothar-systems.github.io/veslang-website/web/img/card.jpg">
<title>{title}</title>
<link rel="icon" href="{up}web/logo/favicon.svg" type="image/svg+xml">
<link rel="preload" href="{up}web/fonts/GeistSerifVF.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="{up}web/fonts/IBMPlexMono-Regular.woff2" as="font" type="font/woff2"
crossorigin>
<link rel="preload" href="{up}web/fonts/RobotoVF.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{up}{style}">
</head>
<body class="page-{kind}">
<a class="skip" href="#main">Skip to the text</a>
<header class="top">
<div class="wrap">
<a class="brand" href="{up}index.html"><img src="{up}web/logo/ves-word.svg" alt="Ves" width="88"
height="40"></a>
<button class="menu-button" type="button" popovertarget="menu" aria-label="Menu">
<svg viewBox="0 0 26 18" width="26" height="18" aria-hidden="true">
<path class="closed" d="M0 1h26M0 9h26M0 17h26"/>
<path class="opened" d="M9 1l16 16M25 1L9 17"/>
</svg>
</button>
<nav id="menu" popover aria-label="Site">
{nav}
</nav>
<button class="search-button" type="button" aria-label="Search the site">
<svg viewBox="0 0 18 18" aria-hidden="true"><path d="M12.5 12.5L17 17M7.5 14a6.5 6.5 0 1 1 0-13
6.5 6.5 0 0 1 0 13z"/></svg>
<span>Search</span>
</button>
</div>
</header>
<dialog id="site-search" aria-label="Search the site">
<div class="asking">
<svg viewBox="0 0 18 18" aria-hidden="true"><path d="M12.5 12.5L17 17M7.5 14a6.5 6.5 0 1 1 0-13
6.5 6.5 0 0 1 0 13z"/></svg>
<input id="find" type="search" placeholder="Search the site" autocomplete="off"
spellcheck="false" aria-label="Search">
<button class="close" type="button">Close</button>
</div>
<div id="hints">Try <button type="button">pattern</button><button type="button">register</button><button
type="button">DMA</button><button type="button">GPIO::high</button><button type="button">V0501</button></div>
<ol id="found"></ol>
</dialog>
"""
FOOT = """<footer class="foot">
<div class="wrap">
<div>
<img src="{up}web/logo/ves-seal.svg" alt="" width="150" height="150">
<p>Ves is made by <a href="https://github.com/Kothar-Systems" target="_blank"
rel="noopener">Kothar Systems</a>. It's closed source
and there's no release yet.</p>
{stars}</div>
<nav aria-label="Ves">
<p>Ves</p>
<a href="{up}index.html">Front page</a>
<a href="{up}why.html">Why Ves</a>
<a href="{up}sponsor.html">Sponsor</a>
<a href="https://github.com/Kothar-Systems/veslang-website/issues" target="_blank"
rel="noopener">Contact</a>
</nav>
<nav aria-label="Technical">
<p>Technical</p>
<a href="{up}benchmarks.html">Benchmarks</a>
<a href="{up}ecosystem.html">Ecosystem</a>
<a href="{up}targets.html">Targets</a>
<a href="{up}works.html">What works</a>
<a href="{up}math.html">Math results</a>
</nav>
<nav aria-label="Developers">
<p>Developers</p>
<a href="{up}guide/index.html">Guide</a>
<a href="{up}guide/start.html">The first ten minutes</a>
<a href="{up}guide/best.html">Best features</a>
<a href="{up}guide/library.html">Standard library</a>
<a href="{up}guide/errors.html">Error codes</a>
</nav>
</div>
</footer>
</body>
</html>
"""
ABOUT = (
    "Ves is a language for firmware, from watches to spacecraft. Thirteen bugs that C lets through, "
    "and what Ves says about each one."
)


def make_menu(current, up):
    out = []

    for name, label, _ in PAGES[1:]:
        if not label:
            continue

        if name == "sponsor":
            here = ' aria-current="page"' if current == "guide" else ""
            out.append(f'<a href="{up}guide/index.html"{here}>Guide</a>')

        here = ' aria-current="page"' if current == name else ""
        out.append(f'<a href="{up}{name}.html"{here}>{label}</a>')

    return "\n".join(out)


def label_cells(body):
    """Gives each cell of a folding table the name of its column."""

    def table(match):
        heads = [
            re.sub(r"<.*?>", "", head).replace('"', "&quot;")
            for head in re.findall(r"<th\b[^>]*>(.*?)</th>", match.group(0), re.S)
        ]

        def row(line):
            names = iter(heads)

            return re.sub(
                r"<td\b", lambda _: f'<td data-in="{next(names, "")}"', line.group(0)
            )

        return re.sub(r"<tr\b.*?</tr>", row, match.group(0), flags=re.S)

    tables = r'<table(?: class="figures(?: four| calls)?")?>.*?</table>'

    return re.sub(tables, table, body, flags=re.S)


def stamp_file(name):
    """The file with a mark of its content, so a browser never pairs a page with an older copy."""
    return f"web/{name}?v={hashlib.sha1((WEB / name).read_bytes()).hexdigest()[:8]}"


def open_beside(page):
    """Links to other sites get a tab of their own, and links inside this one keep the way back."""
    page = re.sub(r'<a\s+(?=href="https?://)', '<a target="_blank" rel="noopener" ', page)
    left = [link for link in re.findall(r'<a\b[^>]*href="https?://[^>]*>', page)
            if 'target="_blank"' not in link]
    assert not left, f"links to other sites without a new tab: {left}"

    return page


SCRIPTS_OF_ALL_PAGES = ("menu", "search_index", "search_box")


def make_script_tag(name, up):
    address = up + stamp_file(f"scripts/{name}.js")
    data = ""

    if name == "search_box":
        index = up + stamp_file("scripts/search_data.js")
        data = f' data-index="{index}" data-up="{up}"'

    return f'<script src="{address}"{data} defer></script>\n'


def frame_page(title, kind, current, body, up="", about=ABOUT, scripts=()):
    head = HEAD.format(
        title=html.escape(title), kind=kind, nav=make_menu(current, up), up=up,
        about=html.escape(about), style=stamp_file("style.css"),
    )
    stars = '<p class="source">Stars: Yale Bright Star Catalogue</p>\n' if 'id="stars"' in body else ""
    foot = FOOT.format(up=up, stars=stars)
    body = re.sub(r"<code>([^<]{1,24})</code>", r'<code class="s">\1</code>', body)
    body = re.sub(r"(<code>[^<]*?)(--\w+)", r'\1<span class="s">\2</span>', body)
    tags = "".join(make_script_tag(name, up) for name in (*SCRIPTS_OF_ALL_PAGES, *scripts))

    return head + typeset(open_beside(label_cells(body))) + tags + typeset(foot)
