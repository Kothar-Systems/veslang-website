#!/usr/bin/env python3
"""Writes the HTML files of the site from pages/ and code/."""

import html
import pathlib
import re

ROOT = pathlib.Path(__file__).parent

PAGES = [
    ("index", "Overview", "Ves, a language for firmware and drivers", False),
    ("docs", "Docs", "The Ves language", True),
    ("targets", "Targets", "Targets of the Ves compiler", True),
    ("benchmarks", "Benchmarks", "Image sizes and build times of Ves", True),
    ("streams", "DMA streams", "DMA written as an assignment", True),
    ("philosophy", "Philosophy", "Design decisions of Ves", True),
]

FACTS = [
    ("UART driver on the SiFive E", "628 bytes"),
    ("Hello on x86-64 Linux", "304 bytes"),
    ("Targets that build", "9"),
    ("Measured", "17 Dec 2026"),
]

# Byte ranges of code/hello.bin: ELF header, program header, code, padding, text.
REGIONS = [
    (0, 64, "eh"),
    (64, 120, "ph"),
    (120, 291, "co"),
    (291, 296, "pa"),
    (296, 302, "tx"),
    (302, 304, "pa"),
]

HEAD = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark">
<title>{title}</title>
<link rel="stylesheet" href="style.css">
</head>
<body>
<header class="band">
<div class="wrap">
<div>
<a class="brand" href="index.html" title="The bytes 56 65 73 are Ves in ASCII">
<span class="mark" aria-hidden="true">
{mark}
</span>
<span class="name">Ves</span>
</a>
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
<div class="wrap cols">
<main>
"""

FOOT = """</div>
<footer>
<div class="wrap">
Ves is closed source and has no release. The mark beside the name is its three bytes in ASCII,
56 65 73, one row for each byte.
</div>
</footer>
</body>
</html>
"""

TOC = re.compile(r'<(?:h2|section) id="([\w-]+)">(?:\s*<h2>)?(.*?)</h2>', re.S)


def mark():
    cells = []
    for byte in b"Ves":
        for bit in range(7, -1, -1):
            cells.append('<i class="on"></i>' if byte >> bit & 1 else "<i></i>")
    return "\n".join(cells)


def code(match):
    lines = (ROOT / "code" / match.group(1)).read_text().rstrip("\n").split("\n")
    marked = {int(n) for n in match.group(2).split()}
    out = []
    for number, line in enumerate(lines, 1):
        line = html.escape(line, quote=False)
        line = line.replace("[[b]]", "<b>").replace("[[/b]]", "</b>")
        if number in marked:
            body = line.lstrip(" ")
            line = " " * (len(line) - len(body)) + "<b>" + body + "</b>"
        out.append(line)
    return "\n".join(out)


def region(offset):
    for start, end, name in REGIONS:
        if start <= offset < end:
            return name
    return "pa"


def hexdump(match):
    data = (ROOT / "code" / match.group(1)).read_bytes()
    out = ['<div class="hex">']
    for row in range(0, len(data), 16):
        chunk = data[row:row + 16]
        out.append(f"<s>{row:04x}</s>")
        for i, byte in enumerate(chunk):
            out.append(f'<i class="{region(row + i)}">{byte:02x}</i>')
        out.append("<s></s>")
        for i, byte in enumerate(chunk):
            shown = html.escape(chr(byte)) if 33 <= byte < 127 else "."
            out.append(f'<i class="{region(row + i)}">{shown}</i>')
    out.append("</div>")
    return "\n".join(out)


def contents(body):
    links = []
    for anchor, text in TOC.findall(body):
        text = re.sub(r"<.*?>", "", text)
        text = " ".join(text.split())
        links.append(f'<a href="#{anchor}">{text}</a>')
    if not links:
        return ""
    box = '<div class="box toc">\n<p class="bar">On this page</p>\n<nav>\n{}\n</nav>\n</div>\n'
    return box.format("\n".join(links))


def fill(text):
    text = re.sub(r"@@code ([\w.]+)((?: \d+)*)@@", code, text)
    return re.sub(r"@@hex ([\w.]+)@@", hexdump, text)


def page(slug, title, toc):
    facts = "\n".join(f"<tr><td>{k}</td><td>{v}</td></tr>" for k, v in FACTS)
    links = []
    for other, label, _, _ in PAGES:
        current = ' aria-current="page"' if other == slug else ""
        links.append(f'<a href="{other}.html"{current}>{label}</a>')
    body = fill((ROOT / "pages" / f"{slug}.html").read_text())
    side = ROOT / "pages" / f"{slug}.side.html"
    boxes = contents(body) if toc else ""
    if side.exists():
        boxes += fill(side.read_text())
    head = HEAD.format(title=title, mark=mark(), facts=facts, nav="\n".join(links))
    sticky = "" if side.exists() else " sticky"
    aside = f'</main>\n<aside class="side{sticky}">\n{boxes}</aside>\n'
    (ROOT / f"{slug}.html").write_text(head + body + aside + FOOT)


for slug, _, title, toc in PAGES:
    page(slug, title, toc)
