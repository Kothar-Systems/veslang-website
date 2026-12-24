#include <stddef.h>
#include <stdint.h>

#define ITEM_COUNT 128

static uint16_t data[ITEM_COUNT];

static void sift_down(size_t root, size_t count)
{
    uint16_t value = data[root];

    while (root * 2 + 1 < count) {
        size_t child = root * 2 + 1;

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

static void sort_data(void)
{
    for (size_t i = ITEM_COUNT / 2; i > 0; i--) {
        sift_down(i - 1, ITEM_COUNT);
    }

    for (size_t last = ITEM_COUNT - 1; last > 0; last--) {
        uint16_t largest = data[0];

        data[0] = data[last];
        data[last] = largest;

        sift_down(0, last);
    }
}

uint32_t bench(uint32_t rounds)
{
    uint32_t seed = 1;
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (size_t i = 0; i < ITEM_COUNT; i++) {
            seed = seed * 1103515245 + 12345;
            data[i] = (uint16_t)(seed >> 16);
        }

        sort_data();

        for (size_t i = 0; i < ITEM_COUNT; i += 16) {
            answer = answer * 31 + data[i];
        }
    }

    return answer;
}
