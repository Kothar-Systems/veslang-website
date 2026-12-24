#include <stdint.h>

static constexpr int16_t taps[16] = {
    -120, -310, -280, 410, 1890, 3950, 5870, 6970, 6970, 5870, 3950, 1890, 410, -280, -310, -120,
};

template <typename Narrow, int32_t Low, int32_t High>
static Narrow saturate_value(int32_t value)
{
    return static_cast<Narrow>(value < Low ? Low : value > High ? High : value);
}

template <uint8_t TapCount, uint8_t SampleCount>
static void filter_samples(
    const int16_t (&weights)[TapCount],
    const int16_t (&samples)[SampleCount + TapCount],
    int16_t (&filtered)[SampleCount]
)
{
    const int16_t *first = samples;

    for (int16_t &result : filtered) {
        const int16_t *sample = first++;
        int32_t weighted_sum = 1 << 14;

        for (int16_t weight : weights) {
            weighted_sum += static_cast<int32_t>(weight) * *sample++;
        }

        result = saturate_value<int16_t, -32768, 32767>(weighted_sum >> 15);
    }
}

static int16_t samples[80];
static int16_t filtered[64];

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t seed = 1;
    uint32_t answer = 0;

    for (int16_t &sample : samples) {
        seed = seed * 1103515245 + 12345;
        sample = static_cast<int16_t>(static_cast<int32_t>(seed >> 16 & 0x7FFF) - 16384);
    }

    for (uint32_t round = 0; round < rounds; round++) {
        filter_samples<16, 64>(taps, samples, filtered);

        for (int16_t sample : filtered) {
            answer = answer * 31 + static_cast<uint16_t>(sample);
        }

        samples[round % 64] = filtered[(round + 7) % 64];
    }

    return answer;
}
