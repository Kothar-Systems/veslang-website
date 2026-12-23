"""The head, the menu and the foot around every page."""

import html

from builder.page_body import prepare_body
from builder.script_tags import make_script_tags
from builder.typeset import typeset
from builder.web_addresses import stamp_file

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
<meta property="og:image" \
content="https://kothar-systems.github.io/veslang-website/web/img/card.jpg">
<title>{title}</title>
<link rel="icon" href="{root}web/logo/favicon.svg" type="image/svg+xml">
<link rel="preload" href="{root}web/fonts/GeistSerifVF.woff2" as="font" type="font/woff2" \
crossorigin>
<link rel="preload" href="{root}web/fonts/IBMPlexMono-Regular.woff2" as="font" type="font/woff2"
crossorigin>
<link rel="preload" href="{root}web/fonts/RobotoVF.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{root}{style}">
</head>
<body class="page-{kind}">
<a class="skip" href="#main">Skip to the text</a>
<header class="top">
<div class="wrap">
<a class="brand" href="{root}index.html"><img src="{root}web/logo/ves-word.svg" alt="Ves" width="88"
height="40"></a>
<button class="menu-button" type="button" popovertarget="menu" aria-label="Menu">
<svg viewBox="0 0 26 18" width="26" height="18" aria-hidden="true">
<path class="closed" d="M0 1h26M0 9h26M0 17h26"/>
<path class="opened" d="M9 1l16 16M25 1L9 17"/>
</svg>
</button>
<nav id="menu" popover aria-label="Site">
{menu}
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
<div id="hints">Try <button type="button">pattern</button>\
<button type="button">register</button><button
type="button">DMA</button><button type="button">GPIO::high</button>\
<button type="button">V0501</button></div>
<ol id="found"></ol>
</dialog>
"""

FOOT = """<footer class="foot">
<div class="wrap">
<div>
<img src="{root}web/logo/ves-seal.svg" alt="" width="150" height="150">
<p>Ves is made by <a href="https://github.com/Kothar-Systems" target="_blank"
rel="noopener">Kothar Systems</a>. It's closed source
and there's no release yet.</p>
{star_credit}</div>
<nav aria-label="Ves">
<p>Ves</p>
<a href="{root}index.html">Front page</a>
<a href="{root}why.html">Why Ves</a>
<a href="{root}sponsor.html">Sponsor</a>
<a href="https://github.com/Kothar-Systems/veslang-website/issues" target="_blank"
rel="noopener">Contact</a>
</nav>
<nav aria-label="Technical">
<p>Technical</p>
<a href="{root}benchmarks.html">Benchmarks</a>
<a href="{root}ecosystem.html">Ecosystem</a>
<a href="{root}targets.html">Targets</a>
<a href="{root}works.html">What works</a>
<a href="{root}math.html">Math results</a>
</nav>
<nav aria-label="Developers">
<p>Developers</p>
<a href="{root}guide/index.html">Guide</a>
<a href="{root}guide/start.html">The first ten minutes</a>
<a href="{root}guide/best.html">Best features</a>
<a href="{root}guide/library.html">Standard library</a>
<a href="{root}guide/errors.html">Error codes</a>
</nav>
</div>
</footer>
</body>
</html>
"""

ABOUT = (
    "Ves is a language for firmware, from watches to spacecraft. "
    "Thirteen bugs that C lets through, and what Ves says about each one."
)

STAR_CREDIT = '<p class="source">Stars: Yale Bright Star Catalogue</p>\n'

MENU = [
    ("why", "why.html", "Why Ves"),
    ("benchmarks", "benchmarks.html", "Benchmarks"),
    ("ecosystem", "ecosystem.html", "Ecosystem"),
    ("targets", "targets.html", "Targets"),
    ("guide", "guide/index.html", "Guide"),
    ("sponsor", "sponsor.html", "Sponsor"),
]


def make_menu(current, path_to_root):
    links = []

    for name, address, label in MENU:
        current_mark = ' aria-current="page"' if name == current else ""
        links.append(f'<a href="{path_to_root}{address}"{current_mark}>{label}</a>')

    return "\n".join(links)


def frame_page(title, kind, current, body, path_to_root="", about=ABOUT, scripts=()):
    head = HEAD.format(
        title=html.escape(title),
        kind=kind,
        menu=make_menu(current, path_to_root),
        root=path_to_root,
        about=html.escape(about),
        style=stamp_file("style.css"),
    )

    star_credit = STAR_CREDIT if 'id="stars"' in body else ""
    foot = FOOT.format(root=path_to_root, star_credit=star_credit)

    return "".join([
        head,
        typeset(prepare_body(body)),
        make_script_tags(scripts, path_to_root),
        typeset(foot),
    ])
