"""Turns listings into projects in Ves, then builds and runs them."""

import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cases"))

from ves_programs import BUILD, VES  # noqa: E402

NOINIT = "noinit: Region = Region { start = 0x2001_BC00, size = 1KiB }"
LINUX_BUILD = BUILD

BOARD_BUILD = (
    (ROOT / "cases" / "chip" / "build.ves")
    .read_text()
    .replace("size = 112KiB }", f"size = 111KiB }}\n{NOINIT}")
    .replace("[flash, sram]", "[flash, sram, noinit]")
)

IDLE = "reactor Idle {\n    var n: u8 = 0\n\n    on every 1s {\n        n = n +% 1\n    }\n}"


def choose_file(source):
    """The file under src that a listing belongs in."""
    module = re.search(r"^module ([\w:]+)", source, re.M)

    if not module:
        return "main.ves"

    words = [
        re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", word).lower()
        for word in module.group(1).split("::")
    ]

    return "/".join(words) + ".ves"


def pack_archives(folder, sources):
    """Packs programs/NAME.c into the archive libNAME.a that a listing asks for."""
    names = re.findall(r'^extern c "lib(\w+)\.a"', "\n".join(sources), re.M)

    for name in set(names):
        c_source = ROOT / "programs" / f"{name}.c"

        if c_source.exists():
            object_file = folder / f"{name}.o"
            archive = folder / f"lib{name}.a"
            subprocess.run(["gcc", "-O2", "-c", c_source, "-o", object_file], check=True)
            subprocess.run(["ar", "rcs", archive, object_file], check=True)


def write_project(folder, build, files):
    (folder / "build.ves").write_text(build)

    for name, text in files.items():
        path = folder / "src" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)


def build_project(folder):
    done = subprocess.run(
        [VES, "build", folder],
        capture_output=True,
        text=True,
        stdin=subprocess.DEVNULL,
    )

    return done.returncode, done.stdout + done.stderr


def run_project(folder):
    done = subprocess.run([folder / "build" / "program"], capture_output=True, text=True)

    return done.stdout + done.stderr


def build_listings(sources, build):
    """Builds the listings as one project and gives each error with its file and line."""
    listings = {}

    for source in sources:
        listings.setdefault(choose_file(source), []).append(source)

    listings.setdefault("main.ves", [IDLE])
    files = {name: "\n\n".join(texts) + "\n" for name, texts in listings.items()}

    with tempfile.TemporaryDirectory() as temporary:
        folder = pathlib.Path(temporary)
        write_project(folder, build, files)
        pack_archives(folder, sources)
        code, message = build_project(folder)

    errors = re.findall(r"error\[(V\d+)\]: ([^\n]*)\nat ([\w/.]+):(\d+)", message)

    return code, errors, message
