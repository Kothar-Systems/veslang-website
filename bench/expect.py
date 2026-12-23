#!/usr/bin/env python3
"""The expected answer of each benchmark, worked out apart from the programs."""

import hashlib
import math
import zlib

MASK = 0xFFFFFFFF
FIPS_KEY = bytes(range(16))
RFC_KEY = list(range(32))


def rotl(value, amount):
    return (value << amount | value >> (32 - amount)) & MASK


def crc32(reps):
    data = bytearray((i * 7 + 3) & 255 for i in range(256))
    crc = 0

    for _ in range(reps):
        data[0] = crc & 255
        crc = zlib.crc32(data)

    return crc


def sha256(reps):
    digest = bytes(32)

    for _ in range(reps):
        digest = hashlib.sha256(digest).digest()

    return int.from_bytes(digest[:4], "big")


def gmul(left, right):
    out = 0

    while right:
        if right & 1:
            out ^= left

        left = left << 1 ^ (0x11B if left & 128 else 0)
        right >>= 1

    return out


def sbox():
    out = []

    for value in range(256):
        inverse = next((candidate for candidate in range(256) if gmul(value, candidate) == 1), 0)
        shifted = 0x63

        for i in range(5):
            shifted ^= (inverse << i | inverse >> (8 - i)) & 255

        out.append(shifted)

    return out


def aes128(reps):
    box = sbox()
    words = [list(FIPS_KEY[i:i + 4]) for i in range(0, 16, 4)]
    rcon = 1

    for i in range(4, 44):
        word = words[i - 1]

        if i % 4 == 0:
            word = [box[byte] for byte in word[1:] + word[:1]]
            word[0] ^= rcon
            rcon = gmul(rcon, 2)

        words.append([left ^ byte for left, byte in zip(words[i - 4], word)])

    keys = [sum(words[i:i + 4], []) for i in range(0, 44, 4)]
    state = [i * 17 for i in range(16)]

    for _ in range(reps):
        state = [left ^ byte for left, byte in zip(state, keys[0])]

        for round_number in range(1, 11):
            state = [box[byte] for byte in state]
            grid = [
                [state[(column + row) % 4 * 4 + row] for row in range(4)] for column in range(4)
            ]

            if round_number < 10:
                mix = [2, 3, 1, 1]
                grid = [
                    [
                        gmul(mixed[0], mix[-row % 4]) ^ gmul(mixed[1], mix[(1 - row) % 4])
                        ^ gmul(mixed[2], mix[(2 - row) % 4]) ^ gmul(mixed[3], mix[(3 - row) % 4])
                        for row in range(4)
                    ]
                    for mixed in grid
                ]

            state = [left ^ byte for left, byte in zip(sum(grid, []), keys[round_number])]

    return int.from_bytes(bytes(state[:4]), "big")


def chacha20(reps):
    key = [int.from_bytes(bytes(RFC_KEY[i:i + 4]), "little") for i in range(0, 32, 4)]
    head = [int.from_bytes(b"expand 32-byte k"[i:i + 4], "little") for i in range(0, 16, 4)]
    out = [0] * 16

    for _ in range(reps):
        start = head + key + [1, 0x09000000, 0x4A000000, 0]
        block = start[:]
        rounds = [(0, 4, 8, 12), (1, 5, 9, 13), (2, 6, 10, 14), (3, 7, 11, 15)]
        rounds += [(0, 5, 10, 15), (1, 6, 11, 12), (2, 7, 8, 13), (3, 4, 9, 14)]

        for first, second, third, fourth in rounds * 10:
            quarter = (
                (first, second, fourth, 16), (third, fourth, second, 12),
                (first, second, fourth, 8), (third, fourth, second, 7),
            )

            for target, source, mixed, amount in quarter:
                block[target] = (block[target] + block[source]) & MASK
                block[mixed] = rotl(block[mixed] ^ block[target], amount)

        out = [(first + second) & MASK for first, second in zip(block, start)]
        key = out[:8]

    return out[0]


def lcg(seed):
    return (seed * 1103515245 + 12345) & MASK


def fir(reps):
    half = [-120, -310, -280, 410, 1890, 3950, 5870, 6970]
    taps = half + half[::-1]
    seed, total, samples = 1, 0, []

    for _ in range(80):
        seed = lcg(seed)
        samples.append((seed >> 16 & 0x7FFF) - 16384)

    for round_number in range(reps):
        out = []

        for place in range(64):
            whole = sum(tap * samples[place + i] for i, tap in enumerate(taps))
            value = math.floor((whole + 16384) / 32768)
            out.append(max(-32768, min(32767, value)))

        for value in out:
            total = (total * 31 + value % 65536) & MASK

        samples[round_number % 64] = out[(round_number + 7) % 64]

    return total


