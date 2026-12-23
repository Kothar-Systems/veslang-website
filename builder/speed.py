"""The tables and charts of the Benchmarks page."""

import math

from builder.figures import (
    add_unit,
    format_bytes,
    format_number,
    format_times,
    make_bars,
    make_figure_cell,
)
from builder.results import (
    JOBS,
    INSTRUCTION_SETS,
    SIX,
    count_work,
    find_mean_ratio,
    list_six_platforms,
    pick_rows,
    read_rows,
)


def make_platform_table(platforms, kinds, what=count_work, base="GCC -O2", mark_best=True):
    """Rows of platforms with the work or the bytes of each build against one build of the C."""
    out = ['<div class="scroll"><table class="figures"><tr><th>Instruction set</th>']
    out += [f'<th class="num">{label}</th>' for label, _, _ in kinds]
    out.append("</tr>")

    for platform in platforms:
        out.append(f"<tr><td>{INSTRUCTION_SETS[platform]}</td>")

        factors = [
            find_mean_ratio(platform, language, mode, what, base)
            if pick_rows(platform=platform, language=language, mode=mode) else None
            for _, language, mode in kinds
        ]
        least = min(factor for factor in factors if factor is not None)

        for factor in factors:
            text = "" if factor is None else format_times(factor)
            out.append(make_figure_cell(text, mark_best and text == format_times(least)))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def make_speed_table():
    others = [
        ("GCC -O2", "C", "GCC -O2"), ("GCC -O3", "C", "GCC -O3"), ("Clang -O3", "C", "Clang -O3"),
        ("C++ -O2", "C++", "GCC -O2"), ("Rust", "Rust", "opt-level=3"), ("Ada", "Ada", "GNAT -O2"),
    ]

    if SIX:
        return make_platform_table(list_six_platforms(), [("Ves", "Ves", "version 6"), *others])

    first = ("x86-64", "raspi4", "rv64", "sifive", "microbit", "stm32f405", "uno")

    return make_platform_table(first, [("Ves", "Ves", "release"), *others])


def make_size_table():
    kinds = [
        ("Ves", "Ves", "version 6"), ("GCC -Os", "C", "GCC -Os"), ("GCC -O2", "C", "GCC -O2"),
        ("Clang -Oz", "C", "Clang -Oz"), ("C++ -Os", "C++", "GCC -Os"),
        ("Rust", "Rust", "opt-level=z"), ("Ada", "Ada", "GNAT -Os"),
    ]
    out = ['<div class="scroll"><table class="figures"><tr><th>Instruction set</th>']
    out += [f'<th class="num">{label}</th>' for label, _, _ in kinds]
    out.append("</tr>")

    for platform in list_six_platforms():
        sums = [
            sum(row["bytes"] for row in pick_rows(platform=platform, language=language, mode=mode))
            for _, language, mode in kinds
        ]
        out.append(f"<tr><td>{INSTRUCTION_SETS[platform]}</td>")

        for total in sums:
            out.append(make_figure_cell(format_bytes(total), total == min(sums)))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


TIMES = read_rows("time.json")
TIMED = [
    ("Ves", "Ves"), ("GCC -O2", "C GCC -O2"), ("GCC -O3", "C GCC -O3"),
    ("Clang -O3", "C Clang -O3"), ("C++ -O2", "C++ GCC -O2"),
    ("Rust", "Rust opt-level=3"), ("Ada", "Ada GNAT -O2"),
]


def make_time_table():
    """The time of one round of each job on this computer, in nanoseconds.

    The fastest is marked. A row that lies within 5 percent is a tie and has no mark.
    """
    out = ['<div class="scroll"><table class="figures"><tr><th>One round of</th>']
    out += [f'<th class="num">{label}</th>' for label, _ in TIMED]
    out.append("</tr>")

    for job, held in TIMES.items():
        out.append(f'<tr><td><a href="results/{job}.html">{JOBS[job][0]}</a></td>')

        fastest = round(min(held.values()))

        for _, name in TIMED:
            spent = round(held[name])
            text = add_unit(format_number(spent), "ns")
            out.append(make_figure_cell(text, spent == fastest and not is_tie(job)))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def find_mean_time():
    """How much longer Ves takes than GCC at -O2, as the geometric mean over the jobs."""
    logs = [math.log(held["Ves"] / held["C GCC -O2"]) for held in TIMES.values()]

    return f"{math.exp(sum(logs) / len(logs)):.1f}"


def find_mean_behind_best():
    """How much longer Ves takes than the fastest build, as the geometric mean over the jobs."""
    logs = [math.log(held["Ves"] / min(held.values())) for held in TIMES.values()]

    return f"{math.exp(sum(logs) / len(logs)):.1f}"


COSTS = read_rows("library_cost.json")
HERTZ = 16_000_000


def make_cost_table():
    """What a call of the library costs at most on an STM32F405 at its first clock."""
    heads = ("Cycles", "At 16 MHz", "Stack")
    out = ['<div class="scroll"><table class="figures calls">']
    out.append("<tr><th>Call</th><th>What it does</th>")
    out += [f'<th class="num">{head}</th>' for head in heads]
    out.append("</tr>")

    for row in COSTS:
        spent = row["cycles"] / HERTZ * 1_000_000
        unit = "µs"

        if spent >= 10_000:
            spent, unit = spent / 1000, "ms"

        text = f"{spent:.1f}" if spent < 100 else format_number(round(spent))
        out.append(
            f'<tr><td><code>{row["call"]}</code></td><td>{row["about"]}</td>'
            f'<td class="num">{add_unit(format_number(row["cycles"]), "cycles")}</td>'
            f'<td class="num">{add_unit(text, unit)}</td>'
            f'<td class="num">{add_unit(row["stack"], "bytes")}</td></tr>'
        )

    return "".join(out) + "</table></div>"


def make_since_table():
    return make_platform_table(
        list_six_platforms(),
        [("First compiler", "Ves", "release"), ("Version 6", "Ves", "version 6")],
        mark_best=False,
    )


def name_build(name):
    language, _, note = name.partition(" ")

    return language, note


def rank_times(job):
    """The builds of a job with their whole nanoseconds, the fastest first."""
    held = [(round(TIMES[job][name]), name) for _, name in TIMED]

    return sorted(held, key=lambda build: build[0])


def is_tie(job):
    """Two runs differ by a few percent, so builds that lie within 5 percent have no winner."""
    ranked = rank_times(job)

    return ranked[-1][0] <= ranked[0][0] * 1.05


def make_time_pairs():
    """Ves and the fastest other build of each job, with a longer bar for a shorter time."""
    out = ['<div class="pairs">']

    for job in TIMES:
        ranked = rank_times(job)
        others = [(spent, name) for spent, name in ranked if name != "Ves"]
        spent = next(time for time, name in ranked if name == "Ves")
        least, rival = others[0]
        language, note = name_build(rival)
        rows = [("Ves", "", spent), (language, note if language in ("C", "C++") else "", least)]
        out.append(f'<section><h3><a href="results/{job}.html">{JOBS[job][0]}</a></h3>')
        out.append(make_bars(rows, "ns", is_speed=True) + "</section>")

    return "".join(out) + "</div>"
