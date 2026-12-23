"""Where Ves comes among the builds of a benchmark program."""

import re

from builder.job_times import find_ves_time, is_tie, rank_times, split_build

PLACES = ["first", "second", "third", "fourth", "fifth", "sixth", "last"]

# Two runs of one build can differ by this factor, so times within it are level.
SPREAD = 1.07


def describe_build(build):
    language, compiler = split_build(build)
    name = f"{language} from {compiler}" if language in ("C", "C++") else language

    return re.sub(r"(-O\d)", r"<code>\1</code>", name)


def list_level_builds(ranked, ves_time):
    return [
        describe_build(build)
        for time, build in ranked
        if build != "Ves" and max(time, ves_time) <= min(time, ves_time) * SPREAD
    ]


def describe_place(job):
    ranked = rank_times(job)
    ves_time = find_ves_time(ranked)
    fastest_time, fastest_build = ranked[0]

    if is_tie(job):
        return "All seven tie."

    if ves_time == fastest_time:
        return "Ves is the fastest of the seven."

    place = PLACES[sum(time * SPREAD < ves_time for time, _ in ranked)]
    level_builds = list_level_builds(ranked, ves_time)
    level = f", level with {' and '.join(level_builds)}" if level_builds else ""

    return (
        f"{describe_build(fastest_build)} is the fastest. Ves comes {place} of seven{level}, and "
        f"takes {ves_time / fastest_time:.1f} times as long."
    )
