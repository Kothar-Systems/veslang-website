#!/usr/bin/env python3
"""Draws img/surface-*.webp: a cratered surface from low orbit under a graduated horizon.

usage: surface.py SEED OUT.png
"""

import sys

import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 4096
KM = 400.0 / SIZE
WIDTH, HEIGHT, OVER = 3840, 1560, 2
LENS_WIDTH = 2880
BODY, ALTITUDE = 620.0, 46.0
HORIZON = 0.185
SUN_AZIMUTH = np.radians(6.2 * 1.9)
SUN_HEIGHT = np.radians(13.0)
STOPS = [0, 0.16, 0.5, 0.82, 1]
COOL = ("#061a1d", "#113338", "#4b7f7b", "#b9d2c4", "#f1f5ea")
WARM = ("#061a1d", "#17383a", "#6f8a72", "#dfcf9c", "#fff3cf")
SKY, INK, GOLD = "#0c2a2e", "#f2f5f0", "#ffc64a"


def fractal(rng, slope, lowest):
    k = np.fft.fftfreq(SIZE) * SIZE
    kx, ky = np.meshgrid(k, k[: SIZE // 2 + 1], indexing="ij")
    radius = np.hypot(kx, ky)
    radius[0, 0] = 1
    size = radius ** (-slope / 2)
    size[radius < lowest] = 0
    size[0, 0] = 0
    phase = rng.normal(size=size.shape) + 1j * rng.normal(size=size.shape)
    out = np.fft.irfft2(size * phase, s=(SIZE, SIZE))
    return out / out.std()


def crater(ground, width, x, y, fresh):
    radius = width / 2 / KM
    reach = int(radius * 2.6) + 2
    ys, xs = np.mgrid[-reach:reach + 1, -reach:reach + 1]
    d = np.hypot(xs - (x - int(x)), ys - (y - int(y))) / radius
    turn = np.arctan2(ys, xs)
    d = d * (1 + 0.05 * np.sin(3 * turn + x) + 0.03 * np.sin(7 * turn + y))
    small = width < 9
    depth = (0.19 * width if small else 1.05 * width**0.32) * fresh
    rim = 0.24 * depth
    bowl = -depth + (depth + rim) * np.clip(d, 0, 1) ** (2.2 if small else 4.2)
    if width > 16:
        bowl += 0.35 * depth * np.exp(-((d / 0.13) ** 2))
    apron = rim * np.clip(d, 1, None) ** -3.4 * np.clip((2.6 - d) / 0.8, 0, 1)
    rows = np.arange(int(y) - reach, int(y) + reach + 1) % SIZE
    columns = np.arange(int(x) - reach, int(x) + reach + 1) % SIZE
    place = np.ix_(rows, columns)
    patch = ground[place]
    if width > 3:
        worn = np.clip((1.15 - d) / 0.25, 0, 1) * 0.86
        level = np.average(patch, weights=np.clip(1.4 - d, 0, None) + 1e-9)
        patch = patch * (1 - worn) + level * worn
    ground[place] = patch + np.where(d < 1, bowl, apron)


def terrain(seed, count=90000):
    rng = np.random.default_rng(seed)
    ground = 0.50 * fractal(rng, 3.6, 3) + 0.013 * fractal(rng, 2.5, 30)
    widths = 0.34 * rng.random(count) ** (-1 / 1.92)
    widths = np.where(widths > 46, rng.uniform(4, 30, count), widths)
    widths = np.sort(widths)[::-1]
    order = np.argsort(-widths + rng.normal(size=count) * 0.6 * widths)
    for i in order:
        x = rng.random() * SIZE
        y = rng.random() * SIZE
        crater(ground, widths[i], x, y, rng.uniform(0.22, 1.0))
    return ground.astype(np.float32)


def lit(ground):
    """Gives the light on each point, with the shadows that the ground casts."""
    wide = np.pad(ground, 1, mode="wrap")
    gy, gx = (g[1:-1, 1:-1] for g in np.gradient(wide, KM))
    sun = (
        np.sin(SUN_AZIMUTH) * np.cos(SUN_HEIGHT),
        np.cos(SUN_AZIMUTH) * np.cos(SUN_HEIGHT),
        np.sin(SUN_HEIGHT),
    )
    facing = -gx * sun[0] - gy * sun[1] + sun[2]
    direct = np.clip(facing / np.sqrt(1 + gx * gx + gy * gy), 0, None)
    lean = sun[0] / sun[1]
    rise = np.tan(SUN_HEIGHT) * np.hypot(lean, 1.0) * KM
    highest = np.full_like(ground, -9e9)
    for step in list(range(1, 24)) + list(range(24, 160, 3)):
        shifted = np.roll(ground, (-step, -int(round(step * lean))), (0, 1))
        np.maximum(highest, shifted - step * rise, out=highest)
    direct = direct * np.clip(1 - (highest - ground) / 0.05, 0, 1)
    thrown = np.clip(ndimage.gaussian_filter(direct, 14, mode="wrap") * 2.2, 0, 1)
    broad = ndimage.gaussian_filter(ground, 60, mode="wrap") - ground.mean()
    tone = 0.8 + 0.2 * np.clip(broad / ground.std() * 0.6, -1, 1)
    return ((direct + 0.035 + 0.05 * thrown) * tone).astype(np.float32)


def halves(light, count=7):
    out = [light]
    while len(out) < count:
        out.append(ndimage.gaussian_filter(out[-1], 1.1, mode="wrap")[::2, ::2])
    return out


def sample(field, rows, columns):
    where = [rows % field.shape[0], columns % field.shape[1]]
    return ndimage.map_coordinates(field, where, order=1, mode="grid-wrap")


def look(ground, levels):
    """Gives light, sky, height over the limb and azimuth for each pixel."""
    wide, high = WIDTH * OVER, HEIGHT * OVER
    focal = LENS_WIDTH * OVER / 2 / np.tan(np.radians(29))
    eye = BODY + ALTITUDE
    pitch = -np.arccos(BODY / eye) + np.arctan((HORIZON * high - high / 2) / focal)
    cos, sin = np.cos(pitch), np.sin(pitch)
    light = np.zeros((high, wide), np.float32)
    sky = np.zeros((high, wide), bool)
    limb = np.zeros((high, wide), np.float32)
    azimuth = np.zeros((high, wide), np.float32)
    across = (np.arange(wide) - wide / 2 + 0.5) / focal
    for top in range(0, high, 128):
        rows = np.arange(top, min(high, top + 128))
        x, v = np.meshgrid(across, -(rows - high / 2 + 0.5) / focal)
        ray = np.stack([x, cos - v * sin, sin + v * cos])
        ray /= np.sqrt((ray**2).sum(0))
        b = eye * ray[2]
        radius = np.full(x.shape, BODY)
        for turn in range(5):
            inside = b * b - (eye**2 - radius**2)
            hit = inside > 0
            far = -b - np.sqrt(np.where(hit, inside, 0))
            px, py, pz = ray[0] * far, ray[1] * far, eye + ray[2] * far
            u = np.arctan2(px, pz) * BODY / KM + 900
            w = np.arctan2(py, np.hypot(px, pz)) * BODY / KM + 300
            if turn < 4:
                lift = np.where(hit, sample(ground, w, u), 0) * 0.92
                radius = BODY + lift * np.clip(90 / np.clip(far, 1, None), 0.25, 1)
        limb[rows] = np.where(~hit, np.sqrt(np.clip(eye**2 - b * b, 0, None)) - BODY, 0)
        sky[rows] = ~hit
        azimuth[rows] = np.degrees(np.arctan2(ray[0], ray[1]))
        graze = np.abs((px * ray[0] + py * ray[1] + pz * ray[2]) / BODY)
        print_size = far / focal / KM / np.sqrt(np.clip(graze, 0.02, 1))
        level = np.log2(np.clip(print_size, 1, None))
        level = np.clip(level, 0, len(levels) - 1.001)
        whole = level.astype(int)
        part = level - whole
        value = np.zeros(x.shape, np.float32)
        for k, field in enumerate(levels):
            for chosen, weight in ((whole == k, 1 - part), (whole == k - 1, part)):
                m = chosen & hit
                if m.any():
                    q = 2.0**k
                    got = sample(field, (w[m] + 0.5) / q - 0.5, (u[m] + 0.5) / q - 0.5)
                    value[m] += (weight[m] * got).astype(np.float32)
        light[rows] = value
    return light, sky, limb, azimuth


def colour(text):
    c = np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def plain(text):
    return [int(text[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def paint(light, sky, limb, azimuth):
    sun = np.degrees(SUN_AZIMUTH)
    tone = np.clip(light / 0.62, 0, 1) ** 0.74
    warmth = np.exp(-(((azimuth - sun) / 26.0) ** 2)) * 0.75
    out = np.zeros(light.shape + (3,), np.float32)
    for channel in range(3):
        cool = np.interp(tone, STOPS, [plain(c)[channel] for c in COOL])
        warm = np.interp(tone, STOPS, [plain(c)[channel] for c in WARM])
        mixed = cool + (warm - cool) * warmth
        low = mixed / 12.92
        out[..., channel] = np.where(mixed <= 0.04045, low, ((mixed + 0.055) / 1.055) ** 2.4)
    out[sky] = colour(SKY)
    ink = colour(INK)
    turn = azimuth - sun
    near = sky & (np.abs(turn) < 88)
    marks = [(10, 6.6, 0.045, 0.95), (5, 5.0, 0.034, 0.85), (1, 3.7, 0.026, 0.7)]
    for step, top, half, strength in marks:
        off = np.abs(turn - np.round(turn / step) * step)
        m = near & (limb > 2.2) & (limb < top) & (off < half)
        out[m] = out[m] * (1 - strength) + ink * strength
    m = near & (limb > 2.0) & (limb < 2.2)
    out[m] = out[m] * 0.1 + ink * 0.9
    line = int(HORIZON * light.shape[0]) - 60
    column = int(np.argmin(np.abs(azimuth[line] - sun)))
    row = np.where(sky[:, column] & (limb[:, column] > 11.6))[0].max()
    yy, xx = np.mgrid[0:light.shape[0], 0:light.shape[1]]
    disc = np.hypot(xx - column, yy - row) < 0.0172 * LENS_WIDTH * OVER / 2
    out[disc] = colour(GOLD)
    small = out.reshape(HEIGHT, OVER, WIDTH, OVER, 3).mean((1, 3))
    bright = 1.055 * np.clip(small, 0, None) ** (1 / 2.4) - 0.055
    small = np.where(small <= 0.0031308, small * 12.92, bright)
    return (np.clip(small, 0, 1) * 255 + 0.5).astype("uint8")


def main():
    ground = terrain(int(sys.argv[1]))
    Image.fromarray(paint(*look(ground, halves(lit(ground))))).save(sys.argv[2])


if __name__ == "__main__":
    main()
