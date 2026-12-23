"""Reads the rules of the grammar page and tries tokens against them."""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from builder.ves_tokens import KEYWORDS  # noqa: E402

PARTS = re.compile(r'"[^"]*"|\'[^\']*\'|\w+|[\[\]{}()|]')

TOKEN_KINDS = {
    "text", "quantity", "decimal", "integer", "TypeName", "name", "NL", "doc_tag", "keyword",
    "line",
}


def read_rules(page):
    """The alternatives of each rule as tuples of parts. Options and repeats get their own rules."""
    rules = {}

    for block in re.findall(r"^```grammar\n(.*?)^```$", page, re.S | re.M):
        for rule in re.split(r"\n(?=\w+ = )", block.strip()):
            name, _, body = rule.partition(" = ")
            rules[name] = []
            add_alternatives(rules, name, PARTS.findall(body))

    return {
        name: alternatives for name, alternatives in rules.items() if name not in TOKEN_KINDS
    }


def add_alternatives(rules, name, parts):
    """Takes the parts off the list, up to the bracket that closes this group."""
    sequence = []

    while parts and parts[0] not in ("]", "}", ")"):
        part = parts.pop(0)

        if part == "|":
            rules[name].append(tuple(sequence))
            sequence = []
        elif part in ("[", "{", "("):
            sequence.append(add_group(rules, name, part, parts))
        else:
            sequence.append(part)

    rules[name].append(tuple(sequence))


def add_group(rules, name, bracket, parts):
    group = f"{name}.{len(rules)}"
    rules[group] = []
    add_alternatives(rules, group, parts)
    parts.pop(0)

    if bracket == "[":
        rules[group].append(())
    elif bracket == "{":
        single = f"{group}.once"
        rules[single] = rules[group]
        rules[group] = [(), (group, single)]

    return group


def is_match(part, token):
    kind, text = token

    if part[0] in "\"'":
        return text == part[1:-1]

    if part == "name":
        return kind == "name" and text not in KEYWORDS

    if part == "keyword":
        return kind == "name" and text in KEYWORDS

    return kind == part


def add_derived_states(rules, columns, place):
    """Fills a column with every state that its states lead to before the next token."""
    column = columns[place]
    waiting = list(column)
    empty_names = set()

    while waiting:
        name, parts, dot, origin = waiting.pop()

        if dot == len(parts):
            derived = [
                (outer_name, outer_parts, outer_dot + 1, outer_origin)
                for outer_name, outer_parts, outer_dot, outer_origin in columns[origin]
                if outer_dot < len(outer_parts) and outer_parts[outer_dot] == name
            ]

            if origin == place:
                empty_names.add(name)
        elif parts[dot] in rules:
            derived = [(parts[dot], alternative, 0, place) for alternative in rules[parts[dot]]]

            if parts[dot] in empty_names:
                derived.append((name, parts, dot + 1, origin))
        else:
            continue

        waiting += [state for state in dict.fromkeys(derived) if state not in column]
        column.update(derived)


def read_next_token(rules, column, token):
    """The states of a column that go on past this token."""
    return {
        (name, parts, dot + 1, origin)
        for name, parts, dot, origin in column
        if dot < len(parts) and parts[dot] not in rules and is_match(parts[dot], token)
    }


def follow_rules(rules, start, tokens):
    """Earley's recogniser. Gives how many tokens the rules can read, and whether that is all."""
    columns = [{(start, alternative, 0, 0) for alternative in rules[start]}]

    for place, token in enumerate(tokens):
        add_derived_states(rules, columns, place)
        columns.append(read_next_token(rules, columns[place], token))

    add_derived_states(rules, columns, len(tokens))
    read_count = max(place for place, column in enumerate(columns) if column)
    is_whole = any(
        name == start and dot == len(parts) and origin == 0
        for name, parts, dot, origin in columns[-1]
    )

    return read_count, is_whole
