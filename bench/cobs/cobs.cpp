#include <stdint.h>

template <uint8_t N>
class Writer {
public:
    explicit Writer(uint8_t (&to)[N]) : start(to), next(to)
    {
    }

    void put(uint8_t byte)
    {
        *next++ = byte;
    }

    uint8_t *skip()
    {
        return next++;
    }

    uint8_t size() const
    {
        return static_cast<uint8_t>(next - start);
    }

private:
    uint8_t *start;
    uint8_t *next;
};

static uint8_t data[128];
static uint8_t coded[130];
static uint8_t back[128];

static uint8_t encode()
{
    Writer<130> out(coded);
    uint8_t *mark = out.skip();
    uint8_t run = 1;

    for (uint8_t byte : data) {
        if (byte == 0) {
            *mark = run;
            mark = out.skip();
            run = 1;
        } else {
            out.put(byte);
            run++;
        }
    }

    *mark = run;
    out.put(0);

    return static_cast<uint8_t>(out.size() - 1);
}

static uint8_t decode()
{
    Writer<128> out(back);
    const uint8_t *from = coded;

    while (uint8_t run = *from++) {
        while (--run) {
            out.put(*from++);
        }

        if (*from != 0) {
            out.put(0);
        }
    }

    return out.size();
}

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        uint8_t next = static_cast<uint8_t>(sum);

        for (uint8_t &byte : data) {
            byte = next & 0x1F;
            next += 37;
        }

        sum = sum * 31 + encode();
        sum = sum * 31 + decode();

        for (uint8_t i = 0; i < 128; i++) {
            sum += static_cast<uint8_t>(coded[i] ^ back[i]);
        }
    }

    return sum;
}
