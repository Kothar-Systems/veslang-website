/* The speed loop of drive.ves with the same motor, which prints the duty of each step. */

#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

typedef struct {
    int32_t wanted;
    int32_t error_sum;
    uint16_t count;
    uint16_t stuck_periods;
    bool is_stalled;
} LoopState;

static int32_t clamp_value(int32_t value, int32_t low, int32_t high)
{
    if (value < low) {
        return low;
    }

    return value > high ? high : value;
}

static void note_stall(LoopState *state, int32_t duty, int32_t speed)
{
    bool is_stuck = (duty > 600 || duty < -600) && speed == 0;

    if (!is_stuck) {
        state->stuck_periods = 0;
    } else if (state->stuck_periods < 500) {
        state->stuck_periods++;
    } else {
        state->is_stalled = true;
        state->error_sum = 0;
    }
}

static int32_t run_period(LoopState *state, int32_t target, uint16_t count)
{
    int16_t moved = (int16_t)(count - state->count);
    int32_t speed = clamp_value(moved, -400, 400);
    state->count = count;

    state->wanted += clamp_value(target - state->wanted, -2, 2);
    int32_t error = state->wanted - speed;
    state->error_sum = clamp_value(state->error_sum + error * 4, -64000, 64000);
    int32_t duty = clamp_value(error * 3 + state->error_sum / 64, -1000, 1000);

    note_stall(state, duty, speed);

    return state->is_stalled ? 0 : duty;
}

static int32_t find_target(int time)
{
    if (time < 1200) {
        return 300;
    }

    return time < 2400 ? -250 : 200;
}

static int32_t push_motor(int32_t velocity, int32_t duty, int time)
{
    if (time >= 3000) {
        return 0;
    }

    return clamp_value(velocity + (duty * 128 - velocity) / 64, -200000, 200000);
}

int main(void)
{
    LoopState state = { .count = 65000 };
    int32_t position = 16640000;
    int32_t velocity = 0;

    for (int time = 0; time < 4000; time++) {
        uint16_t count = (uint16_t)(position / 256);
        int32_t duty = run_period(&state, find_target(time), count);

        velocity = push_motor(velocity, duty, time);
        position += velocity;

        printf("%d\n", (int)duty);
    }

    return 0;
}
