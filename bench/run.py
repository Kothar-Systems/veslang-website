#!/usr/bin/env python3
"""Builds, runs and measures every benchmark, and writes results.json."""

import argparse
import concurrent.futures
import itertools
import json
import os
import pathlib
import re
import shutil
import statistics
import struct
import subprocess
import threading
import time

import expect

ROOT = pathlib.Path(__file__).resolve().parent
START = ROOT / "start"
JOBS = [job.__name__ for job in expect.ALL]
GNAT = pathlib.Path(os.environ.get("GNAT", pathlib.Path.home() / ".local/opt/gnat-14.2.0"))
VES = os.environ.get("VES", "ves")
COUNTER = os.environ.get("COUNTER", "")
CYCLES = os.environ.get("CYCLES", "")
STEP = os.environ.get("STEP", "")
LEAN = [
    "-ffreestanding", "-ffunction-sections", "-fdata-sections", "-fno-asynchronous-unwind-tables",
    "-fno-unwind-tables", "-fno-stack-protector", "-fno-pic",
]
CPP = ["-std=c++20", "-fno-exceptions", "-fno-rtti", "-fno-threadsafe-statics"]
LINK = ["-nostdlib", "-static", "-Wl,--gc-sections,--build-id=none,-s,--no-warn-rwx-segments"]
LIMIT = float(os.environ.get("LIMIT", "10"))
SMC = ["-display", "none", "-monitor", "none", "-serial", "stdio"]


def board(ves, name, tools, flags, rust, machine, memory, defines, rust_cpu="", clang=""):
    return dict(
        ves=ves, name=name, tools=tools, flags=flags, rust=rust, machine=machine, memory=memory,
        defines=defines, rust_cpu=rust_cpu, clang=clang,
    )


def linux(ves, name, tools, flags, rust, machine, rust_cpu="", clang=""):
    return board(ves, name, tools, flags, rust, machine, None, ["LINUX"], rust_cpu, clang)


ARM = ("arm-none-eabi-", f"{GNAT}/arm-elf/bin/arm-eabi-")
RISCV = ("riscv64-unknown-elf-", f"{GNAT}/riscv64-elf/bin/riscv64-elf-")
AVR = ("avr-", f"{GNAT}/avr-elf/bin/avr-")
A64 = ("aarch64-linux-gnu-", "aarch64-linux-gnu-")
HOST = ("", "")
RV32 = ["-march=rv32imac_zicsr", "-mabi=ilp32", "-mcmodel=medany"]
RV64 = ["-march=rv64gc", "-mabi=lp64d", "-mcmodel=medany"]
ARM_MACHINE = ["qemu-system-arm", "-semihosting", *SMC, "-M"]

