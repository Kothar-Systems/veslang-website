"""The speed loop of drive.ves in Python, with the same motor. Prints the duty of all 4,000 steps."""


def clamp(value, low, high):
    return max(low, min(high, value))


def divide(value, by):
    return -(-value // by) if value < 0 else value // by


class Loop:
    def __init__(self, count):
        self.wanted = 0
        self.sum = 0
        self.count = count
        self.slow = 0
        self.stalled = False

    def step(self, target, count):
        moved = (count - self.count + 32768) % 65536 - 32768
        speed = clamp(moved, -400, 400)
        self.count = count
        self.wanted += clamp(target - self.wanted, -2, 2)
        error = self.wanted - speed
        self.sum = clamp(self.sum + error * 4, -64000, 64000)
        duty = clamp(error * 3 + divide(self.sum, 64), -1000, 1000)
        if abs(duty) <= 600 or speed != 0:
            self.slow = 0
        elif self.slow < 500:
            self.slow += 1
        else:
            self.stalled = True
            self.sum = 0
        return 0 if self.stalled else duty


def target_at(time):
    if time < 1200:
        return 300
    return -250 if time < 2400 else 200


loop = Loop(65000)
position = 16640000
velocity = 0
for time in range(4000):
    duty = loop.step(target_at(time), position // 256 % 65536)
    pushed = velocity + divide(duty * 128 - velocity, 64)
    velocity = clamp(pushed, -200000, 200000) if time < 3000 else 0
    position += velocity
    print(duty)
