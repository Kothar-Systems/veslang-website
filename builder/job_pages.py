"""One page for each benchmark program."""

import html

from builder.benchmark_jobs import JOBS
from builder.frame import frame_page
from builder.highlight import highlight, make_fold_switch
from builder.job_ranks import describe_place
from builder.job_tables import make_job_sizes, make_job_work
from builder.job_times import make_job_times
from builder.paths import BENCH, ROOT
from builder.tabs import make_tab

# The label of a tab, the file in the folder of the program and how to color it.
SOURCES = [
    ("Ves", "six.ves", "ves"), ("C", "{job}.c", "c"), ("C++", "{job}.cpp", "cpp"),
    ("Rust", "{job}.rs", "rust"), ("Ada", "{job}.adb", "ada"),
]

CHECKS = {
    "crc32": "Python's zlib gives the same answers.",
    "sha256": "Python's hashlib gives the same answers.",
    "aes128": "The first block is the test vector of FIPS 197. This AES looks up a table by bytes "
    "of the key, so its time can give the key away through a cache. The one in our library uses "
    "no table.",
    "chacha20": "The first block is the test vector of RFC 8439.",
}

COMMON_CHECK = "A separate Python version gives the same answers."
PAGE = """<main id="main" class="wrap plain">
<p class="back"><a href="../benchmarks.html">Benchmarks</a></p>
<h1>{title}</h1>
<p class="about">{about}</p>

<h2>The code</h2>
<div class="tabs five-tabs">
{tabs}
{panes}
</div>
<p class="say after">{check}</p>

<h2>Time for one round</h2>
<p class="say">A round is the whole job once, as the line at the top says.
{place} A longer bar is faster.</p>
<p class="say">We timed them on one core of a Ryzen 7 8845HS and kept the best of 90 turns, taken in
six passes. Two halves of the passes lie within 7 % of each other.</p>
{times}

<h2>Work for one round</h2>
<p class="say">Instructions for the fastest build in each language, counted one by one. On the two
Arduinos it's clock cycles, at 16 MHz. Less is better. All of this ran in an emulator. <b>Ves</b>
ran as a Linux program with the instruction set of that row, and the others ran on a simulated
board, except on x86-64. <b>Ves, old</b> is our first compiler. An empty place means that we have no
number.</p>
{work}

<h2>Size</h2>
<p class="say">The smallest build in each language, with the start-up code and the code that prints
the answer. 1 KB is 1,000 bytes.</p>
{sizes}
<p class="say after"><a href="../results.html?program={job}">Every build of this program</a></p>
</main>
"""


def make_source_pane(job, file_name, language):
    source = (BENCH / job / file_name.format(job=job)).read_text()
    body = highlight(source, language)

    return (
        '<div class="pane"><figure class="code">'
        f'<pre tabindex="0"><code>{body}</code></pre>{make_fold_switch(body)}</figure></div>'
    )


def make_job_body(job):
    title, about = JOBS[job]
    labels = [label for label, _, _ in SOURCES]
    tabs = [
        make_tab("code", number, label, is_open=(number == 1))
        for number, label in enumerate(labels, 1)
    ]

    panes = [make_source_pane(job, file_name, language) for _, file_name, language in SOURCES]

    return PAGE.format(
        job=job,
        title=title,
        about=html.escape(about, quote=False),
        tabs="".join(tabs),
        panes="".join(panes),
        check=CHECKS.get(job, COMMON_CHECK),
        place=describe_place(job),
        times=make_job_times(job),
        work=make_job_work(job),
        sizes=make_job_sizes(job),
    )


def write_job_pages():
    (ROOT / "results").mkdir(exist_ok=True)

    for job, (title, about) in JOBS.items():
        page = frame_page(
            f"{title}, Ves benchmarks",
            "job",
            "benchmarks",
            make_job_body(job),
            "../",
            about,
            ("race", "copy"),
        )

        (ROOT / "results" / f"{job}.html").write_text(page)
