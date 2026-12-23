"""The names of the platforms that the benchmarks ran on."""

PLATFORMS = {
    "x86-64": "x86-64 Linux",
    "x86-32": "x86 32 bit Linux",
    "aarch64": "AArch64 Linux",
    "raspi4": "Raspberry Pi 4, Cortex-A72",
    "arm": "Arm Linux, Thumb code",
    "raspi2": "Raspberry Pi 2, Cortex-A7",
    "zynq": "Zynq-7000, Cortex-A9",
    "an536": "MPS3 AN536, Cortex-R52",
    "microbit": "micro:bit, Cortex-M0",
    "stm32f100": "STM32F100, Cortex-M3",
    "stm32f405": "STM32F405, Cortex-M4F",
    "an505": "MPS2 AN505, Cortex-M33",
    "an547": "MPS3 AN547, Cortex-M55",
    "riscv64": "RISC-V 64 bit Linux",
    "rv64": "RISC-V 64 bit board",
    "riscv32": "RISC-V 32 bit Linux",
    "sifive": "SiFive E, RISC-V 32 bit",
    "uno": "Arduino Uno, ATmega328P",
    "mega": "Arduino Mega, ATmega2560",
}

# The platform that stands for each instruction set in the results of version 6.
INSTRUCTION_SETS = {
    "x86-64": "x86-64",
    "raspi4": "Arm, 64 bit",
    "stm32f405": "Arm, 32 bit Thumb",
    "rv64": "RISC-V, 64 bit",
    "sifive": "RISC-V, 32 bit",
}
