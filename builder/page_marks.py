"""The marks in the texts of the main pages, such as {{case key}}, and what takes their place."""

import re

from builder import targets
from builder.benchmark_jobs import make_job_list
from builder.call_costs import make_cost_table
from builder.cases import make_case
from builder.cluster import make_cluster
from builder.compiler_figures import (
    format_build_time,
    format_compiler_megabytes,
    make_build_time_bars,
    make_compiler_size_bars,
    make_hello_size_bars,
)
from builder.exhibits import (
    make_exhibit,
    read_report,
    show_machine_code,
    show_mistake,
    show_program,
)
from builder.job_times import (
    find_mean_behind_best,
    find_mean_time,
    find_mean_time_without,
    make_time_pairs,
    make_time_table,
)
from builder.library import count_modules
from builder.listings import make_listing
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
from builder.pictures import credit_picture, show_film, show_picture
from builder.programs import read_program
from builder.results import count_results
from builder.tasks import make_task_list
from builder.verdict_table import count_refused, make_verdict_table
from builder.verdicts import find_verdict
from builder.words import read_options
from builder.work_tables import (
    describe_work_without,
    make_since_table,
    make_size_table,
    make_speed_table,
)
from builder.works import count_parts, make_figure, make_jump_list, make_part_list, say_date

MARK = re.compile(r"\{\{([^}]+)\}\}")

# The first word of a mark. The function takes the second word and the rest, if the mark has them.
FILLERS = {
    "all-targets": targets.make_target_table,
    "angle-missed": count_missed_angles,
    "angle-work": make_angle_bars,
    "build-time": make_build_time_bars,
    "build-ves": lambda: format_build_time("Ves"),
    "by": credit_picture,
    "case": make_case,
    "cluster": make_cluster,
    "compiler-mb": format_compiler_megabytes,
    "compiler-size": make_compiler_size_bars,
    "count": count_results,
    "exhibit": make_exhibit,
    "film": show_film,
    "hello-size": make_hello_size_bars,
    "jobs": make_job_list,
    "library-cost": make_cost_table,
    "library-count": count_modules,
    "machine": show_machine_code,
    "math-c-faster": count_faster_c,
    "math-c-right": count_right_c,
    "math-count": count_math_functions,
    "math-few": make_short_math_table,
    "math-functions": make_math_table,
    "math-time": make_math_times,
    "math-time-said": describe_math_time,
    "math-work": make_math_work,
    "picture": show_picture,
    "planned-targets": targets.make_planned_lists,
    "program-size": make_size_table,
    "refused-count": count_refused,
    "report": read_report,
    "shown": lambda case, program: show_program(case, *program.split()),
    "since": make_since_table,
    "slip": show_mistake,
    "speed": make_speed_table,
    "target-count": lambda: str(targets.count_targets()),
    "target-count-six": lambda: targets.spell_target_count("six"),
    "tasks": make_task_list,
    "text-any": lambda: make_text_table("any"),
    "text-short": lambda: make_text_table("short"),
    "text-size": make_text_sizes,
    "time": make_time_table,
    "time-mean": find_mean_time,
    "time-mean-best": find_mean_behind_best,
    "time-mean-without": find_mean_time_without,
    "time-pairs": make_time_pairs,
    "verdicts": make_verdict_table,
    "work-without": describe_work_without,
    "works-count": count_parts,
    "works-count-gap": lambda: count_parts("gap"),
    "works-count-none": lambda: count_parts("none"),
    "works-count-whole": lambda: count_parts("whole"),
    "works-figure": make_figure,
    "works-jump": make_jump_list,
    "works-list": make_part_list,
    "works-when": say_date,
}


def make_page_listing(language, file_name, words=""):
    """A main page stands alone, so its listings leave out the notes on other listings."""
    options = read_options(words)
    source = read_program(file_name, options.get("lines"))
    verdict = {"says": find_verdict(source).get("says")}

    return make_listing(language, source, options, verdict)


def fill_mark(mark):
    """A mark that starts with the name of a language is a listing."""
    kind, *words = mark.group(1).split(" ", 2)

    if kind in FILLERS:
        return FILLERS[kind](*words)

    return make_page_listing(kind, *words)


def fill_marks(text):
    return MARK.sub(fill_mark, text)
