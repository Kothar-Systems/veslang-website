"""The work and the size of the benchmark programs on each instruction set."""

from builder.averages import find_geometric_mean
from builder.benchmark_jobs import JOBS
from builder.figure_tables import make_figure_table
from builder.figures import format_bytes, format_times, make_figure_cell
from builder.platforms import INSTRUCTION_SETS
from builder.results import count_bytes, count_work, pick_rows

# The heading of a column, the language and the mode of its build.
FAST_BUILDS = [
    ("Ves", "Ves", "version 6"), ("GCC -O2", "C", "GCC -O2"), ("GCC -O3", "C", "GCC -O3"),
    ("Clang -O3", "C", "Clang -O3"), ("C++ -O2", "C++", "GCC -O2"),
    ("Rust", "Rust", "opt-level=3"), ("Ada", "Ada", "GNAT -O2"),
]

SMALL_BUILDS = [
    ("Ves", "Ves", "version 6"), ("GCC -Os", "C", "GCC -Os"), ("GCC -O2", "C", "GCC -O2"),
    ("Clang -Oz", "C", "Clang -Oz"), ("C++ -Os", "C++", "GCC -Os"),
    ("Rust", "Rust", "opt-level=z"), ("Ada", "Ada", "GNAT -Os"),
]

VES_BUILDS = [("First compiler", "Ves", "release"), ("Version 6", "Ves", "version 6")]


def find_work(job, platform, language, mode):
    row = pick_rows(job=job, platform=platform, language=language, mode=mode)[0]

    return count_work(row)


def compare_work(platform, language, mode, jobs=JOBS):
    """The mean over the programs of the work against the C that GCC builds at -O2."""
    return find_geometric_mean([
        find_work(job, platform, language, mode) / find_work(job, platform, "C", "GCC -O2")
        for job in jobs
    ])


def describe_work_without(left_out_job):
    """The least and the most work of Ves over the instruction sets, without one program."""
    jobs = [job for job in JOBS if job != left_out_job]
    factors = [compare_work(platform, "Ves", "version 6", jobs) for platform in INSTRUCTION_SETS]

    return f"{min(factors):.1f} to {max(factors):.1f}"


def make_work_cells(platform, builds, is_best_marked):
    """Factors that read the same are both the best, whatever digits lie behind them."""
    factors = [compare_work(platform, language, mode) for _, language, mode in builds]
    least = format_times(min(factors))

    return "".join(
        make_figure_cell(text, is_best_marked and text == least)
        for text in map(format_times, factors)
    )


def make_work_table(builds, is_best_marked=True):
    rows = [
        (name, make_work_cells(platform, builds, is_best_marked))
        for platform, name in INSTRUCTION_SETS.items()
    ]

    return make_figure_table("Instruction set", [heading for heading, _, _ in builds], rows)


def make_speed_table():
    return make_work_table(FAST_BUILDS)


def make_since_table():
    return make_work_table(VES_BUILDS, is_best_marked=False)


def make_size_cells(platform):
    """The bytes of all the programs together, for each build."""
    totals = [
        sum(map(count_bytes, pick_rows(platform=platform, language=language, mode=mode)))
        for _, language, mode in SMALL_BUILDS
    ]

    least = min(totals)

    return "".join(make_figure_cell(format_bytes(total), total == least) for total in totals)


def make_size_table():
    rows = [(name, make_size_cells(platform)) for platform, name in INSTRUCTION_SETS.items()]

    return make_figure_table("Instruction set", [heading for heading, _, _ in SMALL_BUILDS], rows)
