"""The pictures and films of the pages, each with its credit."""

import html

from builder.paths import WEB, read_json

CREDITS = read_json(WEB / "film" / "credits.json")


def name_maker(credit):
    """Films from Pexels name the site too, and a film there may have no name on it."""
    maker = html.escape(credit["by"])

    if "pexels.com" not in credit["page"]:
        return maker

    number = credit["page"].rstrip("/").split("/")[-1]

    return f"by {maker}, Pexels" if maker else f"Pexels video {number}"


def credit_picture(name):
    credit = CREDITS[name]

    return f'<p class="by"><a href="{credit["page"]}">{name_maker(credit)}</a></p>'


def list_widths(name):
    """The widths in pixels that a picture was cut at, smallest first."""
    endings = [cut.stem.rpartition("-")[2] for cut in (WEB / "img").glob(f"{name}-*.avif")]

    return sorted(int(ending) for ending in endings if ending.isdigit())


def show_picture(name, about):
    image = f"web/img/{name}"
    cuts = ", ".join(f"{image}-{width}.avif {width}w" for width in list_widths(name))

    return (
        '<div class="film"><picture>'
        f'<source type="image/avif" media="(max-width: 800px)" srcset="{image}-narrow.avif">'
        f'<source type="image/avif" srcset="{cuts}" sizes="100vw">'
        f'<img src="{image}-1920.webp" alt="{about}"></picture>'
        f"{credit_picture(name)}</div>"
    )


def show_film(name, about):
    film = f"web/film/{name}"

    return (
        '<div class="film"><video muted loop playsinline preload="none" aria-hidden="true" '
        f'data-wide="{film}.mp4" data-tall="{film}-tall.mp4"></video>'
        f'<picture><source media="(max-width: 800px)" srcset="{film}-tall.webp">'
        f'<img src="{film}.webp" alt="{about}" loading="lazy"></picture>'
        f"{credit_picture(name)}</div>"
    )
