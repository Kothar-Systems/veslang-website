#!/usr/bin/env python3
"""Counts the instructions of turning numbers into text and back, and writes number_text.json.

usage: VES=/path/to/ves python3 bench/number_text/measure.py EMPTY_FOLDER

Four languages get the same random numbers on an emulated Cortex-M4. Python checks each text and
each number first. A call that reads in Ves gets the text that Ves has just written, and the cost
of writing it is taken off.
"""

import json
import os
import pathlib
import random
import struct
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from run import size  # noqa: E402

VES = os.environ["VES"]
FEW, MANY = 20, 220
ARM = [
    "-O2", "-ffunction-sections", "-fdata-sections", "-mcpu=cortex-m4", "-mthumb",
    "-mfloat-abi=hard", "-mfpu=fpv4-sp-d16",
]
LINK = ["--specs=rdimon.specs", "-Wl,--gc-sections", "-Wl,-Ttext-segment=0x100000"]
RUST = [
    "--edition=2021", "--target=thumbv7em-none-eabi", "-Copt-level=3", "-Cpanic=abort",
    "-Ctarget-cpu=cortex-m4", "-Awarnings",
]
EMULATOR = ["qemu-arm", "-cpu", "cortex-m4"]
JOBS = {
    1: "f32 to text", 2: "f64 to text", 3: "u64 to text",
    4: "text to f32", 5: "text to f64", 6: "text to u64",
}
CALLS = {
    1: "NumberText::from_f32(bits(Inputs::singles[index], f32))",
    2: "NumberText::from_f64(bits(Inputs::doubles[index], f64))",
    3: "NumberText::from_u64(Inputs::wholes[index])",
}
WHOLE = {0: "index as u64", 7: "all_six(index)"}
READS = {4: ("to_f32", "u32", 1), 5: ("to_f64", "u64", 2), 6: ("to_u64", "u64", 3)}
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = LinuxThumb,
    proof = Errors,
}
"""


def single(bits):
    return struct.unpack("<f", struct.pack("<I", bits))[0]


def double(bits):
    return struct.unpack("<d", struct.pack("<Q", bits))[0]


def bits_of(value, kind):
    return int.from_bytes(struct.pack("<" + kind, value), "little")


def shortest(bits):
    """The text with the fewest digits that reads back as this f32."""
    value = single(bits)
    for digits in range(1, 10):
        text = f"{value:.{digits}g}"
        if bits_of(float(text), "f") == bits:
            return text


def inputs(kind):
    pick = random.Random(20261223)
    if kind == "short":
        texts = [f"{pick.randrange(1, 1_000_000) / 100:.2f}" for _ in range(MANY)]
        singles = [bits_of(float(x), "f") for x in texts]
        doubles = [bits_of(float(x), "d") for x in texts]
        wholes = [pick.randrange(1, 100_000) for _ in range(MANY)]
    else:
        singles = [pick.randrange(0x7F80_0000) for _ in range(MANY)]
        doubles = [pick.randrange(0x7FF0_0000_0000_0000) for _ in range(MANY)]
        wholes = [pick.randrange(1 << 64) for _ in range(MANY)]
    return dict(
        singles=singles, doubles=doubles, wholes=wholes,
        single_texts=[shortest(x) for x in singles],
        double_texts=[repr(double(x)) for x in doubles],
        whole_texts=[str(x) for x in wholes],
    )


def listed(head, values, form=str):
    return f"{head} {{\n" + "".join(f"    {form(x)},\n" for x in values) + "};\n"


def write_inputs(folder, given):
    """Puts the numbers and their texts into a header for C and C++ and a list for Rust."""
    c, rust = "#include <stdint.h>\n", ""
    for name, wide, tail in (("singles", 32, "u"), ("doubles", 64, "ull"), ("wholes", 64, "ull")):
        numbers, texts = given[name], given[name[:-1] + "_texts"]
        c += listed(f"static const uint{wide}_t {name}[] =", numbers, lambda x: f"{x}{tail}")
        c += listed(f"static const char *const {name[:-1]}_texts[] =", texts, json.dumps)
        for title, kind, held, form in (
            (name.upper(), f"u{wide}", numbers, str),
            (name[:-1].upper() + "_TEXTS", "&str", texts, json.dumps),
        ):
            body = "".join(f"    {form(x)},\n" for x in held)
            rust += f"static {title}: [{kind}; {len(held)}] = [\n{body}];\n"
    (folder / "inputs.h").write_text(c)
    (folder / "inputs.rs").write_text(rust)
    (folder / "given.json").write_text(json.dumps(given))


def run(command):
    done = subprocess.run([str(x) for x in command], capture_output=True, text=True)
    if done.returncode:
        sys.exit(f"{command[0]}: {(done.stdout + done.stderr)[:1500]}")
    return done.stdout


def build_c(folder, language, job, count, shown):
    source, tool = {
        "C": ("main.c", ["arm-none-eabi-gcc"]),
        "C++": ("main.cpp", ["arm-none-eabi-g++", "-std=c++20", "-fno-exceptions", "-fno-rtti"]),
    }[language]
    out = folder / f"{language}-{job}-{count}-{shown}"
    given = [f"-DJOB={job}", f"-DCOUNT={count}", *(["-DSHOW"] if shown else []), "-I", folder]
    run([*tool, *ARM, "-w", *given, HERE / source, *LINK, "-o", out])
    return out


def build_rust(folder, language, job, count, shown):
    out = folder / f"rust-{job}-{count}-{shown}"
    source = folder / "main.rs"
    settings = (
        f"const JOB: u8 = {job};\nconst COUNT: usize = {count};\n"
        f"const SHOW: bool = {str(shown).lower()};\n"
    )
    place = 'include!("inputs.rs");\n'
    source.write_text((HERE / "main.rs").read_text().replace(place, place + settings))
    run(["rustc", *RUST, source, "-o", out])
    return out


def build_ves(folder, language, job, count, shown):
    place = folder / f"ves-{job}-{count}-{shown}"
    (place / "src").mkdir(parents=True)
    (place / "build.ves").write_text(BUILD)
    given = json.loads((folder / "given.json").read_text())
    last = len(given["wholes"]) - 1
    lines = [f"last: u8 = {count - 1}", f"shown: bool = {str(shown).lower()}"]
    lines.append(f"type Place: u8 ? 0..{last}")
    lines.append("type Single: u32 ? 0..0x7F7F_FFFF")
    lines.append("type Double: u64 ? 0..0x7FEF_FFFF_FFFF_FFFF")
    for name, kind in (("singles", "Single"), ("doubles", "Double"), ("wholes", "u64")):
        body = "".join(f"        {x},\n" for x in given[name])
        lines.append(f"{name}: [{kind}; {last + 1}] = [\n{body}    ]")
    public = "".join(f"    {line} $ {{\n        public\n    }}\n\n" for line in lines)
    (place / "src" / "inputs.ves").write_text(f"module Inputs {{\n{public}}}\n")
    call, line, used = CALLS.get(job), "value", "length(value)"
    if job in READS:
        read, wide, write = READS[job]
        call = f"bits(or_zero(NumberText::{read}({CALLS[write]})), {wide})"
    if job in WHOLE:
        call = WHOLE[job]
    if job not in CALLS:
        line, used = "NumberText::from_u64(value)", "wrap(value, u32)"
    text = (HERE / "six.ves").read_text()
    text = text.replace("CALL", call).replace("LINE", line).replace("USED", used)
    (place / "src" / "main.ves").write_text(text)
    run([VES, "build", place])
    return place / "build" / "program"


def right(job, lines, given):
    """Says whether each text gives its number back, or each number is the nearest to its text."""
    if job == 1:
        return [bits_of(float(x), "f") for x in lines] == given["singles"]
    if job == 2:
        return [bits_of(float(x), "d") for x in lines] == given["doubles"]
    if job == 3:
        return [int(x) for x in lines] == given["wholes"]
    return [int(x) for x in lines] == given[{4: "singles", 5: "doubles", 6: "wholes"}[job]]


def spent(program, folder):
    note = folder / "trace"
    run([*EMULATOR, "-one-insn-per-tb", "-d", "nochain,exec", "-D", note, program])
    with open(note) as lines:
        count = sum(1 for line in lines if line.startswith("Trace"))
    note.unlink()
    return count


def costs(folder, language, given):
    """Gives the mean instructions of each call, and the mean length of the texts of a float."""
    cost = {}
    for job, title in JOBS.items():
        lines = run([*EMULATOR, KINDS[language](folder, language, job, MANY, True)]).split()[:MANY]
        few, many = (
            spent(KINDS[language](folder, language, job, n, False), folder) for n in (FEW, MANY)
        )
        cost[job] = (many - few) / (MANY - FEW)
        if language == "Ves" and job in READS:
            cost[job] -= cost[READS[job][2]]
        row = dict(job=title, language=language, instructions=round(cost[job]))
        row["right"] = right(job, lines, given)
        if job < 3:
            row["letters"] = round(sum(map(len, lines)) / MANY, 1)
        yield row


def main():
    base = pathlib.Path(sys.argv[1])
    found = []
    for numbers in ("any", "short"):
        folder = base / numbers
        folder.mkdir(parents=True)
        given = inputs(numbers)
        write_inputs(folder, given)
        for language in KINDS:
            for row in costs(folder, language, given):
                found.append(dict(row, numbers=numbers))
                print(found[-1], flush=True)
    folder = base / "one"
    folder.mkdir()
    write_inputs(folder, {name: held[:1] for name, held in inputs("any").items()})
    for language, build in KINDS.items():
        none, six = (size(build(folder, language, job, 1, False)) for job in (0, 7))
        found.append(dict(job="all six", language=language, bytes=six - none))
        print(found[-1], none, flush=True)
    if not all(row.get("right", True) for row in found):
        sys.exit("a wrong answer, so nothing is written")
    (HERE.parent / "number_text.json").write_text(json.dumps(found, indent=1) + "\n")


KINDS = {"Ves": build_ves, "C": build_c, "C++": build_c, "Rust": build_rust}

if __name__ == "__main__":
    main()
