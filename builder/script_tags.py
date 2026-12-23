"""The script tags at the end of every page."""

from builder.web_addresses import stamp_file


def make_script_tag(name, path_to_root):
    address = path_to_root + stamp_file(f"scripts/{name}.js")

    return f'<script src="{address}" defer></script>\n'


def make_search_box_tag(path_to_root):
    """The script of the search loads its index only when a reader opens the box."""
    address = path_to_root + stamp_file("scripts/search_box.js")
    index = path_to_root + stamp_file("scripts/search_data.js")

    return (
        f'<script src="{address}" data-index="{index}" data-up="{path_to_root}" defer></script>\n'
    )


def make_script_tags(names, path_to_root):
    tags = [make_script_tag(name, path_to_root) for name in ("menu", "search_index")]
    tags.append(make_search_box_tag(path_to_root))
    tags += [make_script_tag(name, path_to_root) for name in names]

    return "".join(tags)
