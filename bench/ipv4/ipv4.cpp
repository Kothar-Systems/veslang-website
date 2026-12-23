#include <stdint.h>

class Net16 {
public:
    operator uint16_t() const
    {
        return static_cast<uint16_t>(high << 8 | low);
    }

    Net16 &operator=(uint16_t v)
    {
        high = static_cast<uint8_t>(v >> 8);
        low = static_cast<uint8_t>(v);

        return *this;
    }

private:
    uint8_t high;
    uint8_t low;
};

struct Ipv4 {
    uint8_t version_and_length;
    uint8_t service;
    Net16 total;
    Net16 id;
    Net16 fragment;
    uint8_t ttl;
    uint8_t protocol;
    Net16 check;
    Net16 source[2];
    Net16 target[2];

    uint16_t checksum() const
    {
        const Net16 *word = reinterpret_cast<const Net16 *>(this);
        uint32_t sum = 0;

        for (uint8_t i = 0; i < 10; i++) {
            sum += *word++;
        }

        sum = (sum & 0xFFFF) + (sum >> 16);
        sum = (sum & 0xFFFF) + (sum >> 16);

        return static_cast<uint16_t>(~sum);
    }

    void seal()
    {
        check = 0;
        check = checksum();
    }

    bool forward()
    {
        if (version_and_length != 0x45 || total < 20 || checksum() != 0 || ttl < 2) {
            return false;
        }

        ttl--;
        seal();

        return true;
    }
};

static_assert(sizeof(Ipv4) == 20);

static Ipv4 packets[8];

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < 8; i++) {
            Ipv4 &p = packets[i];
            uint8_t *bytes = reinterpret_cast<uint8_t *>(&p);

            for (uint8_t j = 0; j < 20; j++) {
                bytes[j] = static_cast<uint8_t>(j * 13 + i);
            }

            p.version_and_length = 0x45;
            p.id = static_cast<uint16_t>(sum);
            p.ttl = i == 5 ? 1 : 64;
            p.seal();
        }

        for (Ipv4 &p : packets) {
            sum = sum * 31 + p.forward();
            sum += p.check;
        }
    }

    return sum;
}
