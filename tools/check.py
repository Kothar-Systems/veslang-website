#!/usr/bin/env python3
"""python3 tools/check.py [DOCS...] compares each listing and grammar rule with the documents."""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from builder.highlight import KEYWORDS, tokens  # noqa: E402

PAIRS = {")": "(", "]": "[", "}": "{"}
CODES = set(re.findall(r"^(V\d+)", (ROOT / "guide" / "errors.txt").read_text(), re.M))


def listings():
    for path in sorted((ROOT / "guide").glob("*.md")):
        for match in re.finditer(r"^```ves([^\n]*)\n(.*?)^```$", path.read_text(), re.S | re.M):
            if match.group(2).strip():
                yield path.name, match.group(1), match.group(2).rstrip("\n")

    pages = "".join(page.read_text() for page in (ROOT / "pages").glob("*.html"))

    for path in sorted((ROOT / "programs").glob("**/*.ves")):
        stop = re.search(rf"\{{\{{ves {path.name}[^}}]*(stop=\S+?)\}}", pages)
        yield path.name, " " + stop.group(1) if stop else "", path.read_text().rstrip("\n")


def faults(source, options):
    out = []
    lines = source.split("\n")
    depth = []
    doc = False

    for number, line in enumerate(lines, 1):
        if len(line) > 100:
            out.append(f"line {number} has {len(line)} columns")

        if line.strip() == '"""' and doc:
            doc = False
            continue

        if doc:
            continue

        if line.rstrip().endswith('"""'):
            doc = True
            continue

        for kind, token in tokens(line):
            if kind == "bad":
                out.append(f"line {number} holds {token!r}")

            if token in "([{" and kind == "op":
                depth.append(token)

            if token in PAIRS and kind == "op":
                if not depth or depth.pop() != PAIRS[token]:
                    out.append(f"line {number} closes {token} out of order")

        for word in re.findall(r"\b(?:let|fn|while|else|struct|enum|null|return)\b", line):
            if '"' not in line:
                out.append(f"line {number} uses {word}")

        if re.match(r"\s*if\b", line):
            out.append(f"line {number} starts with if")

        if re.search(r";\s*$", line):
            out.append(f"line {number} ends with a semicolon")

        if (len(line) - len(line.lstrip())) % 4:
            out.append(f"line {number} is indented by {len(line) - len(line.lstrip())}")

        name = re.match(r"\s*(?:type|reactor|module) (\w)", line)

        if name and not name.group(1).isupper():
            out.append(f"line {number} names a type in small letters")

        field = re.match(r"\s*(\w+): ", line)

        if field and field.group(1) in KEYWORDS - {"input", "output"}:
            out.append(f"line {number} uses the keyword {field.group(1)} as a name")

    if depth:
        out.append(f"leaves {''.join(depth)} open")

    stop = re.search(r"stop=(V\d+):(\d+)", options)

    if stop:
        if stop.group(1) not in CODES:
            out.append(f"{stop.group(1)} is not in errors.txt")

        if int(stop.group(2)) > len(lines):
            out.append(f"stops on line {stop.group(2)} of {len(lines)}")

    return out


def rules(text):
    """Gives each grammar rule by its name, with the spaces evened out and no note behind it."""
    found = {}

    for block in re.findall(r"^```[a-z]*\n(.*?)^```$", text, re.S | re.M):
        name = None

        for line in block.split("\n"):
            head = re.match(r"(\w+) = ", line)

            if head:
                name = head.group(1)
                found.setdefault(name, re.split(r"(?<=\S) {4,}", line)[0])
            elif name and line.startswith("  "):
                found[name] += " " + line.strip()
            else:
                name = None

    return {name: " ".join(rule.split()) for name, rule in found.items()}


# Rules that the reference leaves open or states in words. tools/grammar.py reads code by them.
FILLED_IN = {"call", "core_type", "expr", "fname", "pattern", "record_value", "statement"}


def grammar_faults(docs):
    """Compares the rules of the grammar page, and the rules they name, with the reference."""
    said = rules(docs)
    page = rules((ROOT / "guide" / "grammar.md").read_text())
    out = [
        f"{name} differs" for name, rule in page.items()
        if name in said and name not in FILLED_IN and said[name] != rule
    ]
    bare = " ".join(re.sub(r'"[^"]*"', "", rule) for rule in page.values())
    named = set(re.findall(r"\w+", bare))

    return out + [f"{name} is missing" for name in sorted(named & set(said) - set(page))]


def cases_of(docs):
    """The programs of the documents, each with the sentence behind it that says what happens."""
    cases = {}

    for match in re.finditer(r"```\n(.*?)\n```\n\n([^\n]*)", docs, re.S):
        cases[match.group(1)] = cases.get(match.group(1), "") + match.group(2)

    return cases


def compare(name, options, source, said):
    """Prints how a listing stands to the documents, and gives whether they refuse it."""
    stop = re.search(r"stop=(V\d+):(\d+)", options)

    if stop and said:
        want = f"stops with {stop.group(1)} at line {stop.group(2)}"
        print(f"{name}: {stop.group(1)} " + ("agrees" if want in said else f"BUT {said}"))
    elif stop:
        print(f"{name}: {stop.group(1)} is not a test of its own")
    elif "stops with" in said and "It builds" not in said:
        print(f"{name}: the documents refuse this listing: {said}")

        return True

    return False


def tell_own_lines(name, source, known):
    own = [text_line.strip() for text_line in source.split("\n") if text_line.strip()]
    own = [text_line for text_line in own if text_line not in known]

    if own:
        print(f"{name}: {len(own)} lines of its own, first {own[0][:70]!r}")


def missing_codes(docs):
    return sorted(set(re.findall(r"^- (V\d{4}) ", docs, re.M)) - CODES)


def main():
    docs = "\n".join(pathlib.Path(document).read_text() for document in sys.argv[1:])
    known = {text_line.strip() for text_line in docs.split("\n")}
    cases = cases_of(docs)
    found, count = [], 0

    for name, options, source in listings():
        count += 1
        found += [f"{name}: {fault}" for fault in faults(source, options)]

        if docs:
            is_refused = compare(name, options, source, cases.get(source, ""))
            found += [f"{name}: refused by the documents"] if is_refused else []
            tell_own_lines(name, source, known)

    if docs:
        found += [f"errors.txt: {code} is missing" for code in missing_codes(docs)]
        found += [f"grammar.md: {fault}" for fault in grammar_faults(docs)]

    for fault in found:
        print(fault)

    print(f"{count} listings, {len(found)} faults")
    sys.exit(bool(found))


if __name__ == "__main__":
    main()
