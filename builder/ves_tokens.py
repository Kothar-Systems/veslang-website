"""The words and tokens of Ves."""

import re

KEYWORDS = set(
    "type choice record layout journal states reactor interrupt connect module use extern reserve "
    "check var ghost owns input output on every when wait for in collect "
    "ret none never true false and or not as if change take copy ref untrusted secret atomic dma "
    "asm quote of per".split()
)

CLAUSE_WORDS = {"cycles", "touches"}

BUILT_IN_TYPES = set(
    "u8 u16 u32 u64 i8 i16 i32 i64 usize isize bool text addr f32 f64 fraction16 fraction32 "
    "fixed32 vector3 fresh name code".split()
)

LAYOUT_WORDS = set(
    "at byte bit width read write acknowledge consume after big little length checksum".split()
)

CLAIMS = set(
    "public vectorized kernel unroll tile decreases cycles stack bytes energy naked region phase "
    "consteval align linear release zeroed little big priority gap overrun deadline output input "
    "analog interrupt pins".split()
)

CLAIM_VALUES = set("drop latest fault rising falling both before_dram".split())

TOKEN = re.compile(
    r'(?P<doc>""")'
    r'|(?P<text>"[^"\n]*")'
    r"|(?P<tag>@[a-z]+)"
    r"|(?P<num>0x[0-9A-Fa-f_]+|\d[\d_]*(?:\.\d+)?(?:KiB|MiB|uJ|ms|us|s)?\b)"
    r"|(?P<name>\^?[A-Za-z_][A-Za-z0-9_]*)"
    r"|(?P<op>->|::|\.\.|\+%|-%|\*%|\+\||-\||\*\||<<|>>|==|!=|<=|>=|[-+*/%&|^=<>.,:;?!$~(){}\[\]])"
    r"|(?P<space>\s+)"
    r"|(?P<bad>.)"
)


def split_tokens(line):
    for match in TOKEN.finditer(line):
        yield match.lastgroup, match.group()
