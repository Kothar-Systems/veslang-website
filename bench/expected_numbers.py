"""The expected answers of the filter, the matrix, the sort, the controller and the sine."""

import math

from expected_total import add_to_total, step_random

HALF_TAPS = [-120, -310, -280, 410, 1890, 3950, 5870, 6970]
FIR_TAPS = HALF_TAPS + HALF_TAPS[::-1]
CORDIC_STEPS = 24
CORDIC_ONE = 2 ** 28


def clamp_value(value, limit):
    return max(-limit, min(limit, value))


def make_samples(count):
    seed = 1
    samples = []

    for _ in range(count):
        seed = step_random(seed)
        samples.append((seed >> 16 & 0x7FFF) - 16384)

    return samples


def filter_sample(samples, place):
    whole = sum(tap * samples[place + i] for i, tap in enumerate(FIR_TAPS))
    rounded = math.floor((whole + 16384) / 32768)

    return max(-32768, min(32767, rounded))


def answer_fir(rounds):
    samples = make_samples(80)
    total = 0

    for round_number in range(rounds):
        filtered = [filter_sample(samples, place) for place in range(64)]

        for value in filtered:
            total = add_to_total(total, value % 65536)

        samples[round_number % 64] = filtered[(round_number + 7) % 64]

    return total


def answer_matrix(rounds):
    span = range(6)
    left = [[((i * 5 + j * 3) % 11 - 5) * 1800 for j in span] for i in span]
    right = [[65536 * (i == j) for j in span] for i in span]
    total = 0

    for _ in range(rounds):
        product = [[sum(left[i][k] * right[k][j] for k in span) >> 16 for j in span] for i in span]

        for i in span:
            for j in span:
                right[i][j] = product[i][j] + 65536 * (i == j)
                total = add_to_total(total, product[i][j])

    return total


def answer_heapsort(rounds):
    seed = 1
    total = 0

    for _ in range(rounds):
        numbers = []

        for _ in range(128):
            seed = step_random(seed)
            numbers.append(seed >> 16)

        for number in sorted(numbers)[::16]:
            total = add_to_total(total, number)

    return total


def answer_pid(rounds):
    position = velocity = integral = last_error = total = 0

    for round_number in range(rounds):
        target = -8000 if round_number % 2 else 8000

        for _ in range(100):
            error = target - position
            integral = clamp_value(integral + error, 200000)
            output = 600 * error + 10 * integral + 900 * (error - last_error)
            drive = clamp_value(output >> 10, 4000)
            last_error = error

            velocity += (drive - velocity) >> 3
            position = clamp_value(position + (velocity >> 4), 20000)
            total = add_to_total(total, position)

    return total


def rotate_by_steps(angle, step_angles, gain):
    """The sine of an angle by CORDIC, in units of 2 to the power of minus 28."""
    across = gain
    height = 0
    rest = angle

    for i, step_angle in enumerate(step_angles):
        sign = 1 if rest >= 0 else -1
        rest -= sign * step_angle
        across, height = across - sign * (height >> i), height + sign * (across >> i)

    return height


def answer_cordic(rounds):
    span = range(CORDIC_STEPS)
    step_angles = [round(math.atan(2.0 ** -i) * CORDIC_ONE) for i in span]
    gain = round(math.prod((1 + 4.0 ** -i) ** -0.5 for i in span) * CORDIC_ONE)
    total = 0

    for _ in range(rounds):
        angle = -400000000 + (total & 0xFFFF)

        for _ in range(16):
            sine = rotate_by_steps(angle, step_angles, gain)

            if abs(angle) < 1.57 * CORDIC_ONE:
                assert abs(sine / CORDIC_ONE - math.sin(angle / CORDIC_ONE)) < 1e-6

            total = add_to_total(total, sine)
            angle += 50000000

    return total
