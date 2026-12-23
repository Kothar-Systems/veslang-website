#include <stdint.h>

#define N 128

static uint8_t data[N];
static uint8_t coded[N + 2];
static uint8_t back[N];

static uint8_t encode(void)
{
    uint8_t mark = 0;
    uint8_t to = 1;
    uint8_t run = 1;

    for (uint8_t i = 0; i < N; i++) {
        if (data[i] == 0) {
            coded[mark] = run;
            mark = to;
            to++;
            run = 1;
        } else {
            coded[to] = data[i];
            to++;
            run++;
        }
    }

    coded[mark] = run;
    coded[to] = 0;

    return to;
}

static uint8_t decode(void)
{
    uint8_t from = 0;
    uint8_t to = 0;

    while (coded[from] != 0) {
        uint8_t run = coded[from];

        from++;

        for (uint8_t i = 1; i < run; i++) {
            back[to] = coded[from];
            to++;
            from++;
        }

        if (coded[from] != 0) {
            back[to] = 0;
            to++;
        }
    }

    return to;
}

uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < N; i++) {
            data[i] = (uint8_t)((i * 37 + (sum & 0xFF)) & 0x1F);
        }

        sum = sum * 31 + encode();
        sum = sum * 31 + decode();

        for (uint8_t i = 0; i < N; i++) {
            sum += (uint8_t)(coded[i] ^ back[i]);
        }
    }

    return sum;
}
