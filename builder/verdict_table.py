"""What five languages do with the famous bugs, as cases/run.py found it."""

from builder.cases import TOOL_RESULTS

# The case, the page that shows it and the words for it.
BUGS = [
    ("key", "why", "A compare that leaks the key"),
    ("boeing787", "index", "A counter that runs out"),
    ("thruster", "index", "A wait with no end"),
    ("chip", "index", "A buffer read during DMA"),
    ("orbiter", "index", "Two units mixed"),
    ("server", "index", "A length from outside"),
    ("motor", "why", "Two drivers on one pin"),
    ("brake", "why", "A command nobody handled"),
    ("hits", "why", "A plain variable shared with an interrupt"),
    ("brackets", "why", "Recursion with no limit"),
    ("flash", "index", "A memory that wears out"),
    ("watch", "why", "A light left on"),
    ("flags", "why", "Two operators in the wrong order"),
]

LANGUAGES = {"C": "c", "C++": "cpp", "Rust": "rs", "Ada": "adb"}

COUNT_WORDS = (
    "no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
    "eleven", "twelve", "thirteen",
)


def is_refused(case):
    return "stop" in TOOL_RESULTS[case]


def list_verdicts(case):
    verdicts = {
        language: TOOL_RESULTS[case][ending]["verdict"] for language, ending in LANGUAGES.items()
    }

    verdicts["Ves"] = "Won't build" if is_refused(case) else "Cleans up"

    return verdicts


def make_verdict_row(case, address, words):
    cells = "".join(
        f'<td class="{"let" if verdict == "Builds" else "got"}" data-in="{language}">{verdict}</td>'
        for language, verdict in list_verdicts(case).items()
    )

    return f'<tr><td><a href="{address}">{words}</a></td>{cells}</tr>'


def make_verdict_table(current_page):
    headings = "".join(f"<th>{language}</th>" for language in [*LANGUAGES, "Ves"])
    rows = [f"<tr><th>Bug</th>{headings}</tr>"]

    for case, page, words in BUGS:
        address = f"#{case}" if page == current_page else f"{page}.html#{case}"
        rows.append(make_verdict_row(case, address, words))

    return '<table class="rows verdicts">' + "\n".join(rows) + "</table>"


def count_refused():
    """The count as a word."""
    return COUNT_WORDS[sum(is_refused(case) for case, _, _ in BUGS)]
