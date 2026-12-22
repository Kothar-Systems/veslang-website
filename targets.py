"""The targets of Ves and what each can do today."""

STATUS = {
    "works": ("Works", "The test suite builds programs for it, runs them and compares the output."),
    "builds": ("Builds", "The compiler writes the image. Its code has not been run yet."),
    "planned": ("Planned", "The build plan holds it."),
}

CHIPS = [
    (
        "x86",
        [
            ("Linux, 64 bit", "x86-64", "ELF", "works"),
            ("Linux, 32 bit", "i686", "ELF", "works"),
            ("UEFI", "x86-64", "PE", "works"),
            ("BIOS, long mode", "x86-64", "Disk", "works"),
            ("BIOS, protected mode", "i686", "Disk", "works"),
            ("BIOS, real mode", "8086, 16 bit", "Disk", "works"),
        ],
    ),
    (
        "Arm Cortex-M",
        [
            ("BBC micro:bit", "nRF51, Cortex-M0", "ELF", "works"),
            ("STM32F100", "Cortex-M3", "ELF", "works"),
            ("STM32F405", "Cortex-M4F", "ELF", "works"),
            ("Arm MPS2 AN505", "Cortex-M33", "ELF", "works"),
            ("Arm MPS3 AN547", "Cortex-M55", "ELF", "works"),
            ("Raspberry Pi Pico", "RP2040, Cortex-M0+", "UF2", "builds"),
            ("Raspberry Pi Pico 2", "RP2350, Cortex-M33", "UF2", "builds"),
        ],
    ),
    (
        "Arm Cortex-A and Cortex-R, 32 bit",
        [
            ("Linux", "Arm, Thumb code", "ELF", "works"),
            ("Raspberry Pi 2", "BCM2836, Cortex-A7", "Flat", "works"),
            ("Zynq-7000", "Cortex-A9", "ELF", "works"),
            ("Arm MPS3 AN536", "Cortex-R52", "ELF", "works"),
        ],
    ),
    (
        "AArch64",
        [
            ("Linux", "ARMv8-A", "ELF", "works"),
            ("UEFI", "ARMv8-A", "PE", "works"),
            ("Raspberry Pi 4", "BCM2711, Cortex-A72", "Flat", "works"),
            ("Generic board", "Cortex-A53", "ELF", "works"),
        ],
    ),
    (
        "RISC-V, 32 bit",
        [
            ("Linux", "RV32", "ELF", "works"),
            ("SiFive E", "FE310", "ELF", "works"),
            ("Generic board", "RV32", "ELF", "works"),
            ("ESP32-C3", "RV32IMC", "ESP image", "builds"),
            ("ESP32-C6", "RV32IMAC", "ESP image", "builds"),
            ("Raspberry Pi Pico 2", "RP2350, Hazard3", "UF2", "builds"),
        ],
    ),
    (
        "RISC-V, 64 bit",
        [
            ("Linux", "RV64", "ELF", "works"),
            ("Generic board", "RV64", "ELF", "works"),
            ("UEFI", "RV64", "PE", "builds"),
        ],
    ),
    (
        "AVR",
        [
            ("Arduino Uno", "ATmega328P", "Flat, Intel HEX", "works"),
            ("Arduino Mega", "ATmega2560", "Flat, Intel HEX", "works"),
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
    ("Cortex-M DSP and Helium", "Signal processing on Cortex-M4, M33 and M55"),
    ("RISC-V V, Zve32x, Zve32f and P", "Vectors and packed arithmetic"),
    ("SVE2", "Vectors on AArch64"),
    ("PIE", "Vectors on the ESP32-S3 and ESP32-P4"),
]


def status(name):
    return f'<td class="status {name}">{STATUS[name][0]}</td>'


def count(name):
    return sum(row[3] == name for _, rows in CHIPS for row in rows)


SUMMARY = [
    ("x86", "Linux at 64 and 32 bits, UEFI, and BIOS at 64, 32 and 16 bits", ""),
    ("Arm Cortex-M", "micro:bit, STM32F100, STM32F405, Cortex-M33, Cortex-M55", "Pico, Pico 2"),
    ("Arm Cortex-A and R, 32 bit", "Linux, Raspberry Pi 2, Zynq-7000, Cortex-R52", ""),
    ("AArch64", "Linux, UEFI, Raspberry Pi 4, Cortex-A53", ""),
    ("RISC-V, 32 bit", "Linux, SiFive E, generic RV32", "ESP32-C3, ESP32-C6, Pico 2"),
    ("RISC-V, 64 bit", "Linux, generic RV64", "UEFI"),
    ("AVR", "Arduino Uno, Arduino Mega", ""),
]


def summary_table():
    out = [
        '<div class="scroll"><table class="targets">',
        "<tr><th>Architecture</th><th>Works</th><th>Builds, not run yet</th></tr>",
    ]
    for family, works, builds in SUMMARY:
        out.append(f"<tr><td>{family}</td><td>{works}</td><td>{builds}</td></tr>")
    out.append("</table></div>")
    return "\n".join(out)


def target_tables():
    out = []
    for family, rows in CHIPS:
        anchor = "".join(c if c.isalnum() else "-" for c in family.lower())
        out.append(f'<h2 id="{anchor}">{family}</h2>')
        out.append('<div class="scroll"><table class="targets full">')
        heads = ("Board or system", "Processor", "Image", "Status")
        out.append("<tr>" + "".join(f"<th>{h}</th>" for h in heads) + "</tr>")
        for board, chip, image, state in rows:
            out.append(
                f"<tr><td>{board}</td><td>{chip}</td><td>{image}</td>{status(state)}</tr>"
            )
        out.append("</table></div>")
    for title, anchor, rows in (
        ("Planned architectures", "planned", PLANNED),
        ("Planned processor features", "features", FEATURES),
    ):
        out.append(f'<h2 id="{anchor}">{title}</h2>')
        out.append('<div class="scroll"><table class="targets full">')
        for name, what in rows:
            out.append(f"<tr><td>{name}</td><td>{what}</td>{status('planned')}</tr>")
        out.append("</table></div>")
    return "\n".join(out)