PLATFORMS = {
    "x86-64": linux("x86_64-linux-pc", "x86-64 Linux", HOST, [], "x86_64-unknown-linux-gnu", [],
                    clang="x86_64-linux-gnu"),
    "x86-32": linux("x86_32-linux-pc", "x86 32 bit Linux", HOST, ["-m32", "-march=i686"],
                    "i686-unknown-linux-gnu", [], clang="i686-linux-gnu"),
    "aarch64": linux("aarch64-linux-qemu_virt", "AArch64 Linux", A64, [],
                     "aarch64-unknown-linux-gnu", ["qemu-aarch64"], clang="aarch64-linux-gnu"),
    "arm": linux("thumb-linux-qemu_virt", "Arm Linux", ARM, ["-march=armv7-a", "-mthumb"],
                 "thumbv7a-none-eabi", ["qemu-arm"], clang="armv7a-none-eabi"),
    "riscv64": linux("riscv64-linux-qemu_virt", "RISC-V 64 bit Linux", RISCV, RV64,
                     "riscv64gc-unknown-none-elf", ["qemu-riscv64"], clang="riscv64"),
    "riscv32": linux("riscv32-linux-qemu_virt", "RISC-V 32 bit Linux", RISCV, RV32,
                     "riscv32imac-unknown-none-elf", ["qemu-riscv32"], clang="riscv32"),
    "microbit": board("thumb-bare-microbit", "micro:bit, Cortex-M0", ARM,
                      ["-mcpu=cortex-m0", "-mthumb"], "thumbv6m-none-eabi",
                      [*ARM_MACHINE, "microbit"],
                      (0, 0x20000000, 0x20004000), ["NRF51"], "cortex-m0", "thumbv6m-none-eabi"),
    "stm32f100": board("thumb-bare-stm32f100", "STM32F100, Cortex-M3", ARM,
                       ["-mcpu=cortex-m3", "-mthumb"], "thumbv7m-none-eabi",
                       [*ARM_MACHINE, "stm32vldiscovery"], (0x08000000, 0x20000000, 0x20002000),
                       ["STM32F1"], "cortex-m3", "thumbv7m-none-eabi"),
    "stm32f405": board("thumb-bare-stm32f405", "STM32F405, Cortex-M4F", ARM,
                       ["-mcpu=cortex-m4", "-mthumb"], "thumbv7em-none-eabi",
                       [*ARM_MACHINE, "olimex-stm32-h405"], (0x08000000, 0x20000000, 0x20020000),
                       ["STM32F4"], "cortex-m4", "thumbv7em-none-eabi"),
    "an505": board("thumb-bare-mps2_an505", "MPS2 AN505, Cortex-M33", ARM,
                   ["-mcpu=cortex-m33", "-mfloat-abi=soft", "-mthumb"], "thumbv8m.main-none-eabi",
                   [*ARM_MACHINE, "mps2-an505"], (0x10000000, 0x38000000, 0x38200000),
                   ["CMSDK=0x50200000"], "cortex-m33", "thumbv8m.main-none-eabi"),
    "an547": board("thumb-bare-mps3_an547", "MPS3 AN547, Cortex-M55", ARM,
                   ["-mcpu=cortex-m55+nomve", "-mfloat-abi=soft", "-mthumb"],
                   "thumbv8m.main-none-eabi", [*ARM_MACHINE, "mps3-an547"],
                   (0x10000000, 0x30000000, 0x30020000), ["CMSDK=0x59303000"], "cortex-m33",
                   "thumbv8m.main-none-eabi"),
    "an536": board("thumb-bare-mps3_an536", "MPS3 AN536, Cortex-R52", ARM,
                   ["-mcpu=cortex-r52", "-mfloat-abi=hard", "-mthumb", "-mno-unaligned-access"],
                   "thumbv8r-none-eabihf", [*ARM_MACHINE, "mps3-an536"],
                   (0x20000000, 0x20400000, 0x20800000),
                   ["CMSDK=0xE7C00000", "FPU"], "", "thumbv8r-none-eabihf"),
    "raspi2": board("thumb-bare-raspi2", "Raspberry Pi 2, Cortex-A7", ARM,
                    ["-mcpu=cortex-a7", "-mfloat-abi=soft", "-mthumb", "-mno-unaligned-access"],
                    "thumbv7a-none-eabi", [*ARM_MACHINE, "raspi2b"], (0x10000, 0x100000, 0x8000000),
                    ["PL011=0x3F201000", "RASPI=0x3F200000"], "cortex-a7", "thumbv7a-none-eabi"),
    "zynq": board("thumb-bare-zynq", "Zynq-7000, Cortex-A9", ARM,
                  ["-mcpu=cortex-a9", "-mfloat-abi=soft", "-mthumb", "-mno-unaligned-access"],
                  "thumbv7a-none-eabi", [*ARM_MACHINE, "xilinx-zynq-a9"],
                  (0x100000, 0x200000, 0x8000000),
                  ["CADENCE=0xE0000000"], "cortex-a9", "thumbv7a-none-eabi"),
    "raspi4": board("aarch64-bare-raspi4", "Raspberry Pi 4, Cortex-A72", A64,
                    ["-mcpu=cortex-a72", "-mstrict-align", "-mgeneral-regs-only"],
                    "aarch64-unknown-none-softfloat",
                    ["qemu-system-aarch64", *SMC, "-M", "raspi4b"],
                    (0x80000, 0x100000, 0x8000000), ["PL011=0xFE201000", "RASPI=0xFE200000"],
                    "", "aarch64-none-elf"),
    "sifive": board("riscv32-bare-sifive_e", "SiFive E, RISC-V 32 bit", RISCV, RV32,
                    "riscv32imac-unknown-none-elf", ["qemu-system-riscv32", *SMC, "-M", "sifive_e"],
                    (0x20400000, 0x80000000, 0x80004000), ["SIFIVE"], "", "riscv32"),
    "rv64": board("riscv64-bare-qemu_virt", "Generic board, RISC-V 64 bit", RISCV, RV64,
                  "riscv64gc-unknown-none-elf",
                  ["qemu-system-riscv64", *SMC, "-bios", "none", "-M", "virt"],
                  (0x80000000, 0x80100000, 0x80200000), ["NS16550=0x10000000"], "", "riscv64"),
    "uno": board("avr-bare-atmega328p", "Arduino Uno, ATmega328P", AVR, ["-mmcu=atmega328p"],
                 "avr-none", ["qemu-system-avr", *SMC, "-M", "uno"], (0, 0x800100, 0x8008FF), [],
                 "atmega328p"),
    "mega": board("avr-bare-atmega2560", "Arduino Mega, ATmega2560", AVR, ["-mmcu=atmega2560"],
                  "avr-none", ["qemu-system-avr", *SMC, "-M", "mega"], (0, 0x800200, 0x8021FF), [],
                  "atmega2560"),
}

