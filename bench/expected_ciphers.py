"""The expected answers of the hash and the two ciphers."""

import functools
import hashlib
import operator

from expected_total import MASK

FIPS_KEY = bytes(range(16))
RFC_KEY = bytes(range(32))
MIX_ROW = [2, 3, 1, 1]

QUARTERS = [
    (0, 4, 8, 12), (1, 5, 9, 13), (2, 6, 10, 14), (3, 7, 11, 15),
    (0, 5, 10, 15), (1, 6, 11, 12), (2, 7, 8, 13), (3, 4, 9, 14),
]


def answer_sha256(rounds):
    digest = bytes(32)

    for _ in range(rounds):
        digest = hashlib.sha256(digest).digest()

    return int.from_bytes(digest[:4], "big")


def multiply_bytes(left, right):
    """The product in the field of AES."""
    product = 0

    while right:
        if right & 1:
            product ^= left

        left = left << 1 ^ (0x11B if left & 128 else 0)
        right >>= 1

    return product


def substitute_byte(value):
    inverse = next(
        (candidate for candidate in range(256) if multiply_bytes(value, candidate) == 1),
        0,
    )

    substitute = 0x63

    for i in range(5):
        substitute ^= (inverse << i | inverse >> (8 - i)) & 255

    return substitute


def xor_lists(left, right):
    return [left_byte ^ right_byte for left_byte, right_byte in zip(left, right)]


def expand_key(key, substitutes):
    """The eleven round keys of AES, with 16 bytes each."""
    words = [list(key[i:i + 4]) for i in range(0, 16, 4)]
    round_constant = 1

    for i in range(4, 44):
        word = words[i - 1]

        if i % 4 == 0:
            word = [substitutes[byte] for byte in word[1:] + word[:1]]
            word[0] ^= round_constant
            round_constant = multiply_bytes(round_constant, 2)

        words.append(xor_lists(words[i - 4], word))

    return [sum(words[i:i + 4], []) for i in range(0, 44, 4)]


def shift_rows(state):
    return [state[(column + row) % 4 * 4 + row] for column in range(4) for row in range(4)]


def mix_column(column):
    return [
        functools.reduce(
            operator.xor,
            (multiply_bytes(column[i], MIX_ROW[(i - row) % 4]) for i in range(4)),
        )
        for row in range(4)
    ]


def encrypt_block(state, round_keys, substitutes):
    state = xor_lists(state, round_keys[0])

    for round_number in range(1, 11):
        state = shift_rows([substitutes[byte] for byte in state])

        if round_number < 10:
            state = sum((mix_column(state[i:i + 4]) for i in range(0, 16, 4)), [])

        state = xor_lists(state, round_keys[round_number])

    return state


def answer_aes128(rounds):
    substitutes = [substitute_byte(value) for value in range(256)]
    round_keys = expand_key(FIPS_KEY, substitutes)
    state = [i * 17 for i in range(16)]

    for _ in range(rounds):
        state = encrypt_block(state, round_keys, substitutes)

    return int.from_bytes(bytes(state[:4]), "big")


def rotate_left(value, amount):
    return (value << amount | value >> (32 - amount)) & MASK


def read_words(data):
    return [int.from_bytes(data[i:i + 4], "little") for i in range(0, len(data), 4)]


def mix_quarter(block, first, second, third, fourth):
    """The quarter round of ChaCha, in place."""
    steps = (
        (first, second, fourth, 16), (third, fourth, second, 12),
        (first, second, fourth, 8), (third, fourth, second, 7),
    )

    for target, source, mixed, amount in steps:
        block[target] = (block[target] + block[source]) & MASK
        block[mixed] = rotate_left(block[mixed] ^ block[target], amount)


def answer_chacha20(rounds):
    head = read_words(b"expand 32-byte k")
    key = read_words(RFC_KEY)
    stream = [0] * 16

    for _ in range(rounds):
        start = head + key + [1, 0x09000000, 0x4A000000, 0]
        block = start[:]

        for quarter in QUARTERS * 10:
            mix_quarter(block, *quarter)

        stream = [(word + start_word) & MASK for word, start_word in zip(block, start)]
        key = stream[:8]

    return stream[0]
