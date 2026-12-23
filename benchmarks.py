"""The benchmark pages: what each program does, the tables and the index of every result."""

import html
import json
import math
import pathlib
import re

from highlight import highlight

ROOT = pathlib.Path(__file__).resolve().parent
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


def number(n):
    return f"{n:,}"


def pick(job=None, platform=None, language=None, mode=None):
    return [
        r for r in RESULTS
        if (job is None or r["job"] == job) and (platform is None or r["platform"] == platform)
        and (language is None or r["language"] == language) and (mode is None or r["mode"] == mode)
    ]


def ratio(platform, language, mode, what=work, base="GCC -O2"):
    """The mean over the twelve programs of the work or the bytes against one build of the C."""
    logs = []
    for job in JOBS:
        one = what(pick(job, platform, language, mode)[0])
        first = what(pick(job, platform, "C", base)[0])
        logs.append(math.log(one / first))
    return math.exp(sum(logs) / len(logs))


def times(n):
    return f"{n:.1f}" if n < 10 else f"{n:.0f}"


def table_of(platforms, kinds, what=work, base="GCC -O2"):
    """Rows of platforms with the work or the bytes of each build against one build of the C."""
    out = ['<div class="scroll"><table class="figures"><tr><th>Platform</th>']
    out += [f'<th class="num">{label}</th>' for label, _, _ in kinds]
    out.append("</tr>")
    for platform in platforms:
        out.append(f"<tr><td>{PLATFORMS[platform]}</td>")
        for _, language, mode in kinds:
            have = pick(platform=platform, language=language, mode=mode)
            text = times(ratio(platform, language, mode, what, base)) if have else ""
            out.append(f'<td class="num">{text}</td>')
        out.append("</tr>")
    return "".join(out) + "</table></div>"


def six_platforms():
    return [p for p in PLATFORMS if any(r["platform"] == p for r in SIX)]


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
    return table_of(six_platforms(), kinds, lambda row: row["bytes"], "GCC -Os")


def since_table():
    return table_of(
        six_platforms(),
        [("Our first compiler", "Ves", "release"), ("Version 6", "Ves", "version 6")],
    )


def bars(rows, unit):
    """Rows of (label, note, value). The longest bar fills the space it has."""
    most = max(value for _, _, value in rows)
    out = ['<div class="bars">']
    for label, note, value in rows:
        kind = " ves" if label == "Ves" else ""
        text = number(value) if isinstance(value, int) else f"{value:.1f}"
        out.append(
            f'<div class="line{kind}"><p>{label}<span>{note}</span></p>'
            f'<div><i style="--n: {value / most:.4f}"></i><b>{f"{text} {unit}".strip()}</b></div></div>'
        )
    return "".join(out) + "</div>"


def best(job, platform, language, what, six=False):
    values = [
        what(r)
        for r in pick(job, platform, language)
        if what(r) is not None and (r["mode"] == "version 6") == six
    ]
    return min(values) if values else None


def job_table(job, what):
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
        low = min(v for v in values if v is not None)
        out.append(f"<tr><td>{label}</td>")
        for v in values:
            mark = ' class="num low"' if v == low else ' class="num"'
            out.append(f"<td{mark}>{number(v) if v is not None else ''}</td>")
        out.append("</tr>")
    return "".join(out) + "</table></div>"


def source(job, ending, language):
    path = BENCH / job / f"{job}.{ending}"
    if SIX and ending == "ves":
        path, language = BENCH / job / "six.ves", "ves"
    text = path.read_text()
    body = highlight(text, language)
    return f'<figure class="code"><pre tabindex="0"><code>{body}</code></pre></figure>'