KINDS = [
    ("Ves", "release", "ves"),
    ("Ves", "release --keep-rules", "ves"),
    ("C", "GCC -O2", "c"),
    ("C", "GCC -Os", "c"),
    ("C", "Clang -O2", "c"),
    ("C", "Clang -Oz", "c"),
    ("C", "GCC -O3", "c"),
    ("C", "Clang -O3", "c"),
    ("C++", "GCC -O2", "cpp"),
    ("C++", "GCC -Os", "cpp"),
    ("Rust", "opt-level=3", "rs"),
    ("Rust", "opt-level=z", "rs"),
    ("Ada", "GNAT -O2", "adb"),
    ("Ada", "GNAT -Os", "adb"),
]


class Failed(Exception):
    pass


def sh(command, **more):
    done = subprocess.run(
        [str(part) for part in command], capture_output=True, text=True, stdin=subprocess.DEVNULL,
        timeout=600, **more,
    )

    if done.returncode:
        text = (done.stderr + done.stdout).strip().split("\n")
        hit = [line for line in text if re.search("error|undefined|fault|overflow", line)]
        raise Failed((hit or text)[0][:300])

    return done.stdout


def script(memory, avr):
    if memory is None:
        return """ENTRY(_start)
PHDRS { all PT_LOAD FILEHDR PHDRS FLAGS(7); }
SECTIONS {
    . = 0x400000 + SIZEOF_HEADERS;
    __global_pointer$ = 0x400800;
    .text : { *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) } :all
    .data : { *(.data .data.* .got .got.* .sdata .sdata.*) } :all
    .bss : { *(.bss .bss.* .sbss .sbss.* COMMON) } :all
    /DISCARD/ : { *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }
}
"""

    code, data, top = memory
    constants = "*(.rodata .rodata.* .srodata .srodata.*)"

    return f"""ENTRY(_start)
SECTIONS {{
    . = {code:#x};
    .text : {{
        KEEP(*(.start)) *(.init*) *(.text .text.* .progmem*) {"" if avr else constants}
        . = ALIGN(4);
    }}
    data_from = LOADADDR(.data);
    .data {data:#x} : AT(ADDR(.text) + SIZEOF(.text)) {{
        data_start = .;
        *(.data .data.* .got .got.* .sdata .sdata.*) {constants if avr else ""}
        data_end = .;
    }}
    __global_pointer$ = data_start + 0x800;
    .bss (NOLOAD) : {{
        bss_start = .;
        *(.bss .bss.* .sbss .sbss.* COMMON)
        bss_end = .;
    }}
    stack_top = {top:#x};
    /DISCARD/ : {{ *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }}
}}
"""


