"""The main pages, with their marks filled in."""

import hashlib
import re

from builder import targets
from builder.cases import (
    count_refused,
    make_case,
    make_exhibit,
    make_verdict_table,
    read_report,
    show_machine_code,
    show_program,
    show_slip,
)
from builder.cluster import make_cluster
from builder.figures import make_bars
from builder.frame import PAGES, frame_page
from builder.job_pages import make_job_list
from builder.library import LIBRARY, make_task_list
from builder.listings import TODAY, make_listing, read_program
from builder.math_results import (
    count_faster_c,
    count_math_functions,
    count_missed_angles,
    count_right_c,
    describe_math_time,
    make_angle_bars,
    make_math_table,
    make_math_times,
    make_math_work,
    make_short_math_table,
    make_text_sizes,
    make_text_table,
)
from builder.paths import BENCH, ROOT, WEB, read_json
from builder.pictures import credit_picture, show_film, show_picture
from builder.results import count_results
from builder.speed import (
    find_mean_behind_best,
    find_mean_time,
    make_cost_table,
    make_since_table,
    make_size_table,
    make_speed_table,
    make_time_pairs,
    make_time_table,
)
from builder.words import read_options
from builder.works import count_parts, make_figure, make_jump_list, make_part_list, say_date

BUILD_TIMES = read_json(BENCH / "buildtime.json")
SIZED = BENCH / "version6_sizes.json"
SIZES = read_json(SIZED) if SIZED.exists() else {}
PARTS = {
    "count": count_results,
    "speed": make_speed_table,
    "jobs": make_job_list,
    "build-time": lambda: make_bars(
        sorted(
            [
                ("Ves", "with its checks", BUILD_TIMES["Ves"]),
                ("C", "GCC -O2", BUILD_TIMES["C GCC -O2"]),
                ("C++", "GCC -O2", BUILD_TIMES["C++ GCC -O2"]),
                ("Ada", "GNAT -O2", BUILD_TIMES["Ada GNAT -O2"]),
                ("C", "Clang -O2", BUILD_TIMES["C Clang -O2"]),
                ("Rust", "opt-level=3", BUILD_TIMES["Rust opt-level=3"]),
            ],
            key=lambda bar: bar[2],
        ),
        "s",
        is_speed=True,
    ),
    "time-mean-best": find_mean_behind_best,
    "build-ves": lambda: f'{BUILD_TIMES["Ves"]:.2f}',
    "build-gcc": lambda: f'{BUILD_TIMES["C GCC -O2"]:.2f}',
    "build-rust": lambda: f'{BUILD_TIMES["Rust opt-level=3"]:.2f}',
    "since": make_since_table,
    "time": make_time_table,
    "time-pairs": make_time_pairs,
    "time-mean": find_mean_time,
    "library-cost": make_cost_table,
    "program-size": make_size_table,
    "all-targets": targets.target_table,
    "planned-targets": targets.planned_lists,
    "target-count": lambda: str(targets.count()),
    "target-count-six": lambda: targets.count_word("six"),
    "works-jump": make_jump_list,
    "works-list": make_part_list,
    "works-figure": make_figure,
    "works-count": count_parts,
    "works-count-whole": lambda: count_parts("whole"),
    "works-count-gap": lambda: count_parts("gap"),
    "works-count-none": lambda: count_parts("none"),
    "works-when": say_date,
    "refused-count": count_refused,
    "tasks": make_task_list,
    "library-count": lambda: str(sum(
        len(row["name"].split()) for family in LIBRARY["there"] for row in family["rows"]
    )),
    "cluster": make_cluster,
    "math-few": make_short_math_table,
    "math-functions": make_math_table,
    "math-work": make_math_work,
    "math-time": make_math_times,
    "math-time-said": describe_math_time,
    "math-count": count_math_functions,
    "angle-missed": count_missed_angles,
    "angle-work": make_angle_bars,
    "text-any": lambda: make_text_table("any"),
    "text-short": lambda: make_text_table("short"),
    "text-size": make_text_sizes,
    "math-c-right": count_right_c,
    "math-c-faster": count_faster_c,
    "compiler-mb": lambda: f'{(SIZES["compiler"] + SIZES["library"]) / 1_000_000:.1f}',
    "compiler-size": lambda: make_bars(
        [
            (
                ("Ves", "with its library", SIZES["compiler"] + SIZES["library"])
                if SIZES else ("Ves", "all 32 targets", 507072)
            ),
            ("GCC", "C and C++ for Arm", 74693504),
            ("Rust", "rustc and LLVM", 372982480),
        ],
        "bytes",
    ),
    "hello-size": lambda: make_bars(
        [
            ("Ves", "", SIZES["hello"]) if SIZES else ("Ves", "first compiler", 288),
            ("C", "GCC, static", 676288),
            ("Ada", "GNAT, static", 1109272),
            ("Rust", "static", 1119664),
            ("C++", "GCC, static", 1799368),
        ],
        "bytes",
    ),
}


SHOWN = {"shown": show_program, "slip": show_slip, "machine": show_machine_code}


def fill_mark(match):
    words = match.group(1).split(" ", 2)

    if words[0] in PARTS:
        return PARTS[words[0]]()

    if words[0] == "verdicts":
        return make_verdict_table(words[1])

    if words[0] == "exhibit":
        return make_exhibit(words[1])

    if words[0] in SHOWN:
        return SHOWN[words[0]](words[1], *words[2].split())

    if words[0] == "report":
        return read_report(*words[1:])

    if words[0] == "case":
        return make_case(words[1])

    if words[0] == "film":
        return show_film(words[1], words[2])

    if words[0] == "picture":
        return show_picture(words[1], words[2])

    if words[0] == "by":
        return credit_picture(words[1])

    opts = read_options(match.group(1))
    source = read_program(words[1], opts.get("lines"))
    title = opts.get("title", "").replace("_", " ")
    tried = TODAY.get(hashlib.sha1(source.rstrip("\n").encode()).hexdigest()[:12], {})

    return make_listing(
        words[0], source, title, opts.get("mark", ""), opts.get("stop", ""),
        said=opts.get("said", ""), today={"says": tried.get("says")},
    )


SKY = ("motion", "webgl", "stars")
SCENES = ("films", "scenes")
SCRIPTS = {
    "index": (*SKY, "globe", *SCENES, "readings", "renew"),
    "why": (*SKY, *SCENES, "renew", "copy"),
    "ecosystem": (*SKY, "ecosystem", "copy"),
    "targets": ("motion", *SCENES),
    "benchmarks": (*SKY, "race"),
    "sponsor": (*SKY, "globe", *SCENES),
    "works": (*SKY, "works"),
    "math": (*SKY, "race"),
    "results": ("results_data", "results"),
}


def fill_pages():
    """The title and the filled body of each page outside the guide."""
    pages = {}

    for name, _, title in PAGES:
        text = (ROOT / "pages" / f"{name}.html").read_text()
        pages[name] = (title, re.sub(r"\{\{([^}]+)\}\}", fill_mark, text))

    return pages


def write_pages(pages):
    for name, (title, body) in pages.items():
        here = "benchmarks" if name == "results" else name
        page = frame_page(title, name, here, body, scripts=SCRIPTS.get(name, ()))
        (ROOT / f"{name}.html").write_text(page)


def write_missing():
    """GitHub serves this page at any depth, so its links start at the root of the site."""
    body = (ROOT / "pages" / "404.html").read_text()
    page = frame_page("No such page, Ves", "missing", "", body, "/veslang-website/")
    (ROOT / "404.html").write_text(page)