def matrix(reps):
    span = range(6)
    left = [[((i * 5 + j * 3) % 11 - 5) * 1800 for j in span] for i in span]
    right = [[65536 * (i == j) for j in span] for i in span]
    total = 0

    for _ in range(reps):
        product = [[sum(left[i][k] * right[k][j] for k in span) >> 16 for j in span] for i in span]

        for i in span:
            for j in span:
                right[i][j] = product[i][j] + 65536 * (i == j)
                total = (total * 31 + product[i][j]) & MASK

    return total


def heapsort(reps):
    seed, total = 1, 0

    for _ in range(reps):
        data = []

        for _ in range(128):
            seed = lcg(seed)
            data.append(seed >> 16)

        for value in sorted(data)[::16]:
            total = (total * 31 + value) & MASK

    return total


def ipv4(reps):
    def check(packet):
        total = sum(packet[i] << 8 | packet[i + 1] for i in range(0, 20, 2))

        return 0xFFFF - (total % 0xFFFF or 0xFFFF * (total > 0))

    total = 0

    for _ in range(reps):
        packets = []

        for i in range(8):
            packet = [(j * 13 + i) & 255 for j in range(20)]
            packet[0], packet[8] = 0x45, 1 if i == 5 else 64
            packet[4], packet[5] = total >> 8 & 255, total & 255
            packet[10:12] = 0, 0
            packet[10:12] = divmod(check(packet), 256)
            packets.append(packet)

        for packet in packets:
            sent = packet[8] > 1

            if sent:
                packet[8] -= 1
                packet[10:12] = 0, 0
                packet[10:12] = divmod(check(packet), 256)

            total = (total * 31 + sent) & MASK
            total = (total + (packet[10] << 8 | packet[11])) & MASK

    return total


def cobs(reps):
    total = 0
    coded = bytearray(130)

    for _ in range(reps):
        data = bytes(((i * 37 & 255) + (total & 255)) & 0x1F for i in range(128))
        coded_now = b"".join(bytes([len(part) + 1]) + part for part in data.split(b"\0"))
        coded[:len(coded_now) + 1] = coded_now + b"\0"
        total = (total * 31 + len(coded_now)) & MASK
        total = (total * 31 + 128) & MASK
        total = (total + sum(left ^ right for left, right in zip(coded, data))) & MASK

    return total


def ccsds(reps):
    def crc16(data):
        crc = 0xFFFF

        for byte in data:
            crc ^= byte << 8

            for _ in range(8):
                crc = (crc << 1 ^ (0x1021 if crc & 0x8000 else 0)) & 0xFFFF

        return crc

    assert crc16(b"123456789") == 0x29B1
    total = 0

    for round_number in range(reps):
        head = (0x0923).to_bytes(2, "big") + (0xC000 | round_number & 0x3FFF).to_bytes(2, "big")
        body = bytes((i * 5 + total) & 255 for i in range(48))
        total = (total * 31 + crc16(head + (49).to_bytes(2, "big") + body)) & MASK

    return total


def pid(reps):
    def clamp(value, limit):
        return max(-limit, min(limit, value))

    position = velocity = integral = last = total = 0

    for round_number in range(reps):
        target = -8000 if round_number % 2 else 8000

        for _ in range(100):
            error = target - position
            integral = clamp(integral + error, 200000)
            drive = clamp((600 * error + 10 * integral + 900 * (error - last)) >> 10, 4000)
            last = error
            velocity += (drive - velocity) >> 3
            position = clamp(position + (velocity >> 4), 20000)
            total = (total * 31 + position) & MASK

    return total


def cordic(reps):
    angles = [round(math.atan(2.0 ** -i) * 2 ** 28) for i in range(24)]
    gain = round(math.prod((1 + 4.0 ** -i) ** -0.5 for i in range(24)) * 2 ** 28)
    total = 0

    for _ in range(reps):
        angle = -400000000 + (total & 0xFFFF)

        for _ in range(16):
            across, tall, left = gain, 0, angle

            for i, step in enumerate(angles):
                sign = 1 if left >= 0 else -1
                left -= sign * step
                across, tall = across - sign * (tall >> i), tall + sign * (across >> i)

            if abs(angle) < 1.57 * 2 ** 28:
                assert abs(tall / 2 ** 28 - math.sin(angle / 2 ** 28)) < 1e-6

            total = (total * 31 + tall) & MASK
            angle += 50000000

    return total


ALL = [
    crc32, sha256, aes128, chacha20, fir, matrix, heapsort, ipv4, cobs, ccsds, pid, cordic,
]


def main():
    assert aes128(1) == 0x69C4E0D8
    assert chacha20(1) == 0xE4E7F110

    for job in ALL:
        print(job.__name__, *(f"{job(rounds):08X}" for rounds in (1, 9)))


if __name__ == "__main__":
    main()