def ada_runtime(work):
    """The three package specs every program needs, from the runtime of the Cortex-M0."""
    into = work / "rts"
    source = GNAT / "arm-elf/arm-eabi/lib/gnat/light-cortex-m0/gnat"

    for part, size in (("rts", None), ("rts-avr", "2 ** 16")):
        into = work / part
        (into / "adainclude").mkdir(parents=True, exist_ok=True)
        (into / "adalib").mkdir(exist_ok=True)

        for name in ("system.ads", "interfac.ads", "ada.ads"):
            text = (source / name).read_text(encoding="latin-1")

            if size and name == "system.ads":
                text = text.replace("2 ** Word_Size;", f"{size};")

            (into / "adainclude" / name).write_text(text, encoding="latin-1")


def rust_core_for_avr(work):
    """Rust ships no core library for AVR, so build it from the sources of the toolchain."""

    for cpu in ("atmega328p", "atmega2560"):
        root = work / f"sysroot-{cpu}"
        into = root / "lib/rustlib/avr-none/lib"

        if into.exists():
            continue

        crate = work / f"core-{cpu}"
        (crate / "src").mkdir(parents=True, exist_ok=True)
        (crate / "Cargo.toml").write_text(
            '[package]\nname = "none"\nversion = "0.0.0"\nedition = "2021"\n'
            '[profile.release]\npanic = "abort"\ncodegen-units = 1\nlto = "fat"\n'
        )
        (crate / "src/lib.rs").write_text("#![no_std]\n")
        env = dict(os.environ, RUSTC_BOOTSTRAP="1", RUSTFLAGS=f"-C target-cpu={cpu}")
        sh(["cargo", "build", "--release", "--target", "avr-none", "-Z", "build-std=core"],
           cwd=crate, env=env)
        part = root / "part"
        part.mkdir(parents=True)

        for one in (crate / "target/avr-none/release").rglob("lib*.r*"):
            shutil.copy(one, part)

        into.parent.mkdir(parents=True)
        part.rename(into)


def key(kind):
    return re.sub(r"[^a-z0-9]+", "-", f"{kind[2]} {kind[1]}".lower())


def compiler(platform, kind):
    chip = PLATFORMS[platform]
    language, mode, _ = kind

    if "Clang" in mode:
        return ["clang", f"--target={chip['clang']}", *chip["flags"]]

    front, ada = chip["tools"]

    if language == "Ada":
        return [f"{ada}gcc", *chip["flags"]] if ada != "aarch64-linux-gnu-" else [
            "aarch64-linux-gnu-gcc-14", *chip["flags"]
        ]

    if language == "C++" and not shutil.which(f"{front}g++"):
        return [f"{front}gcc", "-B", os.environ["CC1PLUS"], *chip["flags"]]

    return [f"{front}g++" if language == "C++" else f"{front}gcc", *chip["flags"]]


def ves_build(work, platform, kind, job, reps, out):
    source = out / f"{job}.ves"
    text = (ROOT / job / f"{job}.ves").read_text()
    source.write_text(text.replace("reps uint32 = 1;", f"reps uint32 = {reps};"))
    extra = ["--keep-rules"] if "keep" in kind[1] else []
    image = out / "image"
    sh([VES, "release", *extra, "--target", PLATFORMS[platform]["ves"], source, "-o", image])

    return image


def rust_build(work, platform, kind, job, out):
    chip = PLATFORMS[platform]
    level = kind[1].split("=")[1]
    flags = [
        "--edition", "2021", "--crate-type", "staticlib", "-C", "panic=abort", "-C",
        "codegen-units=1", "-C", "lto=fat", "-C", f"opt-level={level}", "-C",
        "relocation-model=static", "--target", chip["rust"],
    ]

    if chip["rust_cpu"]:
        flags += ["-C", f"target-cpu={chip['rust_cpu']}"]

    env = dict(os.environ)

    if chip["rust"] == "avr-none":
        env["RUSTC_BOOTSTRAP"] = "1"
        flags += ["-Z", "unstable-options", "--sysroot", work / f"sysroot-{chip['rust_cpu']}"]

    library = out / "bench.a"
    sh(["rustc", *flags, ROOT / job / f"{job}.rs", "-o", library], env=env)

    return library


