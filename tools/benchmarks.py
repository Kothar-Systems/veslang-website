"""The benchmark pages: what each program does, the tables and the index of every result."""

import html
import json
import math
import pathlib
import re

from highlight import highlight, whole_switch

ROOT = pathlib.Path(__file__).resolve().parent.parent
BENCH = ROOT / "bench"
RESULTS = json.loads((BENCH / "results.json").read_text())


def rows_of(name):
    path = BENCH / name

    return json.loads(path.read_text()) if path.exists() else []


SIX = rows_of("version6.json")
RESULTS += SIX

JOBS = {
    "crc32": ("CRC-32", "Checks 256 bytes, four bits at a time. Zip files and Ethernet frames "
              "carry this check."),
    "sha256": ("SHA-256", "Hashes a 32 byte digest over and over. Secure boot uses it to check "
               "that nobody changed the firmware."),
    "aes128": ("AES-128", "Encrypts a 16 byte block, with the S-box as its only table. Bluetooth "
               "and Zigbee radios use it."),
    "chacha20": ("ChaCha20", "Makes a 64 byte block of key stream. It's the cipher you pick when "
                 "the chip has no AES hardware."),
    "fir": ("FIR filter", "Runs 64 samples through 16 taps in 16 bit fixed point. It cleans up "
            "what a sensor reads."),
    "matrix": ("Matrix product", "Multiplies two 6 by 6 matrices in 16.16 fixed point, the size a "
               "Kalman filter needs to track position and speed."),
    "heapsort": ("Heapsort", "Sorts 128 numbers with no recursion and no extra memory, so the time "
                 "it takes has a limit."),
    "ipv4": ("IPv4 headers", "Checks and forwards eight packet headers: version, length, checksum "
             "and time to live."),
    "cobs": ("COBS framing", "Packs 128 bytes so they can go down a serial line, then unpacks "
             "them."),
    "ccsds": ("Space packets", "Builds a CCSDS telemetry packet with a CRC-16 and checks it at the "
              "other end. Spacecraft send their data home in these."),
    "pid": ("PID loop", "Runs 100 steps of a loop that drives a motor to a position."),
    "cordic": ("CORDIC", "Works out 16 sines with shifts and adds, for chips with no floating "
               "point."),
}

CHECKED = {
    "crc32": "Python's zlib gives the same answers.",
    "sha256": "Python's hashlib gives the same answers.",
    "aes128": "The first block is the test vector of FIPS 197.",
    "chacha20": "The first block is the test vector of RFC 8439.",
}

PLATFORMS = {
    "x86-64": "x86-64 Linux",
    "x86-32": "x86 32 bit Linux",
    "aarch64": "AArch64 Linux",
    "raspi4": "Raspberry Pi 4, Cortex-A72",
    "arm": "Arm Linux, Thumb code",
    "raspi2": "Raspberry Pi 2, Cortex-A7",
    "zynq": "Zynq-7000, Cortex-A9",
    "an536": "MPS3 AN536, Cortex-R52",
    "microbit": "micro:bit, Cortex-M0",
    "stm32f100": "STM32F100, Cortex-M3",
    "stm32f405": "STM32F405, Cortex-M4F",
    "an505": "MPS2 AN505, Cortex-M33",
    "an547": "MPS3 AN547, Cortex-M55",
    "riscv64": "RISC-V 64 bit Linux",
    "rv64": "RISC-V 64 bit board",
    "riscv32": "RISC-V 32 bit Linux",
    "sifive": "SiFive E, RISC-V 32 bit",
    "uno": "Arduino Uno, ATmega328P",
    "mega": "Arduino Mega, ATmega2560",
}

LANGUAGES = [
    ("Ves", "ves", "today"), ("C", "c", "c"), ("C++", "cpp", "cpp"), ("Rust", "rs", "rust"),
    ("Ada", "adb", "ada"),
]

MODES = {
    "version 6": "version 6",
    "release": "first compiler",
    "release --keep-rules": "first compiler, run-time checks kept",
    "opt-level=3": "rustc opt-level=3",
    "opt-level=z": "rustc opt-level=z",
}


