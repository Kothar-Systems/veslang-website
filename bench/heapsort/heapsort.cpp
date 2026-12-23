#include <stdint.h>

template <typename Item>
static void swap_items(Item &first, Item &second)
{
    Item kept = first;

    first = second;
    second = kept;
}

template <typename Item>
static void sift_down(Item *heap, uint8_t root, uint8_t count)
{
    Item value = heap[root];

    for (;;) {
        uint8_t child = static_cast<uint8_t>(root * 2 + 1);

        if (child >= count) {
            break;
        }

        if (child + 1 < count && heap[child] < heap[child + 1]) {
            child++;
        }

        if (!(value < heap[child])) {
            break;
        }

        heap[root] = heap[child];
        root = child;
    }

    heap[root] = value;
}

template <typename Item, uint8_t Count>
static void sort_heap(Item (&heap)[Count])
{
    for (uint8_t i = Count / 2; i-- > 0;) {
        sift_down(heap, i, Count);
    }

    for (uint8_t last = Count; --last > 0;) {
        swap_items(heap[0], heap[last]);
        sift_down(heap, 0, last);
    }
}

static uint16_t data[128];

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t seed = 1;
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint16_t &item : data) {
            seed = seed * 1103515245 + 12345;
            item = static_cast<uint16_t>(seed >> 16);
        }

        sort_heap(data);

        for (uint8_t i = 0; i < 128; i += 16) {
            answer = answer * 31 + data[i];
        }
    }

    return answer;
}
