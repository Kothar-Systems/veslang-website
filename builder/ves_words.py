"""The class of a word of Ves, by the word and the line around it."""

import re
from dataclasses import dataclass

from builder.ves_tokens import (
    BUILT_IN_TYPES,
    CLAIM_VALUES,
    CLAIMS,
    CLAUSE_WORDS,
    KEYWORDS,
    LAYOUT_WORDS,
)


@dataclass(frozen=True)
class Line:
    text: str
    has_claims: bool
    has_layout: bool


@dataclass(frozen=True)
class Word:
    """`before` and `after` are the tokens beside it, empty at the ends of the line."""

    text: str
    before: str
    after: str
    is_first: bool
    line: Line


def is_claim(word):
    if not word.line.has_claims:
        return False

    return word.text in CLAIM_VALUES or (word.is_first and word.text in CLAIMS)


def is_layout_word(word):
    return word.line.has_layout and word.text in LAYOUT_WORDS and not word.is_first


def is_not_member(word):
    return word.before != "."


def is_reserved(word):
    return word.text in KEYWORDS and is_not_member(word) and word.after not in ("(", "::")


def is_before_address(word):
    return bool(re.search(r"\bat 0x", word.line.text))


def is_declaration_head(word):
    return word.is_first and bool(re.match(r"\s*\w+ \^?[A-Za-z_]", word.line.text))


def is_in_wait(word):
    return "wait " in word.line.text


def is_uncalled(word):
    return word.after != "("


def is_in_event(word):
    return bool(re.match(r"\s*on (start|dma)", word.line.text))


def is_in_journal(word):
    return bool(re.search(r"\bjournal in\b|\bmigrate from\b", word.line.text))


def is_before_origin(word):
    """Whether from says where a journal migrates from or where a checksum begins."""
    return is_in_journal(word) or bool(re.search(r"\bchecksum \w+ from\b", word.line.text))


def is_in_extern(word):
    return "extern" in word.line.text


# These words are keywords only in some places.
KEYWORD_PLACES = {
    "on": is_not_member,
    "when": is_not_member,
    "for": is_not_member,
    "at": is_before_address,
    "frame": is_declaration_head,
    "unit": is_declaration_head,
    "within": is_in_wait,
    "reduce": is_uncalled,
    "start": is_in_event,
    "half": is_in_event,
    "full": is_in_event,
    "version": is_in_journal,
    "migrate": is_in_journal,
    "from": is_before_origin,
    "c": is_in_extern,
}


def is_keyword(word):
    if word.text in CLAUSE_WORDS or is_reserved(word):
        return True

    is_in_place = KEYWORD_PLACES.get(word.text)

    return is_in_place is not None and is_in_place(word)


def is_plain(word):
    # Both are types only in the signature of a function that makes code.
    if word.text in ("name", "code"):
        return not re.search(r"\(.*: name\b.*= code \{", word.line.text)

    return word.text in ("frame", "unit", "within")


def is_type(word):
    name = word.text.lstrip("^")

    return name in BUILT_IN_TYPES or name[0].isupper()


def is_call(word):
    return word.after == "("


# The first rule that fits a word decides its class.
WORD_RULES = (
    (is_claim, "claim"),
    (is_layout_word, "lay"),
    (is_keyword, "kw"),
    (is_plain, ""),
    (is_type, "type"),
    (is_call, "fn"),
)


def find_word_class(word):
    return next((css_class for has_class, css_class in WORD_RULES if has_class(word)), "")