def work(row):
    return row.get("instructions", row.get("cycles"))


def number(count):
    return f"{count:,}"


def pick(job=None, platform=None, language=None, mode=None):
    return [
        row for row in RESULTS
        if (job is None or row["job"] == job) and (platform is None or row["platform"] == platform)
        and (language is None or row["language"] == language)
        and (mode is None or row["mode"] == mode)
    ]


def ratio(platform, language, mode, what=work, base="GCC -O2"):
    """The mean over the twelve programs of the work or the bytes against one build of the C."""
    logs = []

    for job in JOBS:
        one = what(pick(job, platform, language, mode)[0])
        first = what(pick(job, platform, "C", base)[0])
        logs.append(math.log(one / first))

    return math.exp(sum(logs) / len(logs))


def times(factor):
    return f"{factor:.1f}×" if factor < 10 else f"{factor:.0f}×"


def with_unit(text, unit):
    """A figure with its unit in small print."""
    return f'{text} <span class="unit">{unit}</span>'


def amount(count):
    """Bytes as a person reads them, with 1 KB as 1,000 bytes."""

    if count < 1000:
        return with_unit(number(count), "bytes")

    if count < 1_000_000:
        return with_unit(f"{count / 1000:.1f}" if count < 100_000 else f"{count / 1000:.0f}", "KB")

    digits = 1 if count < 100_000_000 else 0

    return with_unit(f"{count / 1_000_000:.{digits}f}", "MB")


def steps(count, platform=""):
    """A count of instructions, or of cycles on the two Arduinos."""
    return with_unit(number(count), "cycles" if platform in ("uno", "mega") else "instr.")


def figure_cell(text, is_best=False):
    """A cell with a number, marked when it's the best of its row."""
    inside = f'<span class="best">{text}</span>' if is_best else text

    return f'<td class="num">{inside}</td>'


def table_of(platforms, kinds, what=work, base="GCC -O2", mark_best=True):
    """Rows of platforms with the work or the bytes of each build against one build of the C."""
    out = ['<div class="scroll"><table class="figures"><tr><th>Platform</th>']
    out += [f'<th class="num">{label}</th>' for label, _, _ in kinds]
    out.append("</tr>")

    for platform in platforms:
        out.append(f"<tr><td>{PLATFORMS[platform]}</td>")

        factors = [
            ratio(platform, language, mode, what, base)
            if pick(platform=platform, language=language, mode=mode) else None
            for _, language, mode in kinds
        ]
        least = min(factor for factor in factors if factor is not None)

        for factor in factors:
            text = "" if factor is None else times(factor)
            out.append(figure_cell(text, mark_best and text == times(least)))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def six_platforms():
    return [platform for platform in PLATFORMS if any(row["platform"] == platform for row in SIX)]


def speed_table():
    others = [
        ("GCC -O2", "C", "GCC -O2"), ("GCC -O3", "C", "GCC -O3"), ("Clang -O3", "C", "Clang -O3"),
        ("C++ -O2", "C++", "GCC -O2"), ("Rust", "Rust", "opt-level=3"), ("Ada", "Ada", "GNAT -O2"),
    ]

    if SIX:
        return table_of(six_platforms(), [("Ves", "Ves", "version 6"), *others])

    first = ("x86-64", "raspi4", "rv64", "sifive", "microbit", "stm32f405", "uno")

    return table_of(first, [("Ves", "Ves", "release"), *others])


def size_table():
    kinds = [
        ("Ves", "Ves", "version 6"), ("GCC -Os", "C", "GCC -Os"), ("GCC -O2", "C", "GCC -O2"),
        ("Clang -Oz", "C", "Clang -Oz"), ("C++ -Os", "C++", "GCC -Os"),
        ("Rust", "Rust", "opt-level=z"), ("Ada", "Ada", "GNAT -Os"),
    ]
    out = ['<div class="scroll"><table class="figures"><tr><th>Platform</th>']
    out += [f'<th class="num">{label}</th>' for label, _, _ in kinds]
    out.append("</tr>")

    for platform in six_platforms():
        sums = [
            sum(row["bytes"] for row in pick(platform=platform, language=language, mode=mode))
            for _, language, mode in kinds
        ]
        out.append(f"<tr><td>{PLATFORMS[platform]}</td>")

        for total in sums:
            out.append(figure_cell(amount(total), total == min(sums)))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


