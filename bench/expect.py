#!/usr/bin/env python3
"""The expected answer of each benchmark, worked out apart from the programs."""

from expected_ciphers import answer_aes128, answer_chacha20, answer_sha256
from expected_numbers import (
    answer_cordic,
    answer_fir,
    answer_heapsort,
    answer_matrix,
    answer_pid,
)
from expected_packets import answer_ccsds, answer_cobs, answer_crc32, answer_ipv4

ANSWERS = {
    "crc32": answer_crc32,
    "sha256": answer_sha256,
    "aes128": answer_aes128,
    "chacha20": answer_chacha20,
    "fir": answer_fir,
    "matrix": answer_matrix,
    "heapsort": answer_heapsort,
    "ipv4": answer_ipv4,
    "cobs": answer_cobs,
    "ccsds": answer_ccsds,
    "pid": answer_pid,
    "cordic": answer_cordic,
}

JOBS = list(ANSWERS)


def format_answer(job, rounds):
    """The eight digits that a right program prints after so many rounds."""
    return f"{ANSWERS[job](rounds):08X}"


def main():
    assert format_answer("aes128", 1) == "69C4E0D8"
    assert format_answer("chacha20", 1) == "E4E7F110"

    for job in JOBS:
        print(job, format_answer(job, 1), format_answer(job, 9))


if __name__ == "__main__":
    main()
