"""Reads how much room a program takes."""

import struct


def read_loaded_size(path):
    """The bytes a loader copies: every loaded segment of an ELF file, or the whole flat file."""
    data = path.read_bytes()

    if data[:4] != b"\x7fELF":
        return len(data)

    is_wide = data[4] == 2
    word = "<Q" if is_wide else "<I"
    table = struct.unpack_from(word, data, 32 if is_wide else 28)[0]
    entry_size, entry_count = struct.unpack_from("<HH", data, 54 if is_wide else 42)
    total = 0

    for i in range(entry_count):
        entry = table + i * entry_size
        kind = struct.unpack_from("<I", data, entry)[0]

        if kind == 1:
            total += struct.unpack_from(word, data, entry + (32 if is_wide else 16))[0]

    return total