TIMES = rows_of("time.json")
TIMED = [
    ("Ves", "Ves"), ("GCC -O2", "C GCC -O2"), ("GCC -O3", "C GCC -O3"),
    ("Clang -O3", "C Clang -O3"), ("C++ -O2", "C++ GCC -O2"),
    ("Rust", "Rust opt-level=3"), ("Ada", "Ada GNAT -O2"),
]


def time_table():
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
            text = with_unit(number(spent), "ns")
            out.append(figure_cell(text, spent == fastest and not is_tie(job)))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def time_mean():
    """How much longer Ves takes than GCC at -O2, as the geometric mean over the jobs."""
    logs = [math.log(held["Ves"] / held["C GCC -O2"]) for held in TIMES.values()]

    return f"{math.exp(sum(logs) / len(logs)):.1f}"


COSTS = rows_of("library_cost.json")
HERTZ = 16_000_000


def cost_table():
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

        text = f"{spent:.1f}" if spent < 100 else number(round(spent))
        out.append(
            f'<tr><td><code>{row["call"]}</code></td><td>{row["about"]}</td>'
            f'<td class="num">{with_unit(number(row["cycles"]), "cycles")}</td>'
            f'<td class="num">{with_unit(text, unit)}</td>'
            f'<td class="num">{with_unit(row["stack"], "bytes")}</td></tr>'
        )

    return "".join(out) + "</table></div>"


def since_table():
    return table_of(
        six_platforms(),
        [("First compiler", "Ves", "release"), ("Version 6", "Ves", "version 6")],
        mark_best=False,
    )


def bars(rows, unit, is_speed=False):
    """Rows of (label, note, value). For a speed the least time gets the longest bar."""
    values = [value for _, _, value in rows]
    out = ['<div class="bars">']

    for label, note, value in rows:
        kind = " ves" if label == "Ves" else ""
        share = min(values) / value if is_speed else value / max(values)

        if unit == "bytes":
            text = amount(value)
        else:
            text = with_unit(number(value) if isinstance(value, int) else f"{value:.2f}", unit)

        out.append(
            f'<div class="line{kind}"><p>{label}<span>{note}</span></p>'
            f'<div><i style="--n: {share:.4f}"></i><b>{text}</b></div></div>'
        )

    return "".join(out) + "</div>"


def best(job, platform, language, what, six=False):
    values = [
        what(row)
        for row in pick(job, platform, language)
        if what(row) is not None and (row["mode"] == "version 6") == six
    ]

    return min(values) if values else None


