"""The platforms of the benchmarks, with the flags and the emulator of each."""

import os
import pathlib

GNAT = pathlib.Path(os.environ.get("GNAT", "gnat"))
ARM_TOOLS = ("arm-none-eabi-", f"{GNAT}/arm-elf/bin/arm-eabi-")
ARM64_TOOLS = ("aarch64-linux-gnu-", "aarch64-linux-gnu-")
AVR_TOOLS = ("avr-", f"{GNAT}/avr-elf/bin/avr-")
HOST_TOOLS = ("", "")
RISCV_TOOLS = ("riscv64-unknown-elf-", f"{GNAT}/riscv64-elf/bin/riscv64-elf-")

RISCV32_FLAGS = ["-march=rv32imac_zicsr", "-mabi=ilp32", "-mcmodel=medany"]
RISCV64_FLAGS = ["-march=rv64gc", "-mabi=lp64d", "-mcmodel=medany"]

SERIAL = ["-display", "none", "-monitor", "none", "-serial", "stdio"]
ARM_BOARD = ["qemu-system-arm", "-semihosting", *SERIAL, "-M"]

LINUX_PLATFORMS = {
    "x86-64": {
        "ves": "x86_64-linux-pc",
        "rust": "x86_64-unknown-linux-gnu",
        "clang": "x86_64-linux-gnu",
        "tools": HOST_TOOLS,
        "flags": [],
        "machine": [],
    },
    "x86-32": {
        "ves": "x86_32-linux-pc",
        "rust": "i686-unknown-linux-gnu",
        "clang": "i686-linux-gnu",
        "tools": HOST_TOOLS,
        "flags": ["-m32", "-march=i686"],
        "machine": [],
    },
    "aarch64": {
        "ves": "aarch64-linux-qemu_virt",
        "rust": "aarch64-unknown-linux-gnu",
        "clang": "aarch64-linux-gnu",
        "tools": ARM64_TOOLS,
        "flags": [],
        "machine": ["qemu-aarch64"],
    },
    "arm": {
        "ves": "thumb-linux-qemu_virt",
        "rust": "thumbv7a-none-eabi",
        "clang": "armv7a-none-eabi",
        "tools": ARM_TOOLS,
        "flags": ["-march=armv7-a", "-mthumb"],
        "machine": ["qemu-arm"],
    },
    "riscv64": {
        "ves": "riscv64-linux-qemu_virt",
        "rust": "riscv64gc-unknown-none-elf",
        "clang": "riscv64",
        "tools": RISCV_TOOLS,
        "flags": RISCV64_FLAGS,
        "machine": ["qemu-riscv64"],
    },
    "riscv32": {
        "ves": "riscv32-linux-qemu_virt",
        "rust": "riscv32imac-unknown-none-elf",
        "clang": "riscv32",
        "tools": RISCV_TOOLS,
        "flags": RISCV32_FLAGS,
        "machine": ["qemu-riscv32"],
    },
}

# The memory of a board is where its code starts, where its data starts and where its stack ends.
ARM_BOARDS = {
    "microbit": {
        "ves": "thumb-bare-microbit",
        "rust": "thumbv6m-none-eabi",
        "rust_cpu": "cortex-m0",
        "clang": "thumbv6m-none-eabi",
        "flags": ["-mcpu=cortex-m0", "-mthumb"],
        "machine": [*ARM_BOARD, "microbit"],
        "memory": (0, 0x20000000, 0x20004000),
        "defines": ["NRF51"],
    },
    "stm32f100": {
        "ves": "thumb-bare-stm32f100",
        "rust": "thumbv7m-none-eabi",
        "rust_cpu": "cortex-m3",
        "clang": "thumbv7m-none-eabi",
        "flags": ["-mcpu=cortex-m3", "-mthumb"],
        "machine": [*ARM_BOARD, "stm32vldiscovery"],
        "memory": (0x08000000, 0x20000000, 0x20002000),
        "defines": ["STM32F1"],
    },
    "stm32f405": {
        "ves": "thumb-bare-stm32f405",
        "rust": "thumbv7em-none-eabi",
        "rust_cpu": "cortex-m4",
        "clang": "thumbv7em-none-eabi",
        "flags": ["-mcpu=cortex-m4", "-mthumb"],
        "machine": [*ARM_BOARD, "olimex-stm32-h405"],
        "memory": (0x08000000, 0x20000000, 0x20020000),
        "defines": ["STM32F4"],
    },
    "an505": {
        "ves": "thumb-bare-mps2_an505",
        "rust": "thumbv8m.main-none-eabi",
        "rust_cpu": "cortex-m33",
        "clang": "thumbv8m.main-none-eabi",
        "flags": ["-mcpu=cortex-m33", "-mfloat-abi=soft", "-mthumb"],
        "machine": [*ARM_BOARD, "mps2-an505"],
        "memory": (0x10000000, 0x38000000, 0x38200000),
        "defines": ["CMSDK=0x50200000"],
    },
    "an547": {
        "ves": "thumb-bare-mps3_an547",
        "rust": "thumbv8m.main-none-eabi",
        "rust_cpu": "cortex-m33",
        "clang": "thumbv8m.main-none-eabi",
        "flags": ["-mcpu=cortex-m55+nomve", "-mfloat-abi=soft", "-mthumb"],
        "machine": [*ARM_BOARD, "mps3-an547"],
        "memory": (0x10000000, 0x30000000, 0x30020000),
        "defines": ["CMSDK=0x59303000"],
    },
    "an536": {
        "ves": "thumb-bare-mps3_an536",
        "rust": "thumbv8r-none-eabihf",
        "clang": "thumbv8r-none-eabihf",
        "flags": [
            "-mcpu=cortex-r52", "-mfloat-abi=hard", "-mthumb", "-mno-unaligned-access",
        ],
        "machine": [*ARM_BOARD, "mps3-an536"],
        "memory": (0x20000000, 0x20400000, 0x20800000),
        "defines": ["CMSDK=0xE7C00000", "FPU"],
    },
    "raspi2": {
        "ves": "thumb-bare-raspi2",
        "rust": "thumbv7a-none-eabi",
        "rust_cpu": "cortex-a7",
        "clang": "thumbv7a-none-eabi",
        "flags": ["-mcpu=cortex-a7", "-mfloat-abi=soft", "-mthumb", "-mno-unaligned-access"],
        "machine": [*ARM_BOARD, "raspi2b"],
        "memory": (0x10000, 0x100000, 0x8000000),
        "defines": ["PL011=0x3F201000", "RASPI=0x3F200000"],
    },
    "zynq": {
        "ves": "thumb-bare-zynq",
        "rust": "thumbv7a-none-eabi",
        "rust_cpu": "cortex-a9",
        "clang": "thumbv7a-none-eabi",
        "flags": ["-mcpu=cortex-a9", "-mfloat-abi=soft", "-mthumb", "-mno-unaligned-access"],
        "machine": [*ARM_BOARD, "xilinx-zynq-a9"],
        "memory": (0x100000, 0x200000, 0x8000000),
        "defines": ["CADENCE=0xE0000000"],
    },
}

