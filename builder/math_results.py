"""The figures of the Math page."""

import re

from builder.figures import (
    format_number,
    format_steps,
    make_bars,
    make_figure_cell,
    make_figure_table,
)
from builder.results import count_work, read_rows

ANSWERS = read_rows("math.json")
TIMES = read_rows("math_time.json")
ANGLE = read_rows("angle_of.json")
NUMBER_TEXTS = read_rows("number_text.json")

SHORT_TABLE_TITLES = ("Sine", "Cosine", "e to the power x", "Natural logarithm")
TIMED_WAYS = {"after": "One by one", "beside": "Overlapped"}
TEXT_LIBRARIES = {"Ves": "", "C": "newlib", "C++": "std::to_chars", "Rust": "core"}


def list_judged_rows():
    return [row for row in ANSWERS if row["platform"] == "x86-64" and "wrong" in row]


def list_counted_rows():
    return [row for row in ANSWERS if count_work(row) is not None]


def list_unique(rows, field):
    return list(dict.fromkeys(row[field] for row in rows))


def count_math_functions():
    return format_number(len(ANSWERS))


def count_right_c():
    """Counts the C functions on x86-64 that miss no input."""
    c_rows = [row for row in list_judged_rows() if row["language"] == "C"]

    return format_number(sum(row["wrong"] == 0 for row in c_rows))


def count_faster_c():
    """Counts the functions where newlib with a float unit takes fewer instructions than Ves."""
    rows = list_counted_rows()
    ves_work = {row["title"]: count_work(row) for row in rows if row["language"] == "Ves"}
    unit_work = {row["title"]: count_work(row) for row in rows if "hardware" in row["mode"]}
    faster_count = sum(round(work) < round(ves_work[title]) for title, work in unit_work.items())

    return f"{faster_count} of the {len(unit_work)}"


def make_judged_row(title):
    answers = {row["language"]: row for row in list_judged_rows() if row["title"] == title}
    least_wrong = min(row["wrong"] for row in answers.values())
    wrong_cells = "".join(
        make_figure_cell(format_number(row["wrong"]), row["wrong"] == least_wrong)
        for row in (answers["Ves"], answers["C"])
    )

    return (
        f'<tr><td>{title}</td><td class="num call">{answers["C"]["call"]}</td>'
        f'<td class="num">{format_number(answers["Ves"]["inputs"])}</td>{wrong_cells}</tr>'
    )


def make_math_table(titles=()):
    """The inputs that each library misses. No titles stand for all of them."""
    titles = titles or list_unique(list_judged_rows(), "title")

    return make_figure_table(
        ("Function", "In C"),
        ("Inputs tried", "Inputs Ves missed", "Inputs C missed"),
        map(make_judged_row, titles),
    )


def make_short_math_table():
    return make_math_table(SHORT_TABLE_TITLES)


def name_math_build(row):
    if row["language"] == "Ves":
        return "Ves"

    library = row["mode"].removeprefix("GCC -O2, ")
    library = library.replace("newlib, hardware float", "float unit")
    library = library.replace("newlib, software float", "no float unit")

    return f'{row["language"]}, {library}'


def make_work_cell(work, least_work):
    if work is None:
        return make_figure_cell("no such function")

    return make_figure_cell(format_steps(round(work)), work == least_work)


def make_work_row(title, builds):
    rows = [row for row in list_counted_rows() if row["title"] == title]
    work = {name_math_build(row): count_work(row) for row in rows}
    least_work = min(work.values())
    cells = "".join(make_work_cell(work.get(build), least_work) for build in builds)

    return f"<tr><td>{title}</td>{cells}</tr>"


def make_math_work():
    """The instructions of one call on Thumb."""
    rows = list_counted_rows()
    builds = sorted(set(map(name_math_build, rows)), key=lambda build: (build != "Ves", build))
    titles = list_unique(rows, "title")

    return make_figure_table(
        ("Function",),
        builds,
        [make_work_row(title, builds) for title in titles],
    )


def is_always_faster(row, way):
    """Whether Ves took less time than glibc in every pass, by more than 5 percent."""
    return row[f"{way}_range"][1] < 0.95


def is_always_slower(row, way):
    return row[f"{way}_range"][0] > 1.05


def make_time_row(row):
    cells = "".join(
        make_figure_cell(f"{row[way]:.2f}×", is_always_faster(row, way)) for way in TIMED_WAYS
    )

    return f'<tr><td>{row["title"]}</td><td class="num call">{row["call"]}</td>{cells}</tr>'


def make_math_times():
    """How many times as long as glibc one call takes on this computer."""
    return make_figure_table(("Function", "In C"), TIMED_WAYS.values(), map(make_time_row, TIMES))


def describe_timed_way(way, label):
    slower_count = sum(is_always_slower(row, way) for row in TIMES)
    faster_count = sum(is_always_faster(row, way) for row in TIMES)
    close_count = len(TIMES) - slower_count - faster_count
    close = f"{close_count} are" if close_count > 1 else "one is"

    return (
        f"{label}, C is faster on {slower_count} of the {len(TIMES)} and Ves on {faster_count}, "
        f"and {close} too close to call."
    )


def describe_math_time():
    return " ".join(describe_timed_way(way, label) for way, label in TIMED_WAYS.items())


def count_missed_angles():
    """How often newlib gives another f32 than the closest one."""
    return f"{ANGLE['missed']['C, newlib'] / ANGLE['pairs'] * 100:.0f} percent"


def make_angle_bars():
    """The instructions of one call, for Ves and for C with and without a float unit."""
    bars = []

    for build, count in sorted(ANGLE["instructions"].items(), key=lambda pair: pair[1]):
        language, _, float_unit = build.partition(", ")
        bars.append((language, float_unit, count))

    return make_bars(bars, "instr.", is_speed=True)


def make_text_row(job, rows):
    counts = [row["instructions"] for row in rows if row["job"] == job]
    least_count = min(counts)
    cells = "".join(
        make_figure_cell(format_steps(count), count == least_count) for count in counts
    )

    call = re.sub(r"[fu]\d\d", r"<code>\g<0></code>", job).replace("text to", "Text to")

    return f"<tr><td>{call}</td>{cells}</tr>"


def make_text_table(numbers):
    """The instructions of one call for each way between a number and its text."""
    rows = [row for row in NUMBER_TEXTS if row.get("numbers") == numbers]

    return make_figure_table(
        ("Call",),
        list_unique(rows, "language"),
        [make_text_row(job, rows) for job in list_unique(rows, "job")],
        "figures four",
    )


def make_text_sizes():
    """What a program grows by when it uses all six calls."""
    rows = [row for row in NUMBER_TEXTS if "bytes" in row]
    rows.sort(key=lambda row: row["bytes"])
    bars = [(row["language"], TEXT_LIBRARIES[row["language"]], row["bytes"]) for row in rows]

    return make_bars(bars, "bytes")
