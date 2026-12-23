"""Films and the credits of pictures."""

import html

from builder.paths import WEB, read_json

CREDITS = read_json(WEB / "film" / "credits.json")


def credit_picture(name):
    held = CREDITS[name]
    who = html.escape(held["by"])

    if "pexels.com" in held["page"]:
        number = held["page"].rstrip("/").split("/")[-1]
        who = f"by {who}, Pexels" if who else f"Pexels video {number}"

    return f'<p class="by"><a href="{held["page"]}">{who}</a></p>'


def show_film(name, about):
    return (
        f'<div class="film"><video muted loop playsinline preload="none" aria-hidden="true" '
        f'data-wide="web/film/{name}.mp4" data-tall="web/film/{name}-tall.mp4"></video>'
        f'<picture><source media="(max-width: 800px)" srcset="web/film/{name}-tall.webp">'
        f'<img src="web/film/{name}.webp" alt="{about}" loading="lazy"></picture>'
        f"{credit_picture(name)}</div>"
    )
