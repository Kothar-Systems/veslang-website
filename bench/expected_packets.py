"""The expected answers of the checksum and the three packet formats."""

import zlib

from expected_total import MASK, add_to_total


def answer_crc32(rounds):
    data = bytearray((i * 7 + 3) & 255 for i in range(256))
    checksum = 0

    for _ in range(rounds):
        data[0] = checksum & 255
        checksum = zlib.crc32(data)

    return checksum


def sum_header(packet):
    """The Internet checksum of the 20 bytes of an IPv4 header."""
    total = sum(packet[i] << 8 | packet[i + 1] for i in range(0, 20, 2))

    return 0xFFFF - (total % 0xFFFF or 0xFFFF * (total > 0))


def write_checksum(packet):
    packet[10:12] = 0, 0
    packet[10:12] = divmod(sum_header(packet), 256)


def make_ipv4_packet(number, total):
    packet = [(i * 13 + number) & 255 for i in range(20)]
    packet[0] = 0x45
    packet[8] = 1 if number == 5 else 64
    packet[4:6] = total >> 8 & 255, total & 255
    write_checksum(packet)

    return packet


def answer_ipv4(rounds):
    total = 0

    for _ in range(rounds):
        packets = [make_ipv4_packet(i, total) for i in range(8)]

        for packet in packets:
            is_sent = packet[8] > 1

            if is_sent:
                packet[8] -= 1
                write_checksum(packet)

            total = add_to_total(total, is_sent)
            total = (total + (packet[10] << 8 | packet[11])) & MASK

    return total


def encode_cobs(data):
    return b"".join(bytes([len(part) + 1]) + part for part in data.split(b"\0"))


def answer_cobs(rounds):
    total = 0
    frame = bytearray(130)

    for _ in range(rounds):
        data = bytes(((i * 37 & 255) + (total & 255)) & 0x1F for i in range(128))
        encoded = encode_cobs(data)
        frame[:len(encoded) + 1] = encoded + b"\0"

        total = add_to_total(total, len(encoded))
        total = add_to_total(total, 128)
        total = (total + sum(left ^ right for left, right in zip(frame, data))) & MASK

    return total


def sum_crc16(data):
    checksum = 0xFFFF

    for byte in data:
        checksum ^= byte << 8

        for _ in range(8):
            checksum = (checksum << 1 ^ (0x1021 if checksum & 0x8000 else 0)) & 0xFFFF

    return checksum


def answer_ccsds(rounds):
    assert sum_crc16(b"123456789") == 0x29B1
    total = 0

    for round_number in range(rounds):
        sequence = 0xC000 | round_number & 0x3FFF
        head = b"".join(number.to_bytes(2, "big") for number in (0x0923, sequence, 49))
        body = bytes((i * 5 + total) & 255 for i in range(48))
        total = add_to_total(total, sum_crc16(head + body))

    return total
