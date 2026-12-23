"""The numbers of the site as text, table cells and bars."""

CYCLE_PLATFORMS = ("uno", "mega")


def format_number(count):
    return f"{count:,}"


def format_times(factor):
    return f"{factor:.1f}×" if factor < 10 else f"{factor:.0f}×"


def add_unit(text, unit):
    return f'{text} <span class="unit">{unit}</span>'


def format_bytes(count):
    """1 KB is 1,000 bytes."""
    if count < 1000:
        return add_unit(format_number(count), "bytes")

    if count < 1_000_000:
        digits = 1 if count < 100_000 else 0

        return add_unit(f"{count / 1000:.{digits}f}", "KB")

    digits = 1 if count < 100_000_000 else 0

    return add_unit(f"{count / 1_000_000:.{digits}f}", "MB")


def format_steps(count, platform=""):
    """A count of instructions, or of cycles on the two Arduinos."""
    return add_unit(format_number(count), "cycles" if platform in CYCLE_PLATFORMS else "instr.")


def format_measure(value, unit):
    if unit == "bytes":
        return format_bytes(value)

    number = format_number(value) if isinstance(value, int) else f"{value:.2f}"

    return add_unit(number, unit)


def make_figure_cell(text, is_best=False):
    content = f'<span class="best">{text}</span>' if is_best else text

    return f'<td class="num">{content}</td>'


def make_figure_table(text_heads, number_heads, rows, css_class="figures"):
    """`rows` holds the HTML of each row."""
    heads = [f"<th>{head}</th>" for head in text_heads]
    heads += [f'<th class="num">{head}</th>' for head in number_heads]

    return (
        f'<div class="scroll"><table class="{css_class}"><tr>{"".join(heads)}</tr>'
        f'{"".join(rows)}</table></div>'
    )


def make_bar(label, note, text, share):
    """`share` is the length of the bar, from 0 to 1."""
    kind = " ves" if label == "Ves" else ""

    return (
        f'<div class="line{kind}"><p>{label}<span>{note}</span></p>'
        f'<div><i style="--n: {share:.4f}"></i><b>{text}</b></div></div>'
    )


def make_bars(rows, unit, is_speed=False):
    """Rows of (label, note, value). For a speed the least time gets the longest bar."""
    values = [value for _, _, value in rows]
    least = min(values)
    most = max(values)
    bars = [
        make_bar(
            label,
            note,
            format_measure(value, unit),
            least / value if is_speed else value / most,
        )
        for label, note, value in rows
    ]

    return f'<div class="bars">{"".join(bars)}</div>'
