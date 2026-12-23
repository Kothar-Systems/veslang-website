"""Says whether a listing builds or stops as the guide says, alone or behind earlier ones."""

import re

from ves_projects import BOARD_BUILD, LINUX_BUILD, build_listings, choose_file

DECLARATION = re.compile(r"^(?:type |module |reactor )?([A-Za-z_][\w:]*)(?=[(:<\s])", re.M)
NOTE_LINE = re.compile(r"at [\w/.]+:\d+$|\d+ functions of")
OPENING_WORDS = ("use", "check", "type", "module", "reactor")


def count_lines_above(sources):
    """How many lines of the last listing's file come from the listings before it."""
    file = choose_file(sources[-1])
    texts = [source for source in sources[:-1] if choose_file(source) == file]

    return sum(len(text.split("\n")) + 1 for text in texts)


def drop_source_lines(lines):
    """Leaves out the place and the source line below it, and keeps the code below a help line."""
    kept_lines = []

    for line in lines:
        is_code = line.startswith(" ")
        follows_help = kept_lines and kept_lines[-1].startswith(("help:", " "))

        if NOTE_LINE.match(line) or is_code and not follows_help:
            continue

        kept_lines.append(line)

    return kept_lines


def read_message(output, code, lines_above):
    """The message with this code, without source lines, counted from the listing's top."""
    message = output[output.index(f"error[{code}]"):].split("\nerror[")[0]
    lines = drop_source_lines([line for line in message.split("\n") if line.strip()])

    def count_from_listing(match):
        number = int(match.group(1))

        return f"on line {number - lines_above}" if number > lines_above else match.group()

    return [re.sub(r"on line (\d+)(?! of)", count_from_listing, line) for line in lines]


def is_expected_stop(errors, stop, file, lines_above):
    """Whether the build stops at this place, and for no other reason."""
    stop_code, stop_line = stop
    place = (stop_code, f"src/{file}", str(stop_line + lines_above))
    places = [(code, error_file, line) for code, _, error_file, line in errors]

    return place in places and all(code == stop_code for code, _, _, _ in errors)


def try_build(sources, stop, settings):
    """Builds the last listing with those before it, and gives a verdict and the message."""
    file = choose_file(sources[-1])
    lines_above = count_lines_above(sources)
    message = ""

    for project in (LINUX_BUILD, BOARD_BUILD):
        build = project.replace("proof = Errors", settings)
        code, errors, output = build_listings(sources, build)

        if stop and is_expected_stop(errors, stop, file, lines_above):
            return "stops", read_message(output, stop[0], lines_above)

        if code == 0 and not stop:
            return "builds", ""

        if code == 0:
            message = "it builds"

        if errors and (not message or project == BOARD_BUILD):
            message = "{} {} ({}:{})".format(*errors[0])

    return "", message


def find_name(source, users):
    """The first name a listing declares that one of the users mentions."""
    names = [
        name.rstrip(":") for name in DECLARATION.findall(source) if name not in OPENING_WORDS
    ]

    used_names = [
        name for name in names if any(re.search(rf"\b{name}\b", user) for user in users)
    ]

    return (used_names or names)[0]


def drop_unneeded(source, above, stop, settings):
    """The earlier listings that this one cannot do without."""
    needed = list(above)

    for candidate in above:
        fewer = [text for text in needed if text != candidate]
        verdict, _ = try_build([*fewer, source], stop, settings)

        if verdict:
            needed = fewer

    return needed


def judge_listing(source, above, stop, settings):
    """Gives builds, stops, gap or not yet, the message, and the names of the listings it needs."""
    verdict, message = try_build([source], stop, settings)

    if verdict:
        return verdict, message, []

    verdict, later_message = try_build([*above, source], stop, settings)

    if not verdict:
        message = later_message or message

        return "gap" if message == "it builds" else "not yet", message, []

    needed = drop_unneeded(source, above, stop, settings)
    _, message = try_build([*needed, source], stop, settings)
    names = [
        find_name(text, [source, *needed[place + 1:]]) for place, text in enumerate(needed)
    ]

    return verdict, message, names
