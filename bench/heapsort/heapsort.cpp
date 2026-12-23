#include <stdint.h>

template <typename T>
static void swap(T &a, T &b)
{
    T t = a;
    a = b;
    b = t;
}

template <typename T>
static void sift(T *heap, uint8_t root, uint8_t count)
{
    T value = heap[root];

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

template <typename T, uint8_t N>
static void sort(T (&heap)[N])
{
    for (uint8_t i = N / 2; i-- > 0;) {
        sift(heap, i, N);
    }

    for (uint8_t end = N; --end > 0;) {
        swap(heap[0], heap[end]);
        sift(heap, 0, end);
    }
}

static uint16_t data[128];

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t seed = 1;
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        for (uint16_t &v : data) {
            seed = seed * 1103515245 + 12345;
            v = static_cast<uint16_t>(seed >> 16);
        }

        sort(data);

        for (uint8_t i = 0; i < 128; i += 16) {
            sum = sum * 31 + data[i];
        }
    }

    return sum;
}
