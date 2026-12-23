"""A table with a name at the start of each row and figures after it."""


def make_figure_table(corner, headings, rows):
    """Each row is the HTML of its name and the HTML of all its other cells."""
    heading_cells = "".join(f'<th class="num">{heading}</th>' for heading in headings)
    lines = "".join(f"<tr><td>{name}</td>{cells}</tr>" for name, cells in rows)

    return (
        '<div class="scroll"><table class="figures">'
        f"<tr><th>{corner}</th>{heading_cells}</tr>{lines}</table></div>"
    )
