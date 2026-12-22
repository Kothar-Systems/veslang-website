#!/usr/bin/env python3
"""The expected answer of each benchmark, worked out apart from the programs."""

import hashlib
import math
import zlib

M = 0xFFFFFFFF
FIPS_KEY = bytes(range(16))
RFC_KEY = list(range(32))


def rotl(v, n):
    return (v << n | v >> (32 - n)) & M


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


def gmul(a, b):
    out = 0
    while b:
        if b & 1:
            out ^= a
        a = a << 1 ^ (0x11B if a & 128 else 0)
        b >>= 1
    return out


def sbox():
    out = []
    for x in range(256):
        inverse = next((y for y in range(256) if gmul(x, y) == 1), 0)
        s = 0x63
        for i in range(5):
            s ^= (inverse << i | inverse >> (8 - i)) & 255
        out.append(s)
    return out


def aes128(reps):
    box = sbox()
    words = [list(FIPS_KEY[i:i + 4]) for i in range(0, 16, 4)]
    rcon = 1
    for i in range(4, 44):
        t = words[i - 1]
        if i % 4 == 0:
            t = [box[b] for b in t[1:] + t[:1]]
            t[0] ^= rcon
            rcon = gmul(rcon, 2)
        words.append([a ^ b for a, b in zip(words[i - 4], t)])
    keys = [sum(words[i:i + 4], []) for i in range(0, 44, 4)]
    state = [i * 17 for i in range(16)]
    for _ in range(reps):
        state = [a ^ b for a, b in zip(state, keys[0])]
        for n in range(1, 11):
            state = [box[b] for b in state]
            grid = [[state[(c + r) % 4 * 4 + r] for r in range(4)] for c in range(4)]
            if n < 10:
                mix = [2, 3, 1, 1]
                grid = [
                    [
                        gmul(col[0], mix[-r % 4]) ^ gmul(col[1], mix[(1 - r) % 4])
                        ^ gmul(col[2], mix[(2 - r) % 4]) ^ gmul(col[3], mix[(3 - r) % 4])
                        for r in range(4)
                    ]
                    for col in grid
                ]
            state = [a ^ b for a, b in zip(sum(grid, []), keys[n])]
    return int.from_bytes(bytes(state[:4]), "big")


def chacha20(reps):
    key = [int.from_bytes(bytes(RFC_KEY[i:i + 4]), "little") for i in range(0, 32, 4)]
    head = [int.from_bytes(b"expand 32-byte k"[i:i + 4], "little") for i in range(0, 16, 4)]
    out = [0] * 16
    for _ in range(reps):
        start = head + key + [1, 0x09000000, 0x4A000000, 0]
        x = start[:]
        rounds = [(0, 4, 8, 12), (1, 5, 9, 13), (2, 6, 10, 14), (3, 7, 11, 15)]
        rounds += [(0, 5, 10, 15), (1, 6, 11, 12), (2, 7, 8, 13), (3, 4, 9, 14)]
        for a, b, c, d in rounds * 10:
            for p, q, s, n in ((a, b, d, 16), (c, d, b, 12), (a, b, d, 8), (c, d, b, 7)):
                x[p] = (x[p] + x[q]) & M
                x[s] = rotl(x[s] ^ x[p], n)
        out = [(a + b) & M for a, b in zip(x, start)]
        key = out[:8]
    return out[0]


def lcg(seed):
    return (seed * 1103515245 + 12345) & M


def fir(reps):
    half = [-120, -310, -280, 410, 1890, 3950, 5870, 6970]
    taps = half + half[::-1]
    seed, total, samples = 1, 0, []
    for _ in range(80):
        seed = lcg(seed)
        samples.append((seed >> 16 & 0x7FFF) - 16384)
    for r in range(reps):
        out = []
        for n in range(64):
            v = math.floor((sum(t * samples[n + i] for i, t in enumerate(taps)) + 16384) / 32768)
            out.append(max(-32768, min(32767, v)))
        for v in out:
            total = (total * 31 + v % 65536) & M
        samples[r % 64] = out[(r + 7) % 64]
    return total


