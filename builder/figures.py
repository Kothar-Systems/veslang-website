"""Numbers with units, and the tables and bars that hold them."""


def format_number(count):
    return f"{count:,}"


def format_times(factor):
    return f"{factor:.1f}×" if factor < 10 else f"{factor:.0f}×"


def add_unit(text, unit):
    """A figure with its unit in small print."""
    return f'{text} <span class="unit">{unit}</span>'


def format_bytes(count):
    """Bytes as a person reads them, with 1 KB as 1,000 bytes."""

    if count < 1000:
        return add_unit(format_number(count), "bytes")

    if count < 1_000_000:
        return add_unit(f"{count / 1000:.1f}" if count < 100_000 else f"{count / 1000:.0f}", "KB")

    digits = 1 if count < 100_000_000 else 0

    return add_unit(f"{count / 1_000_000:.{digits}f}", "MB")


def format_steps(count, platform=""):
    """A count of instructions, or of cycles on the two Arduinos."""
    return add_unit(format_number(count), "cycles" if platform in ("uno", "mega") else "instr.")


def make_figure_cell(text, is_best=False):
    """A cell with a number, marked when it's the best of its row."""
    inside = f'<span class="best">{text}</span>' if is_best else text

    return f'<td class="num">{inside}</td>'


def make_bars(rows, unit, is_speed=False):
    """Rows of (label, note, value). For a speed the least time gets the longest bar."""
    values = [value for _, _, value in rows]
    out = ['<div class="bars">']

    for label, note, value in rows:
        kind = " ves" if label == "Ves" else ""
        share = min(values) / value if is_speed else value / max(values)

        if unit == "bytes":
            text = format_bytes(value)
        else:
            count = format_number(value) if isinstance(value, int) else f"{value:.2f}"
            text = add_unit(count, unit)

        out.append(
            f'<div class="line{kind}"><p>{label}<span>{note}</span></p>'
            f'<div><i style="--n: {share:.4f}"></i><b>{text}</b></div></div>'
        )

    return "".join(out) + "</div>"
