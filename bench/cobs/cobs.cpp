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

    uint8_t *skip_byte()
    {
        return next++;
    }

    uint8_t count_bytes() const
    {
        return static_cast<uint8_t>(next - first);
    }

private:
    uint8_t *first;
    uint8_t *next;
};

static uint8_t data[128];
static uint8_t coded[130];
static uint8_t decoded[128];

static uint8_t encode_data()
{
    Writer<130> writer(coded);
    uint8_t *count_place = writer.skip_byte();
    uint8_t count = 1;

    for (uint8_t byte : data) {
        if (byte == 0) {
            *count_place = count;
            count_place = writer.skip_byte();
            count = 1;
        } else {
            writer.put_byte(byte);
            count++;
        }
    }

    *count_place = count;
    writer.put_byte(0);

    return static_cast<uint8_t>(writer.count_bytes() - 1);
}

static uint8_t decode_data()
{
    Writer<128> writer(decoded);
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
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        uint8_t next = static_cast<uint8_t>(answer);

        for (uint8_t &byte : data) {
            byte = next & 0x1F;
            next += 37;
        }

        answer = answer * 31 + encode_data();
        answer = answer * 31 + decode_data();

        for (uint8_t i = 0; i < 128; i++) {
            answer += static_cast<uint8_t>(coded[i] ^ decoded[i]);
        }
    }

    return answer;
}
