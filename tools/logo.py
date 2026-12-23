#!/usr/bin/env python3
"""Writes the word, the seal and the favicon of Ves into web/logo/, all from Geist Serif."""

import math
import pathlib

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONT = TTFont(ROOT / "web" / "fonts" / "GeistSerifVF.woff2")
GLYPHS = FONT.getGlyphSet()
CODES = FONT.getBestCmap()
INK, GROUND = "#f4f5f2", "#07080a"
KERN_VE = -100
ROUND_BOX = (-500, -500, 1000, 1000)

SEAL_TEXT = "THE LANGUAGE FOR EMBEDDED SYSTEMS"
TEXT_RADIUS = 351
LETTER_SCALE = 0.112
LETTER_SPACING = 17
WORD_SPACE = 420
FOOT_GAP = 0.4  # radians
STAR_DROP = 42

STAR_POINTS = (
    (0, -25), (6, -6), (25, 0), (6, 6),
    (0, 25), (-6, 6), (-25, 0), (-6, -6),
)


def read_outline(letter):
    pen = SVGPathPen(GLYPHS)
    glyph = GLYPHS[CODES[ord(letter)]]
    glyph.draw(pen)

    return pen.getCommands(), glyph.width


def format_number(value):
    return f"{value:.2f}".rstrip("0").rstrip(".")


def draw_ring(radius, width, ink):
    return f'<circle r="{radius}" fill="none" stroke="{ink}" stroke-width="{width}"/>'


def draw_centred_v(scale, ink):
    """A capital V with the middle of its shape at the origin."""
    shape, _ = read_outline("V")
    left = format_number(-341 * scale)
    bottom = format_number(349 * scale)
    place = f"matrix({scale} 0 0 -{scale} {left} {bottom})"

    return f'<path transform="{place}" d="{shape}" fill="{ink}"/>'


def measure_seal_letter(letter):
    if letter == " ":
        return WORD_SPACE * LETTER_SCALE

    _, width = read_outline(letter)

    return width * LETTER_SCALE + LETTER_SPACING


def draw_seal_letter(letter, width, angle, ink):
    """One letter with its foot on the circle, turned by an angle in radians from the top."""
    shape, _ = read_outline(letter)
    left = format_number(-(width - LETTER_SPACING) / 2)
    degrees = format_number(math.degrees(angle))

    return (
        f'<g transform="rotate({degrees}) translate({left} {-TEXT_RADIUS})">'
        f'<path transform="scale({LETTER_SCALE} -{LETTER_SCALE})" d="{shape}" fill="{ink}"/></g>'
    )


def draw_seal_text(ink):
    """The text on a circle, centred on the top."""
    widths = [measure_seal_letter(letter) for letter in SEAL_TEXT]
    text_angle = 2 * math.pi - FOOT_GAP
    stretch = text_angle * TEXT_RADIUS / sum(widths)
    start_angle = -text_angle / 2
    drawing = ""

    for letter, width in zip(SEAL_TEXT, widths):
        letter_angle = width * stretch / TEXT_RADIUS

        if letter != " ":
            drawing += draw_seal_letter(letter, width, start_angle + letter_angle / 2, ink)

        start_angle += letter_angle

    return drawing


def draw_star(ink):
    height = TEXT_RADIUS + STAR_DROP
    outline = "M" + "L".join(f"{across} {height + down}" for across, down in STAR_POINTS) + "Z"

    return f'<path d="{outline}" fill="{ink}"/>'


def draw_seal(ink):
    rings = draw_ring(488, 14, ink) + draw_ring(462, 4, ink) + draw_ring(318, 7, ink)

    return rings + draw_seal_text(ink) + draw_star(ink) + draw_centred_v(0.6, ink)


def draw_favicon():
    ground = f'<circle r="500" fill="{GROUND}"/>'

    return ground + draw_ring(468, 44, INK) + draw_centred_v(0.92, INK)


def draw_word(ink):
    """The word Ves and its width in font units."""
    drawing = ""
    right = 0

    for letter in "Ves":
        shape, width = read_outline(letter)
        drawing += f'<path transform="matrix(1 0 0 -1 {right} 0)" d="{shape}" fill="{ink}"/>'
        right += width + (KERN_VE if letter == "V" else 0)

    return drawing, right


def write_svg(name, drawing, box):
    view = " ".join(format_number(edge) for edge in box)
    text = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}">{drawing}</svg>\n'
    (ROOT / "web" / "logo" / name).write_text(text)


def main():
    word, right = draw_word(INK)
    write_svg("ves-word.svg", word, (17, -712, right - 17, 726))

    write_svg("ves-seal.svg", draw_seal(INK), ROUND_BOX)
    write_svg("ves-seal-dark.svg", draw_seal(GROUND), ROUND_BOX)
    write_svg("favicon.svg", draw_favicon(), ROUND_BOX)


if __name__ == "__main__":
    main()