def matrix(reps):
    span = range(6)
    a = [[((i * 5 + j * 3) % 11 - 5) * 1800 for j in span] for i in span]
    b = [[65536 * (i == j) for j in span] for i in span]
    total = 0
    for _ in range(reps):
        c = [[sum(a[i][k] * b[k][j] for k in span) >> 16 for j in span] for i in span]
        for i in span:
            for j in span:
                b[i][j] = c[i][j] + 65536 * (i == j)
                total = (total * 31 + c[i][j]) & M
    return total


def heapsort(reps):
    seed, total = 1, 0
    for _ in range(reps):
        data = []
        for _ in range(128):
            seed = lcg(seed)
            data.append(seed >> 16)
        for v in sorted(data)[::16]:
            total = (total * 31 + v) & M
    return total


def ipv4(reps):
    def check(p):
        total = sum(p[i] << 8 | p[i + 1] for i in range(0, 20, 2))
        return 0xFFFF - (total % 0xFFFF or 0xFFFF * (total > 0))

    total = 0
    for _ in range(reps):
        packets = []
        for i in range(8):
            p = [(j * 13 + i) & 255 for j in range(20)]
            p[0], p[4], p[5], p[8] = 0x45, total >> 8 & 255, total & 255, 1 if i == 5 else 64
            p[10:12] = 0, 0
            p[10:12] = divmod(check(p), 256)
            packets.append(p)
        for p in packets:
            sent = p[8] > 1
            if sent:
                p[8] -= 1
                p[10:12] = 0, 0
                p[10:12] = divmod(check(p), 256)
            total = (total * 31 + sent) & M
            total = (total + (p[10] << 8 | p[11])) & M
    return total


def cobs(reps):
    total = 0
    coded = bytearray(130)
    for _ in range(reps):
        data = bytes(((i * 37 & 255) + (total & 255)) & 0x1F for i in range(128))
        coded_now = b"".join(bytes([len(p) + 1]) + p for p in data.split(b"\0"))
        coded[:len(coded_now) + 1] = coded_now + b"\0"
        total = (total * 31 + len(coded_now)) & M
        total = (total * 31 + 128) & M
        total = (total + sum(a ^ b for a, b in zip(coded, data))) & M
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
    for r in range(reps):
        head = (0x0923).to_bytes(2, "big") + (0xC000 | r & 0x3FFF).to_bytes(2, "big")
        body = bytes((i * 5 + total) & 255 for i in range(48))
        total = (total * 31 + crc16(head + (49).to_bytes(2, "big") + body)) & M
    return total


def pid(reps):
    def clamp(v, limit):
        return max(-limit, min(limit, v))

    position = velocity = integral = last = total = 0
    for r in range(reps):
        target = -8000 if r % 2 else 8000
        for _ in range(100):
            error = target - position
            integral = clamp(integral + error, 200000)
            drive = clamp((600 * error + 10 * integral + 900 * (error - last)) >> 10, 4000)
            last = error
            velocity += (drive - velocity) >> 3
            position = clamp(position + (velocity >> 4), 20000)
            total = (total * 31 + position) & M
    return total


def cordic(reps):
    angles = [round(math.atan(2.0 ** -i) * 2 ** 28) for i in range(24)]
    gain = round(math.prod((1 + 4.0 ** -i) ** -0.5 for i in range(24)) * 2 ** 28)
    total = 0
    for _ in range(reps):
        angle = -400000000 + (total & 0xFFFF)
        for _ in range(16):
            x, y, left = gain, 0, angle
            for i, step in enumerate(angles):
                s = 1 if left >= 0 else -1
                x, y, left = x - s * (y >> i), y + s * (x >> i), left - s * step
            if abs(angle) < 1.57 * 2 ** 28:
                assert abs(y / 2 ** 28 - math.sin(angle / 2 ** 28)) < 1e-6
            total = (total * 31 + y) & M
            angle += 50000000
    return total


ALL = [
    crc32, sha256, aes128, chacha20, fir, matrix, heapsort, ipv4, cobs, ccsds, pid, cordic,
]


def main():
    assert aes128(1) == 0x69C4E0D8
    assert chacha20(1) == 0xE4E7F110
    for job in ALL:
        print(job.__name__, *(f"{job(n):08X}" for n in (1, 9)))


if __name__ == "__main__":
    main()