def object_build(work, platform, kind, job, out):
    language, mode, ending = kind

    if language == "Rust":
        return rust_build(work, platform, kind, job, out)

    source = ROOT / job / f"{job}.{ending}"
    made = out / f"{job}.o"
    level = mode.split()[-1]

    if language == "Ada":
        rts = work / ("rts-avr" if platform in ("uno", "mega") else "rts")
        sh([*compiler(platform, kind), "-c", level, "-gnat2022", *LEAN, f"--RTS={rts}",
            f"-I{source.parent}", source, "-o", made], cwd=out)

        return made

    extra = CPP if language == "C++" else ["-std=c17"]
    sh([*compiler(platform, kind), "-c", level, *LEAN, *extra, source, "-o", made])

    return made


def object_file(work, platform, kind, job):
    out = work / platform / key(kind) / job
    held = out / ("bench.a" if kind[0] == "Rust" else f"{job}.o")

    if not held.exists():
        out.mkdir(parents=True, exist_ok=True)
        object_build(work, platform, kind, job, out)

    return held


def start_build(work, platform, reps):
    chip = PLATFORMS[platform]
    made = work / "start" / f"{platform}-{reps}.o"

    if not made.exists():
        made.parent.mkdir(exist_ok=True)
        layout = script(chip["memory"], "avr" in chip["rust"])
        (work / "start" / f"{platform}.ld").write_text(layout)
        defines = [f"-D{define}" for define in [*chip["defines"], f"REPS={reps}"]]
        front = compiler(platform, ("C", "GCC -Os", "c"))
        part = made.with_suffix(f".{os.getpid()}.o")
        sh([*front, "-c", "-Os", *LEAN, "-fno-builtin", "-fno-tree-loop-distribute-patterns",
            *defines, START / "start.c", "-o", part])
        part.rename(made)

    return made


def build(work, platform, kind, job, reps=1):
    out = work / platform / key(kind) / f"{job}-{reps}"
    out.mkdir(parents=True, exist_ok=True)

    if kind[0] == "Ves":
        return ves_build(work, platform, kind, job, reps, out)

    made = object_file(work, platform, kind, job)
    front = compiler(platform, ("C", "GCC -Os", "c"))
    image = out / "image"
    layout = work / "start" / f"{platform}.ld"
    start = start_build(work, platform, reps)
    helpers = [] if platform == "x86-32" else ["-lgcc"]
    sh([*front, *LINK, "-T", layout, start, made, *helpers, "-o", image])

    return image


def size(path):
    """The bytes a loader copies: every loaded segment of an ELF file, or the whole flat file."""
    data = path.read_bytes()

    if data[:4] != b"\x7fELF":
        return len(data)

    wide = data[4] == 2
    table = struct.unpack_from("<Q" if wide else "<I", data, 32 if wide else 28)[0]
    step, count = struct.unpack_from("<HH", data, 54 if wide else 42)
    total = 0

    for i in range(count):
        at = table + i * step

        if struct.unpack_from("<I", data, at)[0] == 1:
            place = at + 32 if wide else at + 16
            total += struct.unpack_from("<Q" if wide else "<I", data, place)[0]

    return total


def command(platform, image, count=None):
    chip = PLATFORMS[platform]
    run = list(chip["machine"])

    if not run or run[0].startswith("qemu-") and "system" not in run[0]:
        return [*run, image]

    flat = "avr" in chip["ves"]

    if count:
        run += ["-plugin", f"{COUNTER},out={count}"]

    return [*run, "-bios" if flat else "-kernel", image]


def answer(platform, image, count=None):
    """Runs an image and gives the eight digits it prints."""
    machine = subprocess.Popen(
        [str(part) for part in command(platform, image, count)], stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
    )
    guard = threading.Timer(LIMIT, machine.kill)
    guard.start()
    text = machine.stdout.read(9)

    while count and machine.poll() is None and not count.exists():
        time.sleep(0.01)

    guard.cancel()
    machine.kill()
    machine.wait()

    return text.decode(errors="replace").strip()