def job_table(job, what, say):
    out = ['<div class="scroll"><table class="figures"><tr><th>Platform</th>']
    heads = [name for name, _, _ in LANGUAGES]

    if SIX:
        heads = ["Ves 6", "Ves, first", *heads[1:]]

    out += [f'<th class="num">{name}</th>' for name in heads]
    out.append("</tr>")

    for platform, label in PLATFORMS.items():
        values = [best(job, platform, name, what) for name, _, _ in LANGUAGES]

        if SIX:
            values.insert(0, best(job, platform, "Ves", what, six=True))

        if not any(values):
            continue

        low = min(value for value in values if value is not None)
        out.append(f"<tr><td>{label}</td>")

        for value in values:
            text = "" if value is None else say(value, platform)
            out.append(figure_cell(text, value == low))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def source(job, ending, language):
    path = BENCH / job / f"{job}.{ending}"

    if SIX and ending == "ves":
        path, language = BENCH / job / "six.ves", "ves"

    text = path.read_text()
    body = highlight(text, language)

    return (
        f'<figure class="code"><pre tabindex="0"><code>{body}</code></pre>'
        f"{whole_switch(body)}</figure>"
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


def job_times(job):
    held = [(*name_build(name), spent) for spent, name in rank_times(job)]

    return bars(held, "ns", is_speed=True)


PLACES = ["first", "second", "third", "fourth", "fifth", "sixth", "last"]


def describe_place(job):
    """Where Ves comes among the seven builds, and how far it is from the first."""
    ranked = rank_times(job)

    if is_tie(job):
        return "All seven tie."

    fastest, winner = ranked[0]
    spent = next(time for time, name in ranked if name == "Ves")

    if spent == fastest:
        return "Ves is the fastest of the seven."

    place = PLACES[sum(time < spent for time, _ in ranked)]
    language, note = name_build(winner)
    build = f"{language} from {note}" if language in ("C", "C++") else language
    build = re.sub(r"(-O\d)", r"<code>\1</code>", build)

    longer = f"{spent / fastest:.1f}"

    return f"{build} is the fastest. Ves comes {place} of seven and takes {longer} times as long."


def time_pairs():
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
        out.append(bars(rows, "ns", is_speed=True) + "</section>")

    return "".join(out) + "</div>"


def job_page(job):
    title, about = JOBS[job]
    labels, panes = [], []

    for place, (name, ending, language) in enumerate(LANGUAGES, 1):
        checked = " checked" if place == 1 else ""
        labels.append(
            f'<input type="radio" name="code" id="code-{place}"{checked}>'
            f'<label for="code-{place}">{name}</label>'
        )
        panes.append(f'<div class="pane">{source(job, ending, language)}</div>')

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
<p class="say">{describe_place(job)} A longer bar is faster.</p>
<p class="say">We timed them on one core of a Ryzen 7 8845HS and kept the best of 90 turns, taken in six
passes. Two halves of the passes lie within 7 % of each other.</p>
{job_times(job)}

<h2>Work for one round</h2>
<p class="say">Instructions for the fastest build in each language, counted one by one. On the two
Arduinos it's clock cycles, at 16 MHz. Less is better.</p>
{job_table(job, work, steps)}

<h2>Size on the chip</h2>
<p class="say">The smallest build in each language, with the start-up code and the code that prints
the answer. 1 KB is 1,000 bytes.</p>
{job_table(job, lambda row: row["bytes"], lambda count, _: amount(count))}
<p class="say after"><a href="../results.html?program={job}">Every build of this program</a></p>
</main>
"""


def write_index():
    """The rows of the index as short arrays, with names held once."""
    jobs, platforms = list(JOBS), list(PLATFORMS)
    kinds = sorted({(result["language"], result["mode"]) for result in RESULTS})
    rows = []

    for result in RESULTS:
        beside = pick(result["job"], result["platform"]) if work(result) else []
        same = [work(other) for other in beside if work(other)]
        rows.append([
            jobs.index(result["job"]), platforms.index(result["platform"]),
            kinds.index((result["language"], result["mode"])), result["bytes"], work(result) or 0,
            round(work(result) / min(same), 2) if same else 0,
        ])

    data = {
        "jobs": [[job, JOBS[job][0]] for job in jobs],
        "platforms": [[platform, PLATFORMS[platform]] for platform in platforms],
        "kinds": [[language, MODES.get(mode, mode)] for language, mode in kinds],
        "cycles": [platforms.index("uno"), platforms.index("mega")],
    }
    text = json.dumps(data, separators=(",", ":"))[:-1]
    body = ",\n".join(json.dumps(row, separators=(",", ":")) for row in sorted(rows))
    (ROOT / "web" / "results-data.js").write_text(
        f"window.VES_RESULTS = {text},\"rows\":[\n{body}\n]}};\n"
    )


def job_list():
    out = ['<table class="rows two">']

    for job, (title, about) in JOBS.items():
        out.append(
            f'<tr><td><a href="results/{job}.html">{title}</a></td>'
            f"<td>{html.escape(about, quote=False)}</td></tr>"
        )

    return "\n".join(out + ["</table>"])


def count():
    return number(len(RESULTS))


MATH = rows_of("math.json")


def math_kind(row):
    """The name of a library as a column says it."""
    library = row["mode"].removeprefix("GCC -O2, ")
    library = library.replace("newlib, hardware float", "float unit")
    library = library.replace("newlib, software float", "no float unit")

    return "Ves" if row["language"] == "Ves" else f'{row["language"]}, {library}'


def math_judged():
    return [row for row in MATH if row["platform"] == "x86-64" and "wrong" in row]


def math_c(test):
    """Counts the C functions on x86-64 that pass a test."""
    return number(sum(test(row) for row in math_judged() if row["language"] == "C"))


def math_c_right():
    return math_c(lambda row: row["wrong"] == 0)


def math_c_faster():
    """Counts the functions where newlib with a float unit takes fewer instructions than Ves."""
    rows = [row for row in MATH if work(row) is not None]
    ves = {row["title"]: work(row) for row in rows if row["language"] == "Ves"}
    unit = {row["title"]: work(row) for row in rows if "hardware" in row["mode"]}

    return f"{sum(unit[title] < ves[title] for title in unit)} of the {len(unit)}"


def math_functions(titles=()):
    """One row for each function on x86-64, with its inputs and each library's wrong answers."""
    rows = math_judged()
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th>']
    out.append("<th>In C</th>")
    heads = ("Inputs tried", "Inputs Ves missed", "Inputs C missed")
    out += [f'<th class="num">{head}</th>' for head in heads]
    out.append("</tr>")

    for title in titles or dict.fromkeys(row["title"] for row in rows):
        here = {row["language"]: row for row in rows if row["title"] == title}
        wrong = {name: row["wrong"] for name, row in here.items()}
        out.append(
            f'<tr><td>{title}</td><td class="num call">{here["C"]["call"]}</td>'
            f'<td class="num">{number(here["Ves"]["inputs"])}</td>'
        )

        for name in ("Ves", "C"):
            out.append(figure_cell(number(wrong[name]), wrong[name] == min(wrong.values())))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


def math_work():
    """One row for each function counted on Thumb, with the instructions of one call."""
    rows = [row for row in MATH if work(row) is not None]
    kinds = sorted({math_kind(row) for row in rows}, key=lambda kind: (kind != "Ves", kind))
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th>']
    out += [f'<th class="num">{kind}</th>' for kind in kinds]
    out.append("</tr>")

    for title in dict.fromkeys(row["title"] for row in rows):
        here = {math_kind(row): row for row in rows if row["title"] == title}
        low = min(work(row) for row in here.values())
        out.append(f"<tr><td>{title}</td>")

        for kind in kinds:
            row = here.get(kind)
            text = steps(round(work(row))) if row else "no such function"
            out.append(figure_cell(text, bool(row) and work(row) == low))

        out.append("</tr>")

    return "".join(out) + "</table></div>"


MATH_TIMES = rows_of("math_time.json")
WAYS = [("after", "One by one"), ("beside", "Overlapped")]


def is_faster_always(row, way):
    """Whether Ves took less time than glibc in every pass, by more than 5 percent."""
    return row[f"{way}_range"][1] < 0.95


def is_slower_always(row, way):
    return row[f"{way}_range"][0] > 1.05


def math_time_table():
    """How many times as long as glibc one call takes on this computer."""
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th><th>In C</th>']
    out += [f'<th class="num">{label}</th>' for _, label in WAYS]
    out.append("</tr>")

    for row in MATH_TIMES:
        out.append(f'<tr><td>{row["title"]}</td><td class="num call">{row["call"]}</td>')
        out += [figure_cell(f"{row[way]:.2f}×", is_faster_always(row, way)) for way, _ in WAYS]
        out.append("</tr>")

    return "".join(out) + "</table></div>"


def describe_math_time():
    """How many functions each side wins, both ways."""
    said = []

    for way, label in WAYS:
        slower = sum(is_slower_always(row, way) for row in MATH_TIMES)
        faster = sum(is_faster_always(row, way) for row in MATH_TIMES)
        close = len(MATH_TIMES) - slower - faster
        rest = f"{close} are" if close > 1 else "one is"
        won = f"C is faster on {slower} of the {len(MATH_TIMES)} and Ves on {faster}"
        said.append(f"{label}, {won}, and {rest} too close to call.")

    return " ".join(said)


def math_few():
    """Four functions with the inputs where Ves and C miss the closest number."""
    return math_functions(("Sine", "Cosine", "e to the power x", "Natural logarithm"))


CLUSTER = rows_of("cluster/cluster.json")
DUTIES = [("drives the motor", 30), ("runs the camera", 50), ("draws the map", 40)]
SWITCHED = 3000


def cluster():
    """Three boards that share work, with what the program recorded for each loss and return."""
    first = next(row for row in CLUSTER if row["before"] == 7)["changes"][:3]
    has = {duty: boards for _, duty, boards in first}
    out = ['<div class="cluster"><p class="scale"><span>0 %</span>']
    out.append("<span>all of its time, 100 %</span></p>")

    for board in range(3):
        held = [has[duty] >> board & 1 for duty in range(3)]
        load = sum(size for (_, size), on in zip(DUTIES, held) if on)
        out.append(
            f'<div class="board"><p class="name">Board {board}<span class="load">busy {load} % of '
            f'the time</span></p><ul class="duties">'
        )

        for duty, ((name, size), on) in enumerate(zip(DUTIES, held)):
            whose = "" if duty == board else f"<i>for board {duty}</i>"
            out.append(
                f'<li class="{"on" if on else ""}" style="--load:{size}">'
                f"<b>{name}</b><span>{size} %</span>{whose}</li>"
            )

        out.append('</ul><button class="button" type="button" hidden>')
        out.append(f"Switch board {board} off</button></div>")

    out.append('<ol class="news" aria-live="polite"><li>All three boards are on, and each does ')
    out.append("its own job.</li></ol>")
    out.append('<table class="rows same">')

    for board in range(3):
        row = next(
            record for record in CLUSTER if record["before"] == 7 and record["board"] == board
        )
        at, duty, boards = row["changes"][-1]
        out.append(
            f"<tr><td>Board {board} goes off</td>"
            f"<td>Board {boards.bit_length() - 1} {DUTIES[duty][0]}</td>"
            f"<td>after {at - SWITCHED} ms</td></tr>"
        )

    out.append("</table>")
    rows = json.dumps(CLUSTER, separators=(",", ":"))

    return "".join(out) + f'<script type="application/json">{rows}</script></div>'


ANGLE = rows_of("angle_of.json")


def angle_missed():
    """How often newlib gives another f32 than the closest one."""
    return f"{ANGLE['missed']['C, newlib'] / ANGLE['pairs'] * 100:.0f} percent"


def angle_work():
    """The instructions of one call, for Ves and for C with and without a float unit."""
    held = [(*name.partition(", ")[::2], count) for name, count in ANGLE["instructions"].items()]

    return bars(sorted(held, key=lambda bar: bar[2]), "instr.", is_speed=True)


TEXTS = rows_of("number_text.json")


def text_work(numbers):
    """One row for each way between a number and its text, with the instructions of one call."""
    rows = [row for row in TEXTS if row.get("numbers") == numbers]
    kinds = list(dict.fromkeys(row["language"] for row in rows))
    out = ['<div class="scroll"><table class="figures four"><tr><th>Call</th>']
    out += [f'<th class="num">{kind}</th>' for kind in kinds]
    out.append("</tr>")

    for job in dict.fromkeys(row["job"] for row in rows):
        here = [row["instructions"] for row in rows if row["job"] == job]
        cells = "".join(figure_cell(steps(count), count == min(here)) for count in here)
        name = re.sub(r"[fu]\d\d", lambda kind: f"<code>{kind.group()}</code>", job)
        out.append(f"<tr><td>{name.replace('text to', 'Text to')}</td>{cells}</tr>")

    return "".join(out) + "</table></div>"


def text_size():
    """What a program grows by when it uses all six calls."""
    about = {"Ves": "", "C": "newlib", "C++": "std::to_chars", "Rust": "core"}
    held = [
        (row["language"], about[row["language"]], row["bytes"]) for row in TEXTS if "bytes" in row
    ]

    return bars(sorted(held, key=lambda bar: bar[2]), "bytes")


def math_count():
    return number(len(MATH))
