#include <stdint.h>

#define N 128

static uint16_t data[N];

static void sift(uint8_t root, uint8_t count)
{
    uint16_t value = data[root];

    while (root * 2 + 1 < count) {
        uint8_t child = (uint8_t)(root * 2 + 1);

        if (child + 1 < count && data[child + 1] > data[child]) {
            child++;
        }

        if (data[child] <= value) {
            break;
        }

        data[root] = data[child];
        root = child;
    }

    data[root] = value;
}

static void sort(void)
{
    for (uint8_t i = N / 2; i > 0; i--) {
        sift((uint8_t)(i - 1), N);
    }

    for (uint8_t end = N - 1; end > 0; end--) {
        uint16_t top = data[0];
        data[0] = data[end];
        data[end] = top;
        sift(0, end);
    }
}

uint32_t bench(uint32_t reps)
{
    uint32_t seed = 1;
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < N; i++) {
            seed = seed * 1103515245 + 12345;
            data[i] = (uint16_t)(seed >> 16);
        }

        sort();

        for (uint8_t i = 0; i < N; i += 16) {
            sum = sum * 31 + data[i];
        }
    }

    return sum;
}
