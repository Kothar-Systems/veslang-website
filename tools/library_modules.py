"""The module names that the folder of the compiler holds."""

import re
import subprocess

SUITES = {
    "Math", "Random", "Net", "Alph", "Crypto", "Signal", "Telemetry", "Encoding", "Modbus",
}


def read_git(folder, *arguments):
    command = ["git", "-C", folder, *arguments]

    return subprocess.run(command, capture_output=True, text=True).stdout


def search_commit(folder, options, pattern, *places):
    return read_git(folder, "grep", options, pattern, "HEAD", "--", *places)


def read_declared_names(folder):
    declared = search_commit(
        folder,
        "-hoE",
        r"^(module|driver|device) [A-Z][A-Za-z0-9:]*",
        "core",
        "stdlib",
        "chips",
    )

    return {line.split()[1].rstrip(":") for line in declared.splitlines()}


def read_chip_names(folder):
    declared = search_commit(
        folder,
        "-hE",
        r"^    ([A-Z]\w*::\w+\(|\w+: [A-Z]\w* at 0x)",
        "chips",
    )

    return set(re.findall(r"^    (?:\w+: )?([A-Z]\w*)(?:::| at )", declared, re.M))


def read_committed_names(folder):
    """Every name a program can put before :: in the last commit."""
    declared = read_declared_names(folder)
    suites = {name.split("::")[0] for name in declared} & SUITES
    reference = read_git(folder, "show", "HEAD:docs/reference.md")
    documented = set(re.findall(r"\b([A-Z]\w+)::[a-z]", reference))

    return declared | suites | documented | read_chip_names(folder)


def read_draft_names(folder):
    """The modules that lie in the working folder, in a commit or not."""
    paths = [path for place in ("core", "stdlib") for path in (folder / place).rglob("*.ves")]

    return {
        name
        for path in paths
        for name in re.findall(r"^module ([A-Z][A-Za-z0-9:]*)", path.read_text(), re.M)
    }
