"""The addresses of the files in web/."""

import hashlib

from builder.paths import WEB


def stamp_file(name):
    """The address ends in a mark of the content, so no browser pairs a page with an older copy."""
    stamp = hashlib.sha1((WEB / name).read_bytes()).hexdigest()[:8]

    return f"web/{name}?v={stamp}"
