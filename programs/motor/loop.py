"""The speed loop of drive.ves with the same motor, which prints the duty of each step."""

from dataclasses import dataclass


@dataclass
class LoopState:
    count: int
    wanted: int = 0
    error_sum: int = 0
    stuck_periods: int = 0
    is_stalled: bool = False


def clamp_value(value, low, high):
    return max(low, min(high, value))


def divide_to_zero(value, divisor):
    """Drops the rest of a division, as C and Ves do."""
    return -(-value // divisor) if value < 0 else value // divisor


def note_stall(state, duty, speed):
    if abs(duty) <= 600 or speed != 0:
        state.stuck_periods = 0
    elif state.stuck_periods < 500:
        state.stuck_periods += 1
    else:
        state.is_stalled = True
        state.error_sum = 0


def run_period(state, target, count):
    moved = (count - state.count + 32768) % 65536 - 32768
    speed = clamp_value(moved, -400, 400)
    state.count = count

    state.wanted += clamp_value(target - state.wanted, -2, 2)
    error = state.wanted - speed
    state.error_sum = clamp_value(state.error_sum + error * 4, -64000, 64000)
    duty = clamp_value(error * 3 + divide_to_zero(state.error_sum, 64), -1000, 1000)

    note_stall(state, duty, speed)

    return 0 if state.is_stalled else duty


def find_target(time):
    if time < 1200:
        return 300

    return -250 if time < 2400 else 200


def push_motor(velocity, duty, time):
    if time >= 3000:
        return 0

    pushed = velocity + divide_to_zero(duty * 128 - velocity, 64)

    return clamp_value(pushed, -200000, 200000)


def main():
    state = LoopState(count=65000)
    position = 16640000
    velocity = 0

    for time in range(4000):
        count = position // 256 % 65536
        duty = run_period(state, find_target(time), count)

        velocity = push_motor(velocity, duty, time)
        position += velocity

        print(duty)


if __name__ == "__main__":
    main()