OTHER_BOARDS = {
    "raspi4": {
        "ves": "aarch64-bare-raspi4",
        "rust": "aarch64-unknown-none-softfloat",
        "clang": "aarch64-none-elf",
        "tools": ARM64_TOOLS,
        "flags": ["-mcpu=cortex-a72", "-mstrict-align", "-mgeneral-regs-only"],
        "machine": ["qemu-system-aarch64", *SERIAL, "-M", "raspi4b"],
        "memory": (0x80000, 0x100000, 0x8000000),
        "defines": ["PL011=0xFE201000", "RASPI=0xFE200000"],
    },
    "sifive": {
        "ves": "riscv32-bare-sifive_e",
        "rust": "riscv32imac-unknown-none-elf",
        "clang": "riscv32",
        "tools": RISCV_TOOLS,
        "flags": RISCV32_FLAGS,
        "machine": ["qemu-system-riscv32", *SERIAL, "-M", "sifive_e"],
        "memory": (0x20400000, 0x80000000, 0x80004000),
        "defines": ["SIFIVE"],
    },
    "rv64": {
        "ves": "riscv64-bare-qemu_virt",
        "rust": "riscv64gc-unknown-none-elf",
        "clang": "riscv64",
        "tools": RISCV_TOOLS,
        "flags": RISCV64_FLAGS,
        "machine": ["qemu-system-riscv64", *SERIAL, "-bios", "none", "-M", "virt"],
        "memory": (0x80000000, 0x80100000, 0x80200000),
        "defines": ["NS16550=0x10000000"],
    },
    "uno": {
        "ves": "avr-bare-atmega328p",
        "rust": "avr-none",
        "rust_cpu": "atmega328p",
        "tools": AVR_TOOLS,
        "flags": ["-mmcu=atmega328p"],
        "machine": ["qemu-system-avr", *SERIAL, "-M", "uno"],
        "memory": (0, 0x800100, 0x8008FF),
        "defines": [],
    },
    "mega": {
        "ves": "avr-bare-atmega2560",
        "rust": "avr-none",
        "rust_cpu": "atmega2560",
        "tools": AVR_TOOLS,
        "flags": ["-mmcu=atmega2560"],
        "machine": ["qemu-system-avr", *SERIAL, "-M", "mega"],
        "memory": (0, 0x800200, 0x8021FF),
        "defines": [],
    },
}

DEFAULTS = {"rust_cpu": "", "clang": "", "memory": None, "tools": ARM_TOOLS, "defines": ["LINUX"]}

PLATFORMS = {
    name: {**DEFAULTS, **platform}
    for name, platform in {**LINUX_PLATFORMS, **ARM_BOARDS, **OTHER_BOARDS}.items()
}


def is_avr(platform):
    return PLATFORMS[platform]["rust"] == "avr-none"


def is_board(platform):
    """Whether the program runs with no system under it."""
    return PLATFORMS[platform]["memory"] is not None


def is_this_machine(platform):
    return not PLATFORMS[platform]["machine"]
