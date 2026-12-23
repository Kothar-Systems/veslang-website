#!/usr/bin/env python3
"""python3 tools/grammar.py reads every listing of the guide by the rules of the grammar page."""

import pathlib
import re
import sys
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from builder.highlight import KEYWORDS  # noqa: E402

PARTS = re.compile(r'"[^"]*"|\'[^\']*\'|\w+|[\[\]{}()|]')
TOKENS = re.compile(
    r'(?P<doc>@\w+\s*"""[\s\S]*?""")'
    r'|(?P<text>"(?:\\.|[^"\\])*")'
    r"|(?P<quantity>\d[\d_]*(?:\.\d+)?(?:KiB|MiB|ms|us|uJ|s)\b)"
    r"|(?P<decimal>\d[\d_]*\.\d+(?:e-?\d+)?|\d[\d_]*e-?\d+)"
    r"|(?P<integer>0x[0-9A-Fa-f_]+|\d[\d_]*)"
    r"|(?P<TypeName>[A-Z]\w*)"
    r"|(?P<name>[a-z]\w*)"
    r"|(?P<NL>\n)"
    r"|(?P<sign>::|->|\.\.|[+*-][%|]|<<|>>|[=!<>]=|[-+*/%&|^<>=.,:;?!$~()\[\]{}_])"
    r"|(?P<space>[ \t]+)"
)
KINDS = {
    "text", "quantity", "decimal", "integer", "TypeName", "name", "NL", "doc_tag", "keyword",
    "line",
}
ASSEMBLY = re.compile(r"(?P<head>\basm touches [^\n{]*\{\n)(?P<lines>.*?)(?P<foot>\n *\})", re.S)


def read_rules(text):
    """The alternatives of each rule as tuples of parts. Options and repeats get their own rules."""
    rules = defaultdict(list)

    def add_choice(name, parts):
        sequence = []

        while parts and parts[0] not in ("]", "}", ")"):
            part = parts.pop(0)

            if part == "|":
                rules[name].append(tuple(sequence))
                sequence = []
            elif part in "[{(":
                inner = f"{name}.{len(rules)}"
                rules[inner] = []
                add_choice(inner, parts)
                parts.pop(0)

                if part == "[":
                    rules[inner].append(())
                elif part == "{":
                    once = f"{inner}.once"
                    rules[once] = rules[inner]
                    rules[inner] = [(), (inner, once)]

                sequence.append(inner)
            else:
                sequence.append(part)

        rules[name].append(tuple(sequence))

    for block in re.findall(r"^```grammar\n(.*?)^```$", text, re.S | re.M):
        for rule in re.split(r"\n(?=\w+ = )", block.strip()):
            name, _, body = rule.partition(" = ")
            rules[name] = []
            add_choice(name, PARTS.findall(body))

    return {name: ways for name, ways in rules.items() if name not in KINDS}


def read_tokens(source):
    """Pairs of a kind and its text, with each line of assembly as one token."""
    block = ASSEMBLY.search(source)

    if not block:
        return read_plain_tokens(source)

    out = read_plain_tokens(source[:block.start("lines")])

    for line in block["lines"].split("\n"):
        if line.strip():
            out += [("line", line.strip()), ("NL", "\n")]

    return out + read_plain_tokens(source[block.start("foot") + 1:])


def read_plain_tokens(source):
    """A line end inside round or square brackets is no token."""
    out = []
    open_brackets = []
    at = 0

    while at < len(source):
        match = TOKENS.match(source, at)

        if not match:
            raise ValueError(f"no token at {source[at:at + 20]!r}")

        kind, text, at = match.lastgroup, match.group(), match.end()

        if kind == "space" or kind == "NL" and open_brackets and open_brackets[-1] in "([":
            continue

        if kind == "NL" and out and out[-1][0] == "NL":
            continue

        if text in ("(", "[", "{"):
            open_brackets.append(text)
        elif text in (")", "]", "}") and open_brackets:
            open_brackets.pop()

        out.append(("doc_tag" if kind == "doc" else kind, text))

    if out and out[-1][0] != "NL":
        out.append(("NL", "\n"))

    return out


