"""The work and the size of one benchmark program on every platform."""

from builder.figure_tables import make_figure_table
from builder.figures import format_bytes, format_steps, make_figure_cell
from builder.platforms import PLATFORMS
from builder.results import count_bytes, count_work, pick_rows

# The heading of a column, the language, and whether version 6 made its builds.
COLUMNS = [
    ("Ves", "Ves", True), ("Ves, old", "Ves", False), ("C", "C", False), ("C++", "C++", False),
    ("Rust", "Rust", False), ("Ada", "Ada", False),
]


def find_least_figure(builds, language, is_version_6, measure_build):
    """Gives None where no build of the language has a figure."""
    figures = [
        measure_build(build)
        for build in builds
        if build["language"] == language and (build["mode"] == "version 6") == is_version_6
    ]

    return min((figure for figure in figures if figure is not None), default=None)


def make_cells(figures, platform, format_figure):
    best = min(figure for figure in figures if figure is not None)

    return "".join(
        make_figure_cell(
            "" if figure is None else format_figure(figure, platform),
            figure == best,
        )
        for figure in figures
    )


def make_job_table(job, measure_build, format_figure):
    """A platform with no figures at all has no row."""
    rows = []

    for platform, name in PLATFORMS.items():
        builds = pick_rows(job=job, platform=platform)
        figures = [
            find_least_figure(builds, language, is_version_6, measure_build)
            for _, language, is_version_6 in COLUMNS
        ]

        if any(figures):
            rows.append((name, make_cells(figures, platform, format_figure)))

    return make_figure_table("Platform", [heading for heading, _, _ in COLUMNS], rows)


def make_job_work(job):
    return make_job_table(job, count_work, format_steps)


def make_job_sizes(job):
    return make_job_table(job, count_bytes, lambda size, _platform: format_bytes(size))
