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


def list_widths(name):
    """The widths in pixels that a picture was cut at, smallest first."""
    found = [cut.stem.rpartition("-")[2] for cut in (WEB / "img").glob(f"{name}-*.avif")]

    return sorted(int(width) for width in found if width.isdigit())


def show_picture(name, about):
    image = f"web/img/{name}"
    wide = ", ".join(f"{image}-{width}.avif {width}w" for width in list_widths(name))

    return (
        '<div class="film"><picture>'
        f'<source type="image/avif" media="(max-width: 800px)" srcset="{image}-narrow.avif">'
        f'<source type="image/avif" srcset="{wide}" sizes="100vw">'
        f'<img src="{image}-1920.webp" alt="{about}"></picture>'
        f"{credit_picture(name)}</div>"
    )


def show_film(name, about):
    return (
        f'<div class="film"><video muted loop playsinline preload="none" aria-hidden="true" '
        f'data-wide="web/film/{name}.mp4" data-tall="web/film/{name}-tall.mp4"></video>'
        f'<picture><source media="(max-width: 800px)" srcset="web/film/{name}-tall.webp">'
        f'<img src="web/film/{name}.webp" alt="{about}" loading="lazy"></picture>'
        f"{credit_picture(name)}</div>"
    )
