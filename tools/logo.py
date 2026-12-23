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
LINE = "THE LANGUAGE FOR EMBEDDED SYSTEMS"


def outline(letter):
    pen = SVGPathPen(GLYPHS)
    glyph = GLYPHS[CODES[ord(letter)]]
    glyph.draw(pen)

    return pen.getCommands(), glyph.width


def num(value):
    return f"{value:.2f}".rstrip("0").rstrip(".")


def ring(radius, width, ink):
    return f'<circle r="{radius}" fill="none" stroke="{ink}" stroke-width="{width}"/>'


def letter_v(scale, ink):
    """A capital V with the middle of its shape at the origin."""
    shape = outline("V")[0]
    left, bottom = num(-341 * scale), num(349 * scale)

    place = f"matrix({scale} 0 0 -{scale} {left} {bottom})"

    return f'<path transform="{place}" d="{shape}" fill="{ink}"/>'


def around(text, radius, size, space, gap, ink):
    """The text on a circle, centred on the top, with a star in the gap at the foot."""
    widths = [420 * size if letter == " " else outline(letter)[1] * size + space for letter in text]
    turn = 2 * math.pi - gap
    grow = turn * radius / sum(widths)
    out, at = "", -turn / 2

    for letter, width in zip(text, widths):
        step = width * grow / radius

        if letter != " ":
            half = num(-(width - space) / 2)
            angle = num(math.degrees(at + step / 2))
            shape = outline(letter)[0]
            out += (
                f'<g transform="rotate({angle}) translate({half} {-radius})">'
                f'<path transform="scale({size} -{size})" d="{shape}" fill="{ink}"/></g>'
            )

        at += step

    height, long_axis, short_axis = radius + 42, 25, 6
    points = (
        (0, -long_axis), (short_axis, -short_axis), (long_axis, 0), (short_axis, short_axis),
        (0, long_axis), (-short_axis, short_axis), (-long_axis, 0), (-short_axis, -short_axis),
    )
    star = "M" + "L".join(f"{across} {height + down}" for across, down in points) + "Z"

    return out + f'<path d="{star}" fill="{ink}"/>'


def seal(ink):
    return (
        ring(488, 14, ink) + ring(462, 4, ink) + ring(318, 7, ink)
        + around(LINE, 351, 0.112, 17, 0.4, ink) + letter_v(0.6, ink)
    )


def word(ink):
    out, pen = "", 0

    for name in "Ves":
        shape, width = outline(name)
        out += f'<path transform="matrix(1 0 0 -1 {pen} 0)" d="{shape}" fill="{ink}"/>'
        pen += width + (KERN_VE if name == "V" else 0)

    return out, pen


def write(name, inner, box):
    view = " ".join(num(edge) for edge in box)
    text = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}">{inner}</svg>\n'
    (ROOT / "web" / "logo" / name).write_text(text)


def main():
    letters, right = word(INK)
    write("ves-word.svg", letters, (17, -712, right - 17, 726))
    write("ves-seal.svg", seal(INK), (-500, -500, 1000, 1000))
    write("ves-seal-dark.svg", seal(GROUND), (-500, -500, 1000, 1000))
    back = f'<circle r="500" fill="{GROUND}"/>'
    write("favicon.svg", back + ring(468, 44, INK) + letter_v(0.92, INK), (-500, -500, 1000, 1000))


if __name__ == "__main__":
    main()
