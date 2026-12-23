"""The blocks of Ves that reach over several lines."""

import re
from dataclasses import dataclass, replace

from builder.ves_tokens import split_tokens


@dataclass(frozen=True)
class OpenBlocks:
    """The blocks that are open where a line starts."""

    doc: bool = False
    claims: bool = False
    layout: bool = False


def has_open_doc(line):
    return sum(kind == "doc" for kind, _ in split_tokens(line)) % 2 == 1


def has_open_claims(line, was_open):
    if "$ {" in line:
        return True

    return was_open and not line.strip().startswith("}")


def has_open_layout(line, was_open):
    if re.search(r"[:=] layout \{", line):
        return True

    return was_open and not line.startswith("}")


def find_blocks_after(line, blocks):
    if blocks.doc:
        return replace(blocks, doc=line.strip() != '"""')

    return OpenBlocks(
        doc=has_open_doc(line),
        claims=has_open_claims(line, blocks.claims),
        layout=has_open_layout(line, blocks.layout),
    )
