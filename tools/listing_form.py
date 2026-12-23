"""The rules for the form of a listing, checked line by line."""

import pathlib
import re
import sys

from guide_listings import read_stop

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from builder.ves_tokens import KEYWORDS, split_tokens  # noqa: E402

BRACKETS = {")": "(", "]": "[", "}": "{"}
ERROR_CODES = set(re.findall(r"^(V\d+)", (ROOT / "guide" / "errors.txt").read_text(), re.M))
FOREIGN_WORDS = re.compile(r"\b(?:let|fn|while|else|struct|enum|null|return)\b")


def find_doc_lines(lines):
    """The numbers of the lines that belong to a text in triple quotes."""
    doc_numbers = set()
    is_doc = False

    for number, line in enumerate(lines, 1):
        if is_doc:
            doc_numbers.add(number)
            is_doc = line.strip() != '"""'
        elif line.rstrip().endswith('"""'):
            doc_numbers.add(number)
            is_doc = True

    return doc_numbers


def find_token_faults(line, open_brackets):
    """Follows the brackets over all lines, so the caller keeps the list of open ones."""

    for kind, token in split_tokens(line):
        if kind == "bad":
            yield f"holds {token!r}"

        if kind != "op":
            continue

        if token in "([{":
            open_brackets.append(token)

        if token in BRACKETS:
            if not open_brackets or open_brackets.pop() != BRACKETS[token]:
                yield f"closes {token} out of order"


def find_word_faults(line):
    if '"' not in line:
        for word in FOREIGN_WORDS.findall(line):
            yield f"uses {word}"

    if re.match(r"\s*if\b", line):
        yield "starts with if"

    if re.search(r";\s*$", line):
        yield "ends with a semicolon"


def find_indent_faults(line):
    indent = len(line) - len(line.lstrip())

    if indent % 4:
        yield f"is indented by {indent}"


def find_name_faults(line):
    type_initial = re.match(r"\s*(?:type|reactor|module) (\w)", line)

    if type_initial and not type_initial.group(1).isupper():
        yield "names a type in small letters"

    field = re.match(r"\s*(\w+): ", line)

    if field and field.group(1) in KEYWORDS - {"input", "output"}:
        yield f"uses the keyword {field.group(1)} as a name"


def find_stop_faults(options, line_count):
    stop = read_stop(options)

    if not stop:
        return

    code, stop_line = stop

    if code not in ERROR_CODES:
        yield f"{code} is not in errors.txt"

    if stop_line > line_count:
        yield f"stops on line {stop_line} of {line_count}"


def find_form_faults(source, options):
    lines = source.split("\n")
    doc_numbers = find_doc_lines(lines)
    open_brackets = []
    faults = []

    for number, line in enumerate(lines, 1):
        line_faults = []

        if len(line) > 100:
            line_faults.append(f"has {len(line)} columns")

        if number not in doc_numbers:
            line_faults += find_token_faults(line, open_brackets)
            line_faults += find_word_faults(line)
            line_faults += find_indent_faults(line)
            line_faults += find_name_faults(line)

        faults += [f"line {number} {fault}" for fault in line_faults]

    if open_brackets:
        faults.append(f"leaves {''.join(open_brackets)} open")

    return faults + list(find_stop_faults(options, len(lines)))
