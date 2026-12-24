#include <stddef.h>
#include <stdint.h>

template <uint8_t Size>
class Writer {
public:
    explicit Writer(uint8_t (&bytes)[Size]) : first(bytes), next(bytes)
    {
    }

    void put_byte(uint8_t byte)
    {
        *next++ = byte;
    }

    uint8_t count_bytes() const
    {
        return static_cast<uint8_t>(next - first);
    }

private:
    uint8_t *first;
    uint8_t *next;
};

static constexpr size_t data_size = 128;

static uint8_t data[data_size];
static uint8_t coded[data_size + 2];
static uint8_t decoded[data_size];

static uint8_t encode_data()
{
    uint8_t *count_place = coded;
    uint8_t count = 1;

    for (size_t i = 0; i < data_size; i++) {
        if (data[i] == 0) {
            *count_place = count;
            count_place = &coded[i + 1];
            count = 1;
        } else {
            coded[i + 1] = data[i];
            count++;
        }
    }

    *count_place = count;
    coded[data_size + 1] = 0;

    return data_size + 1;
}

static uint8_t decode_data()
{
    Writer<data_size> writer(decoded);
    const uint8_t *next = coded;

    while (uint8_t count = *next++) {
        while (--count) {
            writer.put_byte(*next++);
        }

        if (*next != 0) {
            writer.put_byte(0);
        }
    }

    return writer.count_bytes();
}

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t seed = 1;
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t &byte : data) {
            seed = seed * 1103515245 + 12345;
            byte = static_cast<uint8_t>(seed >> 16 & 0x0F);
        }

        answer = answer * 31 + encode_data();
        answer = answer * 31 + decode_data();

        for (size_t i = 0; i < data_size; i++) {
            answer += static_cast<uint8_t>(coded[i] ^ decoded[i]);
        }
    }

    return answer;
}
