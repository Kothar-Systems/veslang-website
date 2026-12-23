#include <stdint.h>

static constexpr int16_t taps[16] = {
    -120, -310, -280, 410, 1890, 3950, 5870, 6970, 6970, 5870, 3950, 1890, 410, -280, -310, -120,
};

template <typename To, int32_t Low, int32_t High>
static To saturate(int32_t v)
{
    return static_cast<To>(v < Low ? Low : v > High ? High : v);
}

template <uint8_t Taps, uint8_t Samples>
static void filter(
    const int16_t (&weights)[Taps],
    const int16_t (&in)[Samples + Taps],
    int16_t (&out)[Samples]
)
{
    const int16_t *from = in;

    for (int16_t &to : out) {
        const int16_t *sample = from++;
        int32_t sum = 1 << 14;

        for (int16_t weight : weights) {
            sum += static_cast<int32_t>(weight) * *sample++;
        }

        to = saturate<int16_t, -32768, 32767>(sum >> 15);
    }
}

static int16_t in[80];
static int16_t out[64];

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t seed = 1;
    uint32_t sum = 0;

    for (int16_t &sample : in) {
        seed = seed * 1103515245 + 12345;
        sample = static_cast<int16_t>(static_cast<int32_t>(seed >> 16 & 0x7FFF) - 16384);
    }

    for (uint32_t r = 0; r < reps; r++) {
        filter<16, 64>(taps, in, out);

        for (int16_t v : out) {
            sum = sum * 31 + static_cast<uint16_t>(v);
        }

        in[r % 64] = out[(r + 7) % 64];
    }

    return sum;
}
