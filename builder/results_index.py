"""The file with every result, for the script of the results page."""

import json

from builder.benchmark_jobs import JOBS
from builder.paths import WEB
from builder.platforms import PLATFORMS
from builder.results import RESULTS, count_work

MODES = {
    "version 6": "version 6",
    "release": "first compiler",
    "release --keep-rules": "first compiler, run-time checks kept",
    "opt-level=3": "rustc opt-level=3",
    "opt-level=z": "rustc opt-level=z",
}

SCRIPT = """\
/* Written by make.py from bench/results.json. A row holds the places of the program, the
platform and the build in the lists below, then bytes, work and how many times the best. */
window.VES_RESULTS = {lists},"rows":[
{rows}
]}};
"""


def write_short_json(value):
    return json.dumps(value, separators=(",", ":"))


def list_least_work():
    least_work = {}

    for result in RESULTS:
        place = (result["job"], result["platform"])
        work = count_work(result)

        if work:
            least_work[place] = min(work, least_work.get(place, work))

    return least_work


def compare_with_best(result, least_work):
    """How many times the least work the build takes, or 0 where nobody counted."""
    if not count_work(result):
        return 0

    return round(count_work(result) / least_work[result["job"], result["platform"]], 2)


def make_result_rows(jobs, platforms, builds):
    """Each row has the places of its names in the three lists, so the file holds a name once."""
    least_work = list_least_work()

    return [
        [
            jobs.index(result["job"]),
            platforms.index(result["platform"]),
            builds.index((result["language"], result["mode"])),
            result["bytes"],
            count_work(result) or 0,
            compare_with_best(result, least_work),
        ]
        for result in RESULTS
    ]


def write_results_index():
    jobs = list(JOBS)
    platforms = list(PLATFORMS)
    builds = sorted({(result["language"], result["mode"]) for result in RESULTS})

    lists = {
        "jobs": [[job, title] for job, (title, _) in JOBS.items()],
        "platforms": [[platform, name] for platform, name in PLATFORMS.items()],
        "kinds": [[language, MODES.get(mode, mode)] for language, mode in builds],
        "cycles": [platforms.index("uno"), platforms.index("mega")],
    }

    rows = sorted(make_result_rows(jobs, platforms, builds))

    script = SCRIPT.format(
        lists=write_short_json(lists).removesuffix("}"),
        rows=",\n".join(map(write_short_json, rows)),
    )

    (WEB / "scripts" / "results_data.js").write_text(script)
