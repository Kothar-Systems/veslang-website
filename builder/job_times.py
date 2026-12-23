"""The time that each build of a benchmark program takes on one computer, in nanoseconds."""

from builder.averages import find_geometric_mean
from builder.benchmark_jobs import JOBS
from builder.figure_tables import make_figure_table
from builder.figures import add_unit, format_number, make_bars, make_figure_cell
from builder.results import read_rows

TIMES = read_rows("time.json")

# The heading of a column and the name of its build in time.json.
BUILDS = [
    ("Ves", "Ves"), ("GCC -O2", "C GCC -O2"), ("GCC -O3", "C GCC -O3"),
    ("Clang -O3", "C Clang -O3"), ("C++ -O2", "C++ GCC -O2"), ("Rust", "Rust opt-level=3"),
    ("Ada", "Ada GNAT -O2"),
]

# Two runs differ by a few percent, so builds that lie within 5 percent have no winner.
TIE = 1.05


def split_build(build):
    language, _, compiler = build.partition(" ")

    return language, compiler


def rank_times(job):
    """The builds of a program with their whole nanoseconds, the fastest first."""
    times = [(round(TIMES[job][build]), build) for _, build in BUILDS]

    return sorted(times, key=lambda row: row[0])


def is_tie(job):
    ranked = rank_times(job)

    return ranked[-1][0] <= ranked[0][0] * TIE


def find_ves_time(ranked):
    return next(time for time, build in ranked if build == "Ves")


def find_mean_time(language, mode):
    """How many times as long as another build Ves takes, as the mean over the programs."""
    ratios = [times["Ves"] / times[f"{language} {mode}"] for times in TIMES.values()]

    return f"{find_geometric_mean(ratios):.2f}"


def find_mean_time_without(left_out_job):
    """The mean time against GCC at -O2 when one of the programs does not count."""
    ratios = [
        times["Ves"] / times["C GCC -O2"]
        for job, times in TIMES.items()
        if job != left_out_job
    ]

    return f"{find_geometric_mean(ratios):.2f}"


def find_mean_behind_best():
    """How many times as long as the fastest build Ves takes, as the mean over the programs."""
    ratios = [times["Ves"] / min(times.values()) for times in TIMES.values()]

    return f"{find_geometric_mean(ratios):.1f}"


def link_job(job):
    title, _ = JOBS[job]

    return f'<a href="results/{job}.html">{title}</a>'


def make_time_cells(job):
    times = [round(TIMES[job][build]) for _, build in BUILDS]
    fastest = min(times)
    has_winner = not is_tie(job)

    return "".join(
        make_figure_cell(add_unit(format_number(time), "ns"), has_winner and time == fastest)
        for time in times
    )


def make_time_table():
    rows = [(link_job(job), make_time_cells(job)) for job in TIMES]

    return make_figure_table("One round of", [heading for heading, _ in BUILDS], rows)


def make_time_pair(job):
    """Ves and the fastest other build."""
    ranked = rank_times(job)
    rival_time, rival = next(row for row in ranked if row[1] != "Ves")
    language, compiler = split_build(rival)
    note = compiler if language in ("C", "C++") else ""

    rows = [("Ves", "", find_ves_time(ranked)), (language, note, rival_time)]
    bars = make_bars(rows, "ns")

    return f"<section><h3>{link_job(job)}</h3>{bars}</section>"


def make_time_pairs():
    return f'<div class="pairs">{"".join(map(make_time_pair, TIMES))}</div>'


def make_job_times(job):
    rows = [(*split_build(build), time) for time, build in rank_times(job)]

    return make_bars(rows, "ns")
