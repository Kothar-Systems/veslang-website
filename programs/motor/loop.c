/* The speed loop of drive.ves in C, with the same motor. Prints the duty of all 4,000 steps. */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

typedef struct {
    int32_t wanted;
    int32_t sum;
    uint16_t count;
    uint16_t slow;
    bool stalled;
} state_t;

static int32_t clamp(int32_t value, int32_t low, int32_t high)
{
    if (value < low) {
        return low;
    }
    return value > high ? high : value;
}

static int32_t step(state_t *state, int32_t target, uint16_t count)
{
    int32_t speed = clamp((int16_t)(count - state->count), -400, 400);
    state->count = count;
    state->wanted += clamp(target - state->wanted, -2, 2);
    int32_t error = state->wanted - speed;
    state->sum = clamp(state->sum + error * 4, -64000, 64000);
    int32_t duty = clamp(error * 3 + state->sum / 64, -1000, 1000);
    bool stuck = (duty > 600 || duty < -600) && speed == 0;
    if (!stuck) {
        state->slow = 0;
    } else if (state->slow < 500) {
        state->slow++;
    } else {
        state->stalled = true;
        state->sum = 0;
    }
    return state->stalled ? 0 : duty;
}

static int32_t target_at(int time)
{
    if (time < 1200) {
        return 300;
    }
    return time < 2400 ? -250 : 200;
}

int main(void)
{
    state_t state = {.count = 65000};
    int32_t position = 16640000;
    int32_t velocity = 0;
    for (int time = 0; time < 4000; time++) {
        int32_t duty = step(&state, target_at(time), (uint16_t)(position / 256));
        int32_t pushed = velocity + (duty * 128 - velocity) / 64;
        velocity = time < 3000 ? clamp(pushed, -200000, 200000) : 0;
        position += velocity;
        printf("%d\n", (int)duty);
    }
    return 0;
}