def fits(part, token):
    kind, text = token

    if part[0] in "\"'":
        return text == part[1:-1]

    if part == "name":
        return kind == "name" and text not in KEYWORDS

    if part == "keyword":
        return kind == "name" and text in KEYWORDS

    return kind == part


def follows(rules, start, tokens):
    """Earley's recogniser. Gives how many tokens the rules can read, and whether that is all."""
    columns = [{} for _ in range(len(tokens) + 1)]
    columns[0] = {(start, way, 0, 0): None for way in rules[start]}
    farthest = 0

    for place in range(len(tokens) + 1):
        waiting = list(columns[place])
        empty = set()

        while waiting:
            name, way, dot, origin = waiting.pop()

            if dot == len(way):
                found = [
                    (other, body, at + 1, begin)
                    for other, body, at, begin in list(columns[origin])
                    if at < len(body) and body[at] == name
                ]

                if origin == place:
                    empty.add(name)
            elif way[dot] in rules:
                found = [(way[dot], other, 0, place) for other in rules[way[dot]]]

                if way[dot] in empty:
                    found.append((name, way, dot + 1, origin))
            else:
                if place < len(tokens) and fits(way[dot], tokens[place]):
                    columns[place + 1][(name, way, dot + 1, origin)] = None
                    farthest = place + 1

                continue

            for state in found:
                if state not in columns[place]:
                    columns[place][state] = None
                    waiting.append(state)

    is_whole = any(
        name == start and dot == len(way) and origin == 0
        for name, way, dot, origin in columns[-1]
    )

    return farthest, is_whole


def split_items(source):
    """The items of a file one by one, so a long file takes no longer than its parts."""
    items = []
    depth = 0
    lines = []
    is_doc = False

    for line in source.split("\n"):
        lines.append(line)
        is_doc ^= line.count('"""') == 1
        bare = re.sub(r'"(?:\\.|[^"\\])*"', "", line)

        if not is_doc:
            depth += sum(bare.count(sign) for sign in "([{") - sum(bare.count(s) for s in ")]}")

        if not line.strip() and depth == 0 and not is_doc:
            items.append("\n".join(lines))
            lines = []

    return [item for item in items + ["\n".join(lines)] if item.strip()]


def find_listings():
    """Each listing with its name and whether the build stops it for its form."""
    for path in sorted((ROOT / "guide").glob("*.md")):
        for match in re.finditer(r"^```ves([^\n]*)\n(.*?)^```$", path.read_text(), re.S | re.M):
            if match.group(2).strip():
                is_wrong = "stop=V0110" in match.group(1)
                yield path.name, match.group(2).rstrip("\n"), is_wrong

    for folder in ("programs", "cases", "bench"):
        for path in sorted((ROOT / folder).glob("**/*.ves")):
            says = path.name not in ("clamp.ves",) and "bench" not in str(path.parent.parent)

            if says or path.name == "six.ves":
                name = str(path.relative_to(ROOT))
                yield name, path.read_text().rstrip("\n"), name in REFUSED


REFUSED = {"cases/thruster/stop.ves"}
RULES = read_rules((ROOT / "guide" / "grammar.md").read_text())


def try_listing(listing):
    name, source, is_wrong = listing

    for item in split_items(source):
        tokens = read_tokens(item)
        count, is_whole = follows(RULES, "file", tokens)

        if not is_whole:
            if is_wrong:
                return ""

            read = " ".join(text for _, text in tokens[max(0, count - 8):count]).strip()
            rest = " ".join(text for _, text in tokens[count:count + 5]).strip()

            return f"{name}: read {read!r} and then met {rest!r}"

    return f"{name}: the rules take a listing that the build refuses" if is_wrong else ""


def main():
    listings = list(find_listings())

    with ProcessPoolExecutor(4) as pool:
        faults = [fault for fault in pool.map(try_listing, listings, chunksize=4) if fault]

    print("\n".join(faults))
    print(f"{len(listings)} listings, {len(faults)} that the grammar page does not read")
    sys.exit(bool(faults))


if __name__ == "__main__":
    main()
