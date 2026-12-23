"""The shape of a row in the index of the search."""


def make_search_row(kind, page, title, link, text, other_words=""):
    """`other_words` are what readers may type for it that the page does not say."""
    return [kind, page, title, link, text, other_words]
