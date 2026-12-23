"""Builds the programs that turn numbers into text and back, in Ves, C, C++ and Rust."""

import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from commands import run_command  # noqa: E402
from project_folders import build_project, write_project  # noqa: E402

ARM_FLAGS = [
    "-O2", "-ffunction-sections", "-fdata-sections", "-mcpu=cortex-m4", "-mthumb",
    "-mfloat-abi=hard", "-mfpu=fpv4-sp-d16",
]

LINK_FLAGS = ["--specs=rdimon.specs", "-Wl,--gc-sections", "-Wl,-Ttext-segment=0x100000"]
C_COMPILER = ["arm-none-eabi-gcc"]
CPP_COMPILER = ["arm-none-eabi-g++", "-std=c++20", "-fno-exceptions", "-fno-rtti"]

RUST_FLAGS = [
    "--edition=2021", "--target=thumbv7em-none-eabi", "-Copt-level=3", "-Cpanic=abort",
    "-Ctarget-cpu=cortex-m4", "-Awarnings",
]

# The jobs by number: 0 is an empty loop, 1 to 3 write text, 4 to 6 read it and 7 does all six.
WRITE_CALLS = {
    1: "NumberText::from_f32(bits(Inputs::singles[index], f32))",
    2: "NumberText::from_f64(bits(Inputs::doubles[index], f64))",
    3: "NumberText::from_u64(Inputs::wholes[index])",
}

WHOLE_CALLS = {0: "index as u64", 7: "all_six(index)"}

# The call that reads, the type of its bits, and the job that writes the text it reads.
READ_CALLS = {4: ("to_f32", "u32", 1), 5: ("to_f64", "u64", 2), 6: ("to_u64", "u64", 3)}


def build_with_gcc(folder, language, compiler, source, job, count, is_shown):
    program = folder / f"{language}-{job}-{count}-{is_shown}"
    defines = [f"-DJOB={job}", f"-DCOUNT={count}", *(["-DSHOW"] if is_shown else [])]
    command = [
        *compiler, *ARM_FLAGS, "-w", *defines, "-I", folder, HERE / source, *LINK_FLAGS,
        "-o", program,
    ]

    run_command(command)

    return program


def build_c(folder, job, count, is_shown):
    return build_with_gcc(folder, "C", C_COMPILER, "main.c", job, count, is_shown)


def build_cpp(folder, job, count, is_shown):
    return build_with_gcc(folder, "C++", CPP_COMPILER, "main.cpp", job, count, is_shown)


def build_rust(folder, job, count, is_shown):
    include_line = 'include!("inputs.rs");\n'
    settings = (
        f"const JOB: u8 = {job};\nconst COUNT: usize = {count};\n"
        f"const SHOW: bool = {str(is_shown).lower()};\n"
    )

    text = (HERE / "main.rs").read_text().replace(include_line, include_line + settings)
    source = folder / "main.rs"
    source.write_text(text)

    program = folder / f"rust-{job}-{count}-{is_shown}"
    short_paths = ["--remap-path-prefix", f"{folder}/="]
    run_command(["rustc", *RUST_FLAGS, *short_paths, source, "-o", program])

    return program


def make_ves_inputs(inputs, count, is_shown):
    """The module with the numbers, how many of them count, and whether the results are printed."""
    length = len(inputs["wholes"])
    declarations = [
        f"last: u8 = {count - 1}",
        f"shown: bool = {str(is_shown).lower()}",
        f"type Place: u8 ? 0..{length - 1}",
        "type Single: u32 ? 0..0x7F7F_FFFF",
        "type Double: u64 ? 0..0x7FEF_FFFF_FFFF_FFFF",
    ]

    for name, kind in (("singles", "Single"), ("doubles", "Double"), ("wholes", "u64")):
        rows = "".join(f"        {number},\n" for number in inputs[name])
        declarations.append(f"{name}: [{kind}; {length}] = [\n{rows}    ]")

    public = "".join(f"    {text} $ {{\n        public\n    }}\n\n" for text in declarations)

    return f"module Inputs {{\n{public}}}\n"


def choose_ves_code(job):
    """The call of a job, the line it prints, and the number that goes into the sum."""

    if job in WRITE_CALLS:
        return WRITE_CALLS[job], "value", "length(value)"

    if job in READ_CALLS:
        function, bits_type, write_job = READ_CALLS[job]
        text = WRITE_CALLS[write_job]
        call = f"bits(or_zero(NumberText::{function}({text})), {bits_type})"
    else:
        call = WHOLE_CALLS[job]

    return call, "NumberText::from_u64(value)", "wrap(value, u32)"


def build_ves(folder, job, count, is_shown):
    inputs = json.loads((folder / "given.json").read_text())
    call, line, summand = choose_ves_code(job)
    text = (HERE / "six.ves").read_text()
    text = text.replace("CALL", call).replace("LINE", line).replace("USED", summand)

    files = {"inputs.ves": make_ves_inputs(inputs, count, is_shown), "main.ves": text}
    project_folder = folder / f"ves-{job}-{count}-{is_shown}"
    write_project(project_folder, "LinuxThumb", files)

    return build_project(project_folder)


BUILDERS = {"Ves": build_ves, "C": build_c, "C++": build_cpp, "Rust": build_rust}
