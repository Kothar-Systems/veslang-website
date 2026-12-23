"""One page for each benchmark program."""

import html
import re

from builder.figures import format_bytes, format_steps, make_bars, make_figure_cell
from builder.frame import frame_page
from builder.highlight import highlight, whole_switch
from builder.paths import BENCH, ROOT
from builder.results import (
    CHECKED,
    JOBS,
    LANGUAGES,
    PLATFORMS,
    SIX,
    count_work,
    find_best,
    write_index,
)
from builder.speed import is_tie, name_build, rank_times


def write_benchmarks():
    write_index()
    (ROOT / "results").mkdir(exist_ok=True)

    for job, (title, about) in JOBS.items():
        page = frame_page(
            f"{title}, Ves benchmarks", "job", "benchmarks", make_job_page(job), "../", about,
            ("race.js", "copy.js"),
        )
        (ROOT / "results" / f"{job}.html").write_text(page)


def make_job_table(job, what, say):
    out = ['<div class="scroll"><table class="figures"><tr><th>Platform</th>']
    heads = [name for name, _, _ in LANGUAGES]

    if SIX:
        heads = ["Ves", "Ves, old", *heads[1:]]

    out += [f'<th class="num">{name}</th>' for name in heads]
    out.append("</tr>")

    for platform, label in PLATFORMS.items():
        values = [find_best(job, platform, name, what) for name, _, _ in LANGUAGES]

        if SIX:
            values.insert(0, find_best(job, platform, "Ves", what, six=True))

        if not any(values):
            continue

        low = min(value for value in values if value is not None)
        out.append(f"<tr><td>{label}</td>")

        for value in values:
            text = "" if value is None else say(value, platform)
            out.append(make_figure_cell(text, value == low))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def show_source(job, ending, language):
    path = BENCH / job / f"{job}.{ending}"

    if SIX and ending == "ves":
        path, language = BENCH / job / "six.ves", "ves"

    text = path.read_text()
    body = highlight(text, language)

    return (
        f'<figure class="code"><pre tabindex="0"><code>{body}</code></pre>'
        f"{whole_switch(body)}</figure>"
    )


def make_job_times(job):
    held = [(*name_build(name), spent) for spent, name in rank_times(job)]

    return make_bars(held, "ns", is_speed=True)


PLACES = ["first", "second", "third", "fourth", "fifth", "sixth", "last"]
SPREAD = 1.07


def describe_build(name):
    language, note = name_build(name)
    build = f"{language} from {note}" if language in ("C", "C++") else language

    return re.sub(r"(-O\d)", r"<code>\1</code>", build)


def describe_place(job):
    """Where Ves comes among the seven builds. Times within the spread of the runs are level."""
    ranked = rank_times(job)

    if is_tie(job):
        return "All seven tie."

    fastest, winner = ranked[0]
    spent = next(time for time, name in ranked if name == "Ves")

    if spent == fastest:
        return "Ves is the fastest of the seven."

    place = PLACES[sum(time * SPREAD < spent for time, _ in ranked)]
    level = [
        describe_build(name) for time, name in ranked
        if name != "Ves" and max(time, spent) <= min(time, spent) * SPREAD
    ]
    beside = f", level with {' and '.join(level)}" if level else ""
    longer = f"{spent / fastest:.1f}"

    return (
        f"{describe_build(winner)} is the fastest. Ves comes {place} of seven{beside}, and takes "
        f"{longer} times as long."
    )


def make_job_page(job):
    title, about = JOBS[job]
    labels, panes = [], []

    for place, (name, ending, language) in enumerate(LANGUAGES, 1):
        checked = " checked" if place == 1 else ""
        labels.append(
            f'<input type="radio" name="code" id="code-{place}"{checked}>'
            f'<label for="code-{place}">{name}</label>'
        )
        panes.append(f'<div class="pane">{show_source(job, ending, language)}</div>')

    checked = CHECKED.get(job, "A separate Python version gives the same answers.")
    age = "" if SIX else "This Ves is our first compiler's syntax, which is older than version 6. "

    return f"""<main id="main" class="wrap plain">
<p class="back"><a href="../benchmarks.html">Benchmarks</a></p>
<h1>{title}</h1>
<p class="about">{html.escape(about, quote=False)}</p>

<h2>The code</h2>
<div class="tabs five-tabs">
{"".join(labels)}
{"".join(panes)}
</div>
<p class="say after">{age}{checked}</p>

<h2>Time for one round</h2>
<p class="say">A round is the whole job once, as the line at the top says.
{describe_place(job)} A longer bar is faster.</p>
<p class="say">We timed them on one core of a Ryzen 7 8845HS and kept the best of 90 turns, taken in
six passes. Two halves of the passes lie within 7 % of each other.</p>
{make_job_times(job)}

<h2>Work for one round</h2>
<p class="say">Instructions for the fastest build in each language, counted one by one. On the two
Arduinos it's clock cycles, at 16 MHz. Less is better. All of this ran in an emulator. <b>Ves</b>
ran as a Linux program with the instruction set of that row, and the others ran on a simulated
board, except on x86-64. <b>Ves, old</b> is our first compiler. An empty place means that we have no
number.</p>
{make_job_table(job, count_work, format_steps)}

<h2>Size</h2>
<p class="say">The smallest build in each language, with the start-up code and the code that prints
the answer. 1 KB is 1,000 bytes.</p>
{make_job_table(job, lambda row: row["bytes"], lambda count, _: format_bytes(count))}
<p class="say after"><a href="../results.html?program={job}">Every build of this program</a></p>
</main>
"""


def make_job_list():
    out = ['<table class="rows two">']

    for job, (title, about) in JOBS.items():
        out.append(
            f'<tr><td><a href="results/{job}.html">{title}</a></td>'
            f"<td>{html.escape(about, quote=False)}</td></tr>"
        )

    return "\n".join(out + ["</table>"])