def avr_answer(platform, image):
    """Runs an AVR image in a simulator that keeps the chip's own cycle count."""
    text = sh([CYCLES, PLATFORMS[platform]["rust_cpu"], image]).split()

    return text[0], int(text[1])


def x86_answer(image):
    """Runs a program of this machine one instruction at a time."""
    done = subprocess.run([STEP, str(image)], capture_output=True, text=True, timeout=900)

    return done.stdout.strip(), int(done.stderr)


def measure(work, platform, kind, job, wanted):
    row = dict(job=job, platform=platform, language=kind[0], mode=kind[1])
    counts = []
    avr = PLATFORMS[platform]["rust"] == "avr-none"
    bare = PLATFORMS[platform]["memory"] is not None
    here = not PLATFORMS[platform]["machine"]
    most = 3 if here else 9

    for reps in (1, most):
        image = build(work, platform, kind, job, reps)
        note = image.parent / "count" if bare and not avr else None

        if avr or here:
            got, spent = x86_answer(image) if here else avr_answer(platform, image)
            counts.append(spent)
        else:
            if note:
                note.unlink(missing_ok=True)

            got = answer(platform, image, note)

        if got != wanted[job, reps]:
            raise Failed(f"{reps} rounds gave {got[:80]!r}, wanted {wanted[job, reps]}")

        if note:
            counts.append(int(note.read_text()))

        if reps == 1:
            row["bytes"] = size(image)

    if counts:
        row["cycles" if avr else "instructions"] = round((counts[1] - counts[0]) / (most - 1))

    return row


def pick(names, text):
    return [name for name in names if not text or name in text.split(",")]


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("work", type=pathlib.Path)
    ask.add_argument("--jobs", default="")
    ask.add_argument("--platforms", default="")
    ask.add_argument("--languages", default="")
    ask.add_argument("--parallel", type=int, default=10)
    ask.add_argument("--out", type=pathlib.Path)
    args = ask.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    ada_runtime(args.work)

    if any("avr" in PLATFORMS[chip_name]["rust"] for chip_name in pick(PLATFORMS, args.platforms)):
        rust_core_for_avr(args.work)

    jobs = pick(JOBS, args.jobs)
    platforms = pick(PLATFORMS, args.platforms)
    kinds = [kind for kind in KINDS if not args.languages or kind[0] in args.languages.split(",")]
    wanted = {
        (job.__name__, reps): f"{job(reps):08X}" for job in expect.ALL for reps in (1, 3, 9)
    }

    for platform in platforms:
        for reps in (1, 3, 9):
            start_build(args.work, platform, reps)

    todo = [
        (chip_name, kind, job_name)
        for chip_name, kind, job_name in itertools.product(platforms, kinds, jobs)
        if PLATFORMS[chip_name]["clang"] or "Clang" not in kind[1]
    ]
    rows, faults = [], []

    if args.out and args.out.exists():
        rows = json.loads(args.out.read_text())
        held = {(row["platform"], row["language"], row["mode"], row["job"]) for row in rows}
        todo = [
            (chip_name, kind, job_name) for chip_name, kind, job_name in todo
            if (chip_name, kind[0], kind[1], job_name) not in held
        ]

    before = len(rows)
    began = time.time()

    with concurrent.futures.ThreadPoolExecutor(args.parallel) as pool:
        held = {pool.submit(measure, args.work, *one, wanted): one for one in todo}

        for one in concurrent.futures.as_completed(held):
            try:
                rows.append(one.result())

                if len(rows) % 100 == 0:
                    print(len(rows), "done", flush=True)
            except (Failed, OSError, ValueError, subprocess.TimeoutExpired) as fault:
                chip_name, kind, job_name = held[one]
                faults.append(f"{chip_name} | {kind[0]} {kind[1]} | {job_name} | {fault}")
                print(faults[-1][:200], flush=True)

    print(f"{len(rows) - before} of {len(todo)} right in {time.time() - began:.0f} s")

    if args.out:
        rows.sort(key=lambda row: (row["job"], row["platform"], row["language"], row["mode"]))
        args.out.write_text(json.dumps(rows, indent=0) + "\n")


if __name__ == "__main__":
    main()
