"""The results of the benchmarks and how to pick from them."""

import json
import math

from builder.figures import format_number
from builder.paths import BENCH, ROOT, read_json

RESULTS = read_json(BENCH / "results.json")


def read_rows(name):
    path = BENCH / name

    return read_json(path) if path.exists() else []


SIX = read_rows("version6.json")
RESULTS += SIX
JOBS = {
    "crc32": ("CRC-32", "Checks 256 bytes, four bits at a time. Zip files and Ethernet frames "
              "carry this check."),
    "sha256": ("SHA-256", "Hashes a 32 byte digest over and over. Secure boot uses it to check "
               "that nobody changed the firmware."),
    "aes128": ("AES-128", "Encrypts a 16 byte block, with the S-box as its only table. Bluetooth "
               "and Zigbee radios use it."),
    "chacha20": ("ChaCha20", "Makes a 64 byte block of key stream. It's the cipher you pick when "
                 "the chip has no AES hardware."),
    "fir": ("FIR filter", "Runs 64 samples through 16 taps in 16 bit fixed point. It cleans up "
            "what a sensor reads."),
    "matrix": ("Matrix product", "Multiplies two 6 by 6 matrices in 16.16 fixed point, the size a "
               "Kalman filter needs to track position and speed."),
    "heapsort": ("Heapsort", "Sorts 128 numbers with no recursion and no extra memory, so the time "
                 "it takes has a limit."),
    "ipv4": ("IPv4 headers", "Checks and forwards eight packet headers: version, length, checksum "
             "and time to live."),
    "cobs": ("COBS framing", "Packs 128 bytes so they can go down a serial line, then unpacks "
             "them. It trusts the frame, so it is no receiver for a line with noise."),
    "ccsds": ("Space packets", "Builds a CCSDS telemetry packet with a CRC-16 and checks it at the "
              "other end. Spacecraft send their data home in these."),
    "pid": ("PID loop", "Runs 100 steps of a loop that drives a motor to a position."),
    "cordic": ("CORDIC", "Works out 16 sines with shifts and adds, for chips with no floating "
               "point. Each is right to six digits."),
}
CHECKED = {
    "crc32": "Python's zlib gives the same answers.",
    "sha256": "Python's hashlib gives the same answers.",
    "aes128": "The first block is the test vector of FIPS 197. This AES looks up a table by bytes "
    "of the key, so its time can give the key away through a cache. The one in our library uses "
    "no table.",
    "chacha20": "The first block is the test vector of RFC 8439.",
}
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
INSTRUCTION_SETS = {
    "x86-64": "x86-64",
    "raspi4": "Arm, 64 bit",
    "stm32f405": "Arm, 32 bit Thumb",
    "rv64": "RISC-V, 64 bit",
    "sifive": "RISC-V, 32 bit",
}

LANGUAGES = [
    ("Ves", "ves", "today"), ("C", "c", "c"), ("C++", "cpp", "cpp"), ("Rust", "rs", "rust"),
    ("Ada", "adb", "ada"),
]
MODES = {
    "version 6": "version 6",
    "release": "first compiler",
    "release --keep-rules": "first compiler, run-time checks kept",
    "opt-level=3": "rustc opt-level=3",
    "opt-level=z": "rustc opt-level=z",
}


def count_work(row):
    return row.get("instructions", row.get("cycles"))


def pick_rows(job=None, platform=None, language=None, mode=None):
    return [
        row for row in RESULTS
        if (job is None or row["job"] == job) and (platform is None or row["platform"] == platform)
        and (language is None or row["language"] == language)
        and (mode is None or row["mode"] == mode)
    ]


def find_mean_ratio(platform, language, mode, what=count_work, base="GCC -O2"):
    """The mean over the twelve programs of the work or the bytes against one build of the C."""
    logs = []

    for job in JOBS:
        one = what(pick_rows(job, platform, language, mode)[0])
        first = what(pick_rows(job, platform, "C", base)[0])
        logs.append(math.log(one / first))

    return math.exp(sum(logs) / len(logs))


def list_six_platforms():
    return [platform for platform in PLATFORMS if any(row["platform"] == platform for row in SIX)]


def find_best(job, platform, language, what, six=False):
    values = [
        what(row)
        for row in pick_rows(job, platform, language)
        if what(row) is not None and (row["mode"] == "version 6") == six
    ]

    return min(values) if values else None


def write_index():
    """The rows of the index as short arrays, with names held once."""
    jobs, platforms = list(JOBS), list(PLATFORMS)
    kinds = sorted({(result["language"], result["mode"]) for result in RESULTS})
    rows = []

    for result in RESULTS:
        beside = pick_rows(result["job"], result["platform"]) if count_work(result) else []
        same = [count_work(other) for other in beside if count_work(other)]
        rows.append([
            jobs.index(result["job"]), platforms.index(result["platform"]),
            kinds.index((result["language"], result["mode"])),
            result["bytes"],
            count_work(result) or 0,
            round(count_work(result) / min(same), 2) if same else 0,
        ])

    data = {
        "jobs": [[job, JOBS[job][0]] for job in jobs],
        "platforms": [[platform, PLATFORMS[platform]] for platform in platforms],
        "kinds": [[language, MODES.get(mode, mode)] for language, mode in kinds],
        "cycles": [platforms.index("uno"), platforms.index("mega")],
    }
    text = json.dumps(data, separators=(",", ":"))[:-1]
    body = ",\n".join(json.dumps(row, separators=(",", ":")) for row in sorted(rows))
    (ROOT / "web" / "scripts" / "results_data.js").write_text(
        "/* Written by make.py from bench/results.json. A row holds the places of the program, the\n"
        "platform and the build in the lists below, then bytes, work and how many times the best. */\n"
        f"window.VES_RESULTS = {text},\"rows\":[\n{body}\n]}};\n"
    )


def count_results():
    return format_number(len(RESULTS))
