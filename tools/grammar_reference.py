"""The rules of the grammar page beside those of the reference."""

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Rules that the reference leaves open or states in words. tools/grammar.py reads code by them.
FILLED_IN = {"call", "core_type", "expr", "fname", "pattern", "record_value", "statement"}


def add_block_rules(rules, block):
    """A line with an indent goes on with the rule above it, and the first text of a rule stays."""
    name = None

    for line in block.split("\n"):
        head = re.match(r"(\w+) = ", line)

        if head:
            name = head.group(1)
            text_before_note = re.split(r"(?<=\S) {4,}", line)[0]
            rules.setdefault(name, text_before_note)
        elif name and line.startswith("  "):
            rules[name] += " " + line.strip()
        else:
            name = None


def read_rules(text):
    """Each grammar rule by its name, with the spaces evened out and no note behind it."""
    rules = {}

    for block in re.findall(r"^```[a-z]*\n(.*?)^```$", text, re.S | re.M):
        add_block_rules(rules, block)

    return {name: " ".join(rule.split()) for name, rule in rules.items()}


def find_used_names(rules):
    unquoted = " ".join(re.sub(r'"[^"]*"', "", rule) for rule in rules.values())

    return set(re.findall(r"\w+", unquoted))


def find_grammar_faults(reference):
    """Compares the rules of the grammar page, and the rules they name, with the reference."""
    reference_rules = read_rules(reference)
    page_rules = read_rules((ROOT / "guide" / "grammar.md").read_text())
    different = [
        f"{name} differs"
        for name, rule in page_rules.items()
        if name in reference_rules
        and name not in FILLED_IN
        and reference_rules[name] != rule
    ]

    missing = find_used_names(page_rules) & set(reference_rules) - set(page_rules)

    return different + [f"{name} is missing" for name in sorted(missing)]
