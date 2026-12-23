"""The running total of 32 bits that a benchmark folds its results into."""

MASK = 0xFFFFFFFF


def add_to_total(total, value):
    return (total * 31 + value) & MASK


def step_random(seed):
    """The next number of the generator that fills the inputs."""
    return (seed * 1103515245 + 12345) & MASK
