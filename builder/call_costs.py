"""What a call of the library costs at most on an STM32F405 at its first clock."""

from builder.figures import add_unit, format_number
from builder.results import read_rows

HERTZ = 16_000_000


def format_duration(cycles):
    microseconds = cycles / HERTZ * 1_000_000

    if microseconds >= 10_000:
        duration, unit = microseconds / 1000, "ms"
    else:
        duration, unit = microseconds, "µs"

    text = f"{duration:.1f}" if duration < 100 else format_number(round(duration))

    return add_unit(text, unit)


def make_cost_row(row):
    figures = [
        add_unit(format_number(row["cycles"]), "cycles"),
        format_duration(row["cycles"]),
        add_unit(row["stack"], "bytes"),
    ]

    cells = "".join(f'<td class="num">{figure}</td>' for figure in figures)

    return f'<tr><td><code>{row["call"]}</code></td><td>{row["about"]}</td>{cells}</tr>'


def make_cost_table():
    rows = "".join(map(make_cost_row, read_rows("library_cost.json")))

    return (
        '<div class="scroll"><table class="figures calls">'
        '<tr><th>Call</th><th>What it does</th><th class="num">Cycles</th>'
        f'<th class="num">At 16 MHz</th><th class="num">Stack</th></tr>{rows}</table></div>'
    )
