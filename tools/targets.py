"""The targets of Ves and what each can do today."""

import re

CHIPS = [
    (
        "Arm Cortex-M",
        [
            ("BBC micro:bit", "nRF51, Cortex-M0", "ELF", "works"),
            ("STM32F100", "Cortex-M3", "ELF", "works"),
            ("STM32F405", "Cortex-M4F", "ELF", "six"),
            ("Arm MPS2 AN505", "Cortex-M33", "ELF", "works"),
            ("Arm MPS3 AN547", "Cortex-M55", "ELF", "works"),
            ("Raspberry Pi Pico", "RP2040, Cortex-M0+", "UF2", "builds"),
            ("Raspberry Pi Pico 2", "RP2350, Cortex-M33", "UF2", "six"),
        ],
    ),
    (
        "RISC-V, 32 bit",
        [
            ("Linux", "RV32", "ELF", "six"),
            ("SiFive E", "FE310", "ELF", "works"),
            ("QEMU virt", "RV32", "ELF", "six"),
            ("ESP32-C3", "RV32IMC", "ESP image", "builds"),
            ("ESP32-C6", "RV32IMAC", "ESP image", "builds"),
            ("Raspberry Pi Pico 2", "RP2350, Hazard3", "UF2", "builds"),
        ],
    ),
    (
        "AVR",
        [
            ("Arduino Uno", "ATmega328P", "Flat, Intel HEX", "works"),
            ("Arduino Mega", "ATmega2560", "Flat, Intel HEX", "works"),
        ],
    ),
    (
        "Arm Cortex-A and Cortex-R, 32 bit",
        [
            ("Linux", "Arm, Thumb code", "ELF", "six"),
            ("Raspberry Pi 2", "BCM2836, Cortex-A7", "Flat", "works"),
            ("Zynq-7000", "Cortex-A9", "ELF", "works"),
            ("Arm MPS3 AN536", "Cortex-R52", "ELF", "works"),
        ],
    ),
    (
        "AArch64",
        [
            ("Linux", "ARMv8-A", "ELF", "six"),
            ("UEFI", "ARMv8-A", "PE", "works"),
            ("Raspberry Pi 4", "BCM2711, Cortex-A72", "Flat", "works"),
            ("Generic board", "Cortex-A53", "ELF", "works"),
        ],
    ),
    (
        "RISC-V, 64 bit",
        [
            ("Linux", "RV64", "ELF", "six"),
            ("QEMU virt", "RV64", "ELF", "six"),
            ("UEFI", "RV64", "PE", "builds"),
        ],
    ),
    (
        "x86",
        [
            ("Linux, 64 bit", "x86-64", "ELF", "six"),
            ("Linux, 32 bit", "i686", "ELF", "works"),
            ("UEFI", "x86-64", "PE", "works"),
            ("BIOS, long mode", "x86-64", "Disk", "works"),
            ("BIOS, protected mode", "i686", "Disk", "works"),
            ("BIOS, real mode", "8086, 16 bit", "Disk", "works"),
        ],
    ),
]

PLANNED = [
    ("Xtensa", "ESP32, ESP32-S3"),
    ("RISC-V RV32E", "CH32V003"),
    ("TriCore", "Infineon AURIX"),
    ("RH850, RX, RL78", "Renesas car and factory controllers"),
    ("MSP430", "TI low power controllers"),
    ("dsPIC, PIC24", "Microchip 16 bit controllers"),
    ("C2000", "TI motor and power control"),
    ("ARC, Hexagon", "Synopsys and Qualcomm signal processors"),
    ("8051, 8 bit PIC, STM8", "The smallest chips"),
    ("Holtek, Padauk", "Low cost 8 bit controllers"),
    ("PTX, SPIR-V", "Jetson GPUs, and Vulkan compute"),
]

FEATURES = [
    ("Helium", "Vectors on Cortex-M55"),
    ("RISC-V V, Zve32x, Zve32f and P", "Vectors and packed arithmetic"),
    ("SVE2", "Vectors on AArch64"),
    ("PIE", "Vectors on the ESP32-S3 and ESP32-P4"),
]


COLUMNS = {
    "six": (
        "Version 6",
        "The version 6 compiler builds for it. The programs run on Linux, in an emulator, or in "
        "our own simulator for the Pico 2.",
    ),
    "works": (
        "First compiler",
        "Our first compiler built programs for it, and we ran them in an emulator and checked what "
        "they print.",
    ),
    "builds": ("Never run", "Our first compiler wrote the image, and nobody has run it."),
}


def count(state=None):
    """How many targets have a state, or all of them."""
    return sum(state in (None, row[3]) for _, rows in CHIPS for row in rows)


def count_word(state):
    small = "none one two three four five six seven eight nine ten eleven twelve".split()
    number = count(state)

    return small[number] if number < len(small) else str(number)


def joined(text):
    """Keeps a name with a hyphen on one line."""
    return re.sub(r"\b\w+-\w+\b\+?", r'<span class="s">\g<0></span>', text)


def target(board, chip, image):
    image = image.replace("Flat", "flat").replace("Disk", "disk")

    return f"<li>{board}<span>{chip} ({image})</span></li>"


def target_table():
    """One row for each processor family and one column for each state."""
    heads = "".join(
        f'<th scope="col"><b class="{name}">{title}</b><span>{count(name)} targets</span>'
        f"<p>{about}</p></th>"
        for name, (title, about) in COLUMNS.items()
    )
    out = [
        '<table class="matrix"><thead><tr><th scope="col"><span class="unseen">Processor family'
        f"</span></th>{heads}</tr></thead><tbody>"
    ]

    for family, rows in CHIPS:
        anchor = "".join(letter if letter.isalnum() else "-" for letter in family.lower())
        out.append(f'<tr id="{anchor}"><th scope="row">{joined(family)}</th>')

        for name, (title, _) in COLUMNS.items():
            items = "".join(target(*row[:3]) for row in rows if row[3] == name)
            cell = f'<b class="{name}">{title}</b><ul>{items}</ul>' if items else ""
            out.append(f'<td class="{name}">{cell}</td>')

        out.append("</tr>")

    out.append("</tbody></table>")

    return "\n".join(out)


def planned_lists():
    out = ['<div class="split planned-lists">']

    for title, anchor, rows in (
        ("Planned architectures", "planned", PLANNED),
        ("Planned processor features", "features", FEATURES),
    ):
        items = "".join(f"<div><dt>{name}</dt><dd>{joined(what)}</dd></div>" for name, what in rows)
        out.append(f'<section><h2 id="{anchor}">{title}</h2><dl>{items}</dl></section>')

    out.append("</div>")

    return "\n".join(out)
