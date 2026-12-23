"""Tabs that open a pane with no script."""


def make_tab(group, name, label, is_open=False):
    """The panes come after all the tabs of a group, in the same order."""
    checked = " checked" if is_open else ""

    return (
        f'<input type="radio" name="{group}" id="{group}-{name}"{checked}>'
        f'<label for="{group}-{name}">{label}</label>'
    )
