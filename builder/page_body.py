"""The changes that every page gets between its frame."""

import re

FOLDING_TABLE = re.compile(
    r'<table(?: class="figures(?: four| calls)?")?>.*?</table>',
    re.S,
)

HEADING_CELL = re.compile(r"<th\b[^>]*>(.*?)</th>", re.S)
TABLE_ROW = re.compile(r"<tr\b.*?</tr>", re.S)
OUTSIDE_LINK = re.compile(r'<a\b[^>]*href="https?://[^>]*>')


def keep_code_whole(body):
    """Keeps short code, and an option that starts with two dashes, on one line."""
    body = re.sub(r"<code>([^<]{1,24})</code>", r'<code class="s">\1</code>', body)

    return re.sub(r"(<code>[^<]*?)(--\w+)", r'\1<span class="s">\2</span>', body)


def label_row(row, headings):
    labels = iter(headings)

    return re.sub(r"<td\b", lambda _: f'<td data-in="{next(labels, "")}"', row)


def label_table(table):
    headings = [
        re.sub(r"<.*?>", "", heading).replace('"', "&quot;")
        for heading in HEADING_CELL.findall(table)
    ]

    return TABLE_ROW.sub(lambda row: label_row(row.group(), headings), table)


def label_cells(body):
    """A narrow window folds these tables, so each cell carries the name of its column."""
    return FOLDING_TABLE.sub(lambda table: label_table(table.group()), body)


def open_links_in_tabs(body):
    """Links to other sites get a tab of their own, and links inside this one keep the way back."""
    body = re.sub(r'<a\s+(?=href="https?://)', '<a target="_blank" rel="noopener" ', body)
    missed = [link for link in OUTSIDE_LINK.findall(body) if 'target="_blank"' not in link]
    assert not missed, f"links to other sites that open in the same tab: {missed}"

    return body


def prepare_body(body):
    return open_links_in_tabs(label_cells(keep_code_whole(body)))
