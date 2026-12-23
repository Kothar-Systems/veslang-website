"""The words, tokens and types of C, C++, Rust and Ada."""

import re
from collections.abc import Callable
from dataclasses import dataclass

C_KEYWORDS = set(
    "static const volatile unsigned int char void return if else while for struct switch case "
    "break default enum typedef long extern sizeof do".split()
)

CPP_KEYWORDS = set(
    "static const constexpr volatile unsigned int char bool void return if else while for "
    "struct class switch case break default enum typedef long extern sizeof template typename "
    "auto public private explicit operator static_cast reinterpret_cast static_assert true false "
    "this using namespace".split()
)

RUST_KEYWORDS = set(
    "fn let mut const pub extern for in if else while loop match return break impl struct "
    "enum use self Self as true false unsafe static type where move ref".split()
)

ADA_KEYWORDS = set(
    "package body is begin end procedure function return type array range of constant for "
    "loop in reverse while if then elsif else exit when and or xor not mod with use pragma others "
    "out new subtype".split()
)

C_COMMENT = r"//.*|/\*.*?\*/"
C_NUMBER = r"\b0x[0-9A-Fa-f_]+u?\b|\b\d[\d_]*(?:[iu]\d+)?\b"
C_DIRECTIVE = r"(?P<kw>^\s*#\w+)"


@dataclass(frozen=True)
class Language:
    keywords: set
    pattern: re.Pattern
    is_type: Callable
    normalize_name: Callable = str


def compile_token_pattern(comment, number, directive=C_DIRECTIVE):
    """Every group but `name` and `space` is called after the class of its token."""
    return re.compile(
        rf"(?P<doc>{comment})|{directive}"
        r"|(?P<str>\"[^\"\n]*\"|<[a-z0-9_/]+(?:\.h)?>(?=\s*$)|'[^'\\]'(?!\w))"
        rf"|(?P<num>{number})|(?P<name>[A-Za-z_]\w*!?)|(?P<space>\s+)|(?P<op>.)"
    )


def is_c_type(name):
    capitalized = re.match(r"[A-Z][A-Za-z0-9]*[a-z0-9]$|[A-Z]{2,}\w*$", name)

    return name.endswith("_t") or capitalized is not None


def is_rust_type(name):
    return name[0].isupper() or bool(re.match(r"(?:[iu](?:8|16|32|64|size)|bool|str)$", name))


def is_ada_type(name):
    return name.startswith("Unsigned_") or name in ("Integer", "String", "Boolean")


C = Language(C_KEYWORDS, compile_token_pattern(C_COMMENT, C_NUMBER), is_c_type)
CPP = Language(CPP_KEYWORDS, compile_token_pattern(C_COMMENT, C_NUMBER), is_c_type)

RUST = Language(
    RUST_KEYWORDS,
    compile_token_pattern(r"//.*", C_NUMBER, r"(?P<mark>#!?\[[^\]]*\])"),
    is_rust_type,
)

ADA = Language(
    ADA_KEYWORDS,
    compile_token_pattern(r"--.*", r"\b\d[\d_]*(?:#[0-9A-Fa-f_]+#)?\b"),
    is_ada_type,
    str.lower,
)
