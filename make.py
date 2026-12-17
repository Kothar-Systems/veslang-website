#!/usr/bin/env python3
"""Writes the HTML files of the site from pages/ and code/."""

import html
import pathlib
import re

ROOT = pathlib.Path(__file__).parent

PAGES = [
    ("index", "Overview", "Ves, a language for firmware and drivers"),
    ("streams", "DMA streams", "DMA written as an assignment"),
    ("docs", "Docs", "The Ves language"),
    ("targets", "Targets", "Targets of the Ves compiler"),
    ("benchmarks", "Benchmarks", "Image sizes and build times of Ves"),
    ("philosophy", "Philosophy", "Design decisions of Ves"),
]

CDN = "https://cdn.jsdelivr.net/npm"

FACTS = [
    ("Compiler, built by itself", "518,888 bytes"),
    ("Hello on x86-64 Linux", "304 bytes"),
    ("Targets that build", "9"),
    ("Measured", "17 Dec 2026"),
]

HEAD = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark">
<title>{title}</title>
<link rel="stylesheet" href="{cdn}/geist@1.10.0/dist/css/serif.css">
<link rel="stylesheet"
    href="{cdn}/@ibm/plex-mono@2.5.0/css/ibm-plex-mono-default.min.css">
<link rel="stylesheet" href="style.css">
</head>
<body>
<header class="band">
<div class="wrap">
<div>
<a class="name" href="index.html">Ves</a>
<p class="what">A language for drivers, kernels, boot code and board firmware.</p>
</div>
<table class="facts">
{facts}
</table>
</div>
</header>
<nav class="nav">
<div class="wrap">
{nav}
</div>
</nav>
<main class="wrap">
"""

FOOT = """</main>
<footer>
<div class="wrap">Ves is closed source.</div>
</footer>
</body>
</html>
"""


def code(match):
    text = (ROOT / "code" / match.group(1)).read_text().rstrip("\n")
    text = html.escape(text, quote=False)
    return text.replace("[[b]]", "<b>").replace("[[/b]]", "</b>")


def page(slug, title):
    facts = "\n".join(f"<tr><td>{k}</td><td>{v}</td></tr>" for k, v in FACTS)
    links = []
    for other, label, _ in PAGES:
        current = ' aria-current="page"' if other == slug else ""
        links.append(f'<a href="{other}.html"{current}>{label}</a>')
    body = (ROOT / "pages" / f"{slug}.html").read_text()
    body = re.sub(r"@@code ([\w.]+)@@", code, body)
    head = HEAD.format(title=title, cdn=CDN, facts=facts, nav="\n".join(links))
    (ROOT / f"{slug}.html").write_text(head + body + FOOT)


for slug, _, title in PAGES:
    page(slug, title)
