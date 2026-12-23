"""The figures of the Math page."""

import re

from builder.figures import format_number, format_steps, make_bars, make_figure_cell
from builder.results import count_work, read_rows

MATH = read_rows("math.json")


def name_math_kind(row):
    library = row["mode"].removeprefix("GCC -O2, ")
    library = library.replace("newlib, hardware float", "float unit")
    library = library.replace("newlib, software float", "no float unit")

    return "Ves" if row["language"] == "Ves" else f'{row["language"]}, {library}'


def list_judged_math():
    return [row for row in MATH if row["platform"] == "x86-64" and "wrong" in row]


def list_math_of_c(test):
    """Counts the C functions on x86-64 that pass a test."""
    return format_number(sum(test(row) for row in list_judged_math() if row["language"] == "C"))


def count_right_c():
    return list_math_of_c(lambda row: row["wrong"] == 0)


def count_faster_c():
    """Counts the functions where newlib with a float unit takes fewer instructions than Ves."""
    rows = [row for row in MATH if count_work(row) is not None]
    ves = {row["title"]: count_work(row) for row in rows if row["language"] == "Ves"}
    unit = {row["title"]: count_work(row) for row in rows if "hardware" in row["mode"]}

    return f"{sum(round(unit[title]) < round(ves[title]) for title in unit)} of the {len(unit)}"


def make_math_table(titles=()):
    """One row for each function on x86-64, with its inputs and each library's wrong answers."""
    rows = list_judged_math()
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th>']
    out.append("<th>In C</th>")
    heads = ("Inputs tried", "Inputs Ves missed", "Inputs C missed")
    out += [f'<th class="num">{head}</th>' for head in heads]
    out.append("</tr>")

    for title in titles or dict.fromkeys(row["title"] for row in rows):
        here = {row["language"]: row for row in rows if row["title"] == title}
        wrong = {name: row["wrong"] for name, row in here.items()}
        out.append(
            f'<tr><td>{title}</td><td class="num call">{here["C"]["call"]}</td>'
            f'<td class="num">{format_number(here["Ves"]["inputs"])}</td>'
        )

        for name in ("Ves", "C"):
            is_least = wrong[name] == min(wrong.values())
            out.append(make_figure_cell(format_number(wrong[name]), is_least))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def make_math_work():
    """One row for each function counted on Thumb, with the instructions of one call."""
    rows = [row for row in MATH if count_work(row) is not None]
    kinds = sorted({name_math_kind(row) for row in rows}, key=lambda kind: (kind != "Ves", kind))
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th>']
    out += [f'<th class="num">{kind}</th>' for kind in kinds]
    out.append("</tr>")

    for title in dict.fromkeys(row["title"] for row in rows):
        here = {name_math_kind(row): row for row in rows if row["title"] == title}
        low = min(count_work(row) for row in here.values())
        out.append(f"<tr><td>{title}</td>")

        for kind in kinds:
            row = here.get(kind)
            text = format_steps(round(count_work(row))) if row else "no such function"
            out.append(make_figure_cell(text, bool(row) and count_work(row) == low))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


MATH_TIMES = read_rows("math_time.json")
WAYS = [("after", "One by one"), ("beside", "Overlapped")]


def is_faster_always(row, way):
    """Whether Ves took less time than glibc in every pass, by more than 5 percent."""
    return row[f"{way}_range"][1] < 0.95


def is_slower_always(row, way):
    return row[f"{way}_range"][0] > 1.05


def make_math_times():
    """How many times as long as glibc one call takes on this computer."""
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th><th>In C</th>']
    out += [f'<th class="num">{label}</th>' for _, label in WAYS]
    out.append("</tr>")

    for row in MATH_TIMES:
        out.append(f'<tr><td>{row["title"]}</td><td class="num call">{row["call"]}</td>')
        out += [make_figure_cell(f"{row[way]:.2f}×", is_faster_always(row, way)) for way, _ in WAYS]
        out.append("</tr>")

    return "".join(out) + "</table></div>"


def describe_math_time():
    """How many functions each side wins, both ways."""
    said = []

    for way, label in WAYS:
        slower = sum(is_slower_always(row, way) for row in MATH_TIMES)
        faster = sum(is_faster_always(row, way) for row in MATH_TIMES)
        close = len(MATH_TIMES) - slower - faster
        rest = f"{close} are" if close > 1 else "one is"
        won = f"C is faster on {slower} of the {len(MATH_TIMES)} and Ves on {faster}"
        said.append(f"{label}, {won}, and {rest} too close to call.")

    return " ".join(said)


def make_short_math_table():
    """Four functions with the inputs where Ves and C miss the closest number."""
    return make_math_table(("Sine", "Cosine", "e to the power x", "Natural logarithm"))


ANGLE = read_rows("angle_of.json")


def count_missed_angles():
    """How often newlib gives another f32 than the closest one."""
    return f"{ANGLE['missed']['C, newlib'] / ANGLE['pairs'] * 100:.0f} percent"


def make_angle_bars():
    """The instructions of one call, for Ves and for C with and without a float unit."""
    held = [(*name.partition(", ")[::2], count) for name, count in ANGLE["instructions"].items()]

    return make_bars(sorted(held, key=lambda bar: bar[2]), "instr.", is_speed=True)


TEXTS = read_rows("number_text.json")


def make_text_table(numbers):
    """One row for each way between a number and its text, with the instructions of one call."""
    rows = [row for row in TEXTS if row.get("numbers") == numbers]
    kinds = list(dict.fromkeys(row["language"] for row in rows))
    out = ['<div class="scroll"><table class="figures four"><tr><th>Call</th>']
    out += [f'<th class="num">{kind}</th>' for kind in kinds]
    out.append("</tr>")

    for job in dict.fromkeys(row["job"] for row in rows):
        here = [row["instructions"] for row in rows if row["job"] == job]
        cells = "".join(make_figure_cell(format_steps(count), count == min(here)) for count in here)
        name = re.sub(r"[fu]\d\d", lambda kind: f"<code>{kind.group()}</code>", job)
        out.append(f"<tr><td>{name.replace('text to', 'Text to')}</td>{cells}</tr>")

    return "".join(out) + "</table></div>"


def make_text_sizes():
    """What a program grows by when it uses all six calls."""
    about = {"Ves": "", "C": "newlib", "C++": "std::to_chars", "Rust": "core"}
    held = [
        (row["language"], about[row["language"]], row["bytes"]) for row in TEXTS if "bytes" in row
    ]

    return make_bars(sorted(held, key=lambda bar: bar[2]), "bytes")


def count_math_functions():
    return format_number(len(MATH))
