"""The programs of the benchmarks, with what each one does."""

import html

JOBS = {
    "crc32": (
        "CRC-32",
        "Checks 256 bytes, four bits at a time. Zip files and Ethernet frames carry this check.",
    ),
    "sha256": (
        "SHA-256",
        "Hashes a 32 byte digest over and over. Secure boot uses it to check that nobody changed "
        "the firmware.",
    ),
    "aes128": (
        "AES-128",
        "Encrypts a 16 byte block, with the S-box as its only table. Bluetooth and Zigbee radios "
        "use it.",
    ),
    "chacha20": (
        "ChaCha20",
        "Makes a 64 byte block of key stream. It's the cipher you pick when the chip has no AES "
        "hardware.",
    ),
    "fir": (
        "FIR filter",
        "Runs 64 samples through 16 taps in 16 bit fixed point. It cleans up what a sensor reads.",
    ),
    "matrix": (
        "Matrix product",
        "Multiplies two 6 by 6 matrices in 16.16 fixed point, the size a Kalman filter needs to "
        "track position and speed.",
    ),
    "heapsort": (
        "Heapsort",
        "Sorts 128 numbers with no recursion and no extra memory, so the time it takes has a "
        "limit.",
    ),
    "ipv4": (
        "IPv4 headers",
        "Checks and forwards eight packet headers: version, length, checksum and time to live.",
    ),
    "cobs": (
        "COBS framing",
        "Packs 128 bytes so they can go down a serial line, then unpacks them. It trusts the "
        "frame, so it is no receiver for a line with noise.",
    ),
    "ccsds": (
        "Space packets",
        "Builds a CCSDS telemetry packet with a CRC-16 and checks it at the other end. Spacecraft "
        "send their data home in these.",
    ),
    "pid": (
        "PID loop",
        "Runs 100 steps of a loop that drives a motor to a position.",
    ),
    "cordic": (
        "CORDIC",
        "Works out 16 sines with shifts and adds, for chips with no floating point. Each is right "
        "to six digits.",
    ),
}


def make_job_list():
    rows = [
        f'<tr><td><a href="results/{job}.html">{title}</a></td>'
        f"<td>{html.escape(about, quote=False)}</td></tr>"
        for job, (title, about) in JOBS.items()
    ]

    return "\n".join(['<table class="rows two">', *rows, "</table>"])