def job_page(job):
    title, about = JOBS[job]
    labels, panes = [], []
    for i, (name, ending, language) in enumerate(LANGUAGES, 1):
        checked = " checked" if i == 1 else ""
        labels.append(
            f'<input type="radio" name="code" id="code-{i}"{checked}>'
            f'<label for="code-{i}">{name}</label>'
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

<h2>Work for one round</h2>
<p class="say">Instructions for the fastest build in each language. On the two Arduinos it's clock
cycles, at 16 million a second. Less is better.</p>
{job_table(job, work)}

<h2>Size of the image</h2>
<p class="say">Bytes on the chip for the smallest build in each language, with the start-up code and
the code that prints the answer.</p>
{job_table(job, lambda row: row["bytes"])}
<p class="say after"><a href="../results.html?program={job}">Every build of this program</a></p>
</main>
"""


def write_index():
    """The rows of the index as short arrays, with names held once."""
    jobs, platforms = list(JOBS), list(PLATFORMS)
    kinds = sorted({(r["language"], r["mode"]) for r in RESULTS})
    rows = []
    for r in RESULTS:
        same = [work(x) for x in pick(r["job"], r["platform"]) if work(x)] if work(r) else []
        rows.append([
            jobs.index(r["job"]), platforms.index(r["platform"]),
            kinds.index((r["language"], r["mode"])), r["bytes"], work(r) or 0,
            round(work(r) / min(same), 2) if same else 0,
        ])
    data = {
        "jobs": [[job, JOBS[job][0]] for job in jobs],
        "platforms": [[p, PLATFORMS[p]] for p in platforms],
        "kinds": [[language, MODES.get(mode, mode)] for language, mode in kinds],
        "cycles": [platforms.index("uno"), platforms.index("mega")],
    }
    text = json.dumps(data, separators=(",", ":"))[:-1]
    body = ",\n".join(json.dumps(row, separators=(",", ":")) for row in sorted(rows))
    (ROOT / "results-data.js").write_text(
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
    return [r for r in MATH if r["platform"] == "x86-64" and "wrong" in r]


def math_c(test):
    """Counts the C functions on x86-64 that pass a test."""
    return number(sum(test(r) for r in math_judged() if r["language"] == "C"))


def math_c_right():
    return math_c(lambda r: r["wrong"] == 0)


def math_c_faster():
    """Counts the functions where newlib with a float unit takes fewer instructions than Ves."""
    rows = [r for r in MATH if work(r) is not None]
    ves = {r["title"]: work(r) for r in rows if r["language"] == "Ves"}
    unit = {r["title"]: work(r) for r in rows if "hardware" in r["mode"]}
    return f"{sum(unit[title] < ves[title] for title in unit)} of the {len(unit)}"


def math_functions():
    """One row for each function on x86-64, with the wrong answers and inputs of each library."""
    rows = math_judged()
    kinds = sorted({math_kind(r) for r in rows}, key=lambda kind: (kind != "Ves", kind))
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th><th>In C</th>']
    heads = [kind.split(",")[0] for kind in kinds]
    out += [f'<th class="num">{head}, missed</th><th class="num">Inputs</th>' for head in heads]
    out.append("</tr>")
    for title in dict.fromkeys(r["title"] for r in rows):
        here = {math_kind(r): r for r in rows if r["title"] == title}
        low = min(r["wrong"] / r["inputs"] for r in here.values())
        call = next((r["call"] for r in here.values() if "call" in r), "")
        out.append(f"<tr><td>{title}</td><td class='num call'>{call}</td>")
        for kind in kinds:
            r = here.get(kind)
            mark = "num low" if r and r["wrong"] / r["inputs"] == low else "num"
            wrong, inputs = (number(r["wrong"]), number(r["inputs"])) if r else ("", "")
            out.append(f'<td class="{mark}">{wrong}</td><td class="num">{inputs}</td>')
        out.append("</tr>")
    return "".join(out) + "</table></div>"


def math_work():
    """One row for each function counted on Thumb, with the instructions of one call."""
    rows = [r for r in MATH if work(r) is not None]
    kinds = sorted({math_kind(r) for r in rows}, key=lambda kind: (kind != "Ves", kind))
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th>']
    out += [f'<th class="num">{kind}</th>' for kind in kinds]
    out.append("</tr>")
    for title in dict.fromkeys(r["title"] for r in rows):
        here = {math_kind(r): r for r in rows if r["title"] == title}
        low = min(work(r) for r in here.values())
        out.append(f"<tr><td>{title}</td>")
        for kind in kinds:
            r = here.get(kind)
            mark = "num low" if r and work(r) == low else "num"
            out.append(f'<td class="{mark}">{round(work(r)) if r else "none"}</td>')
        out.append("</tr>")
    return "".join(out) + "</table></div>"


def math_few():
    """Four functions with the inputs where Ves and C miss the closest number."""
    out = ['<div class="scroll"><table class="figures"><tr><th>Function</th><th>In C</th>']
    out.append('<th class="num">Ves, missed</th><th class="num">C, missed</th>')
    out.append('<th class="num">Inputs</th></tr>')
    for title in ("Sine", "Cosine", "e to the power x", "Natural logarithm"):
        rows = {r["language"]: r for r in math_judged() if r["title"] == title}
        out.append(
            f'<tr><td>{title}</td><td class="num call">{rows["C"]["call"]}</td>'
            f'<td class="num low">{number(rows["Ves"]["wrong"])}</td>'
            f'<td class="num">{number(rows["C"]["wrong"])}</td>'
            f'<td class="num">{number(rows["Ves"]["inputs"])}</td></tr>'
        )
    return "".join(out) + "</table></div>"


CLUSTER = rows_of("cluster/cluster.json")
DUTIES = [("Motor", 30), ("Camera", 50), ("Map", 40)]
SWITCHED = 3000


def cluster():
    """Three boards that share their work, with what the program recorded for each loss and return."""
    first = next(row for row in CLUSTER if row["before"] == 7)["changes"][:3]
    has = {duty: boards for _, duty, boards in first}
    out = ['<div class="cluster"><div class="boards">']
    for board in range(3):
        held = [has[duty] >> board & 1 for duty in range(3)]
        load = sum(size for (_, size), on in zip(DUTIES, held) if on)
        out.append(
            f'<div class="board"><p class="name">Board {board}</p>'
            f'<p class="load"><span>{load}</span> percent busy</p><ul class="duties">'
        )
        for (name, size), on in reversed(list(zip(DUTIES, held))):
            out.append(f'<li class="{"on" if on else ""}" style="--load:{size}">{name}</li>')
        out.append('</ul><button class="button" type="button" hidden>Cut the power</button></div>')
    out.append('</div><p class="news" aria-live="polite">Each board does the work the plan gives it ')
    out.append("first.</p>")
    out.append('<table class="rows same"><tr><th>What happens</th><th>What moves</th><th>After</th></tr>')
    for board in range(3):
        row = next(x for x in CLUSTER if x["before"] == 7 and x["board"] == board)
        at, duty, boards = row["changes"][-1]
        name = DUTIES[duty][0]
        out.append(
            f"<tr><td>Lose board {board}</td><td>{name} to board {boards.bit_length() - 1}</td>"
            f"<td>{at - SWITCHED} ms</td></tr>"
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
    return bars(sorted(held, key=lambda bar: bar[2]), "")


TEXTS = rows_of("number_text.json")


def text_work(numbers):
    """One row for each way between a number and its text, with the instructions of one call."""
    rows = [r for r in TEXTS if r.get("numbers") == numbers]
    kinds = list(dict.fromkeys(r["language"] for r in rows))
    out = ['<div class="scroll"><table class="figures four"><tr><th>Call</th>']
    out += [f'<th class="num">{kind}</th>' for kind in kinds]
    out.append("</tr>")
    for job in dict.fromkeys(r["job"] for r in rows):
        here = [r["instructions"] for r in rows if r["job"] == job]
        cells = "".join(
            f'<td class="num{" low" if count == min(here) else ""}">{number(count)}</td>'
            for count in here
        )
        name = re.sub(r"[fu]\d\d", lambda kind: f"<code>{kind.group()}</code>", job)
        out.append(f"<tr><td>{name.replace('text to', 'Text to')}</td>{cells}</tr>")
    return "".join(out) + "</table></div>"


def text_size():
    """What a program grows by when it uses all six calls."""
    about = {"Ves": "", "C": "newlib", "C++": "std::to_chars", "Rust": "core"}
    held = [(r["language"], about[r["language"]], r["bytes"]) for r in TEXTS if "bytes" in r]
    return bars(sorted(held, key=lambda bar: bar[2]), "bytes")


def math_count():
    return number(len(MATH))
