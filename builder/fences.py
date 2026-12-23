"""The fences in the text of a chapter, and the figures that take their place."""

import re

from builder.cases import make_case
from builder.listings import make_listing
from builder.paths import ROOT
from builder.practice import make_question
from builder.programs import read_program
from builder.verdicts import find_verdict
from builder.words import read_options

FENCE = re.compile(r"^```(\S+[^\n]*)\n(.*?)^```$", re.S | re.M)
PLACE = re.compile(r"<p>HELD(\d+)HELD</p>")


def make_fence_listing(language, options, source):
    """The options `run` and `file` name a program whose output or text the listing shows."""
    if "run" in options:
        output = (ROOT / "programs" / options["run"] / "output.txt").read_text()

        return make_listing(language, output, options, {}, "../")

    if "file" in options:
        verdict = find_verdict(read_program(options["file"]))
        excerpt = read_program(options["file"], options.get("lines"))

        return make_listing(language, excerpt, options, verdict, "../")

    return make_listing(language, source, options, find_verdict(source), "../")


def make_figure(language, words, source, question):
    if language == "answer":
        return make_question(question, find_verdict(question), source.strip())

    if language == "case":
        return make_case(words)

    return make_fence_listing(language, read_options(words), source)


def take_fences(text):
    """Gives the text with a place for each fence, and the figures that go there.
    A fence with the word `ask` is the question for the next fence `answer`."""
    first, *pieces = FENCE.split(text)
    texts = [first]
    figures = []
    question = ""

    for heading, source, following in zip(pieces[::3], pieces[1::3], pieces[2::3]):
        language, _, words = heading.partition(" ")

        if "ask" in words.split():
            question = source
        else:
            texts.append(f"\n\nHELD{len(figures)}HELD\n\n")
            figures.append(make_figure(language, words, source, question))

        texts.append(following)

    return "".join(texts), figures


def put_figures(body, figures):
    return PLACE.sub(lambda place: figures[int(place.group(1))], body)
