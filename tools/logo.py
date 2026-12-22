#!/usr/bin/env python3
"""Writes the marks of Ves into logo/ from the capital V of Geist Serif."""

import math
import pathlib

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONT = TTFont(ROOT / "fonts" / "GeistSerifVF.woff2")
GLYPHS = FONT.getGlyphSet()
CODES = FONT.getBestCmap()
INK, GOLD, GROUND = "#f2f5f0", "#ffc64a", "#0c2a2e"
KERN_VE = -100


def outline(letter):
    pen = SVGPathPen(GLYPHS)
    glyph = GLYPHS[CODES[ord(letter)]]
    glyph.draw(pen)
    return pen.getCommands(), glyph.width


def num(x):
    return f"{x:.2f}".rstrip("0").rstrip(".")


def at(radius, degrees):
    a = math.radians(degrees)
    return radius * math.sin(a), -radius * math.cos(a)


class Mark:
    """Draws in font units with y down and the foot of the V at the origin."""

    def __init__(self, ink=INK, gold=GOLD, ground=GROUND):
        self.ink, self.gold, self.ground = ink, gold, ground

    def letter(self, letter="V", x=-342):
        shape = outline(letter)[0]
        return f'<path transform="matrix(1 0 0 -1 {x} -12)" d="{shape}" fill="{self.ink}"/>'

    def stroke(self, d, width, colour):
        colour = colour or self.ink
        return f'<path d="{d}" stroke="{colour}" stroke-width="{num(width)}" fill="none"/>'

    def line(self, a, b, width, colour=None):
        return self.stroke(f"M{num(a[0])} {num(a[1])}L{num(b[0])} {num(b[1])}", width, colour)

    def arc(self, r, a0, a1, width, colour=None):
        p, q = at(r, a0), at(r, a1)
        d = f"M{num(p[0])} {num(p[1])}A{num(r)} {num(r)} 0 0 1 {num(q[0])} {num(q[1])}"
        return self.stroke(d, width, colour)

    def disc(self, r, a, size, colour=None):
        x, y = at(r, a)
        fill = colour or self.gold
        return f'<circle cx="{num(x)}" cy="{num(y)}" r="{num(size)}" fill="{fill}"/>'

    def full(self, value=6.2):
        limb, half = 900, 40
        out = [self.arc(r, -17.6, 17.6, 9) for r in (560, 430, 300)]
        out.append(self.letter())
        out.append(self.line((-210, -624), (8, -42), 15, self.ground))
        out.append(self.arc(limb, -half, half, 11))
        out.append(self.arc(limb + 30, -half, half, 6))
        out.append(self.arc(limb - 9, -20.7, 20.7, 34))
        for i in range(65):
            a = -half + i * 1.25
            top = limb - (26 if abs(a) <= 21 else 0)
            foot = limb - (104 if i % 8 == 0 else 78 if i % 4 == 0 else 58)
            out.append(self.line(at(top, a), at(foot, a), 10 if i % 8 == 0 else 6))
        for end in (-half, half):
            out.append(self.line(at(limb + 33, end), at(limb - 104, end), 12))
        out.append(self.line(at(130, value), at(limb + 62, value), 17, self.gold))
        corners = (560, -5), (560, 5), (634, 4.4), (634, -4.4)
        p = ["{} {}".format(*map(num, at(r, value + a))) for r, a in corners]
        plate = f"M{p[0]}A560 560 0 0 1 {p[1]}L{p[2]}A634 634 0 0 0 {p[3]}Z"
        fill = f'fill="{self.ground}" stroke="{self.gold}" stroke-width="9"'
        out.append(f'<path d="{plate}" {fill}/>')
        for i in range(-3, 4):
            a = value + i * 1.15
            out.append(self.line(at(634, a), at(598 if i else 575, a), 6, self.gold))
        out.append(self.disc(limb + 118, value, 56))
        return "".join(out)

    def small(self, value=9):
        gap = self.disc(880, value, 128, self.ground)
        return self.letter() + self.arc(880, -31, 31, 50) + gap + self.disc(880, value, 84)

    def tiny(self, value=8):
        gap = self.disc(860, value, 175, self.ground)
        return self.letter() + self.arc(860, -28, 28, 78) + gap + self.disc(860, value, 122)

    def word(self):
        x = outline("V")[1] + KERN_VE - 342
        s = x + outline("e")[1]
        return self.small() + self.letter("e", x) + self.letter("s", s), s + outline("s")[1]


def write(name, inner, box, back=""):
    view = " ".join(num(b) for b in box)
    text = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}">{back}{inner}</svg>\n'
    (ROOT / "logo" / name).write_text(text)


def main():
    mark = Mark()
    write("ves-mark.svg", mark.full(), (-640, -1100, 1280, 1130))
    write("ves-mark-small.svg", mark.small(), (-500, -990, 1000, 1010))
    word, right = mark.word()
    write("ves-word.svg", word, (-470, -1000, right + 490, 1030))
    dark = Mark("#0c2a2e", "#a86a00", "#eef2ea")
    write("ves-mark-dark.svg", dark.full(), (-640, -1100, 1280, 1130))
    back = f'<rect x="-700" y="-1150" width="1400" height="1400" rx="0" fill="{GROUND}"/>'
    write("favicon.svg", mark.tiny(), (-700, -1150, 1400, 1400), back)


if __name__ == "__main__":
    main()
