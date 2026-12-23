"""The parts of the compiler and the libraries, grouped by subject."""

from builder.paths import DATA, read_json

WORKS = read_json(DATA / "works.json")
OTHER = "Other parts"
NOT_THERE = "Not there yet"
# Each group lists how the names of its parts start.
WORKS_GROUPS = {
    "Rules and proofs": (
        "Types with rules", "Units and frames", "Single owner", "Generators", "Data from outside",
        "Bits from raw memory",
    ),
    "Reactors and faults": (
        "Reactors", "Lost updates", "Deadlines", "Faults and restarts", "Journals",
        "Pins and devices", "Watchdog",
    ),
    "Boards and devices": (
        "Startup", "Bare RISC-V", "UART", "DMA with", "Log over USB", "Wheel encoder",
        "Sensor drivers",
    ),
    "Secrets": (
        "Cryptography", "Secrets never", "Secrets are cleared", "`Boot::jump`", "A secret becomes",
        "A raw read",
    ),
    "Numbers": (
        "Floats", "Math functions", "Whole number", "Numbers to text", "Random numbers",
        "Vector loops",
    ),
    "Machine code and limits": (
        "Tail recursion", "Calls of C", "`asm` blocks", "`reserve`", "Regions for", "Stack",
        "Cycles", "Bytes", "Energy", "Values the compiler",
    ),
    "The compiler and its tools": (
        "`ves check`", "`ves run`", "`ves put`", "`ves show`", "`ves explain`", "`ves new`",
        "`ves serve`", "Grammar", "The compiler", "Refusing wrong", "Right machine code",
    ),
}


def find_group(row):
    if not row["works on"]:
        return NOT_THERE

    return next(
        (name for name, starts in WORKS_GROUPS.items() if row["part"].startswith(starts)),
        OTHER,
    )


def group_parts():
    """The rows by group, each with the parts that lack nothing first. Empty groups are left out."""
    groups = {name: [] for name in (*WORKS_GROUPS, OTHER, NOT_THERE)}

    for row in WORKS["rows"]:
        groups[find_group(row)].append(row)

    return {
        name: sorted(rows, key=lambda row: bool(row["missing"]))
        for name, rows in groups.items()
        if rows
    }
