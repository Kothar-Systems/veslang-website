"""The mean of ratios."""

import math


def find_geometric_mean(ratios):
    logarithms = [math.log(ratio) for ratio in ratios]

    return math.exp(sum(logarithms) / len(logarithms))
