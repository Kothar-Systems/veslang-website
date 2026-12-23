#include <stdint.h>

class Crc16 {
public:
    void add(uint8_t byte)
    {
        crc ^= static_cast<uint16_t>(byte << 8);

        for (uint8_t k = 0; k < 8; k++) {
            uint16_t twice = static_cast<uint16_t>(crc << 1);
            crc = crc & 0x8000 ? twice ^ 0x1021 : twice;
        }
    }

    uint16_t value() const
    {
        return crc;
    }

private:
    uint16_t crc = 0xFFFF;
};

template <uint8_t Payload>
class SpacePacket {
public:
    static constexpr uint8_t size = 6 + Payload + 2;

    uint8_t &payload(uint8_t i)
    {
        return bytes[6 + i];
    }

    void seal(uint16_t apid, uint16_t sequence)
    {
        put(0, 0x0800 | apid);
        put(2, 0xC000 | (sequence & 0x3FFF));
        put(4, Payload + 1);
        put(size - 2, crc(size - 2));
    }

    uint16_t accept(uint16_t apid, uint16_t sequence) const
    {
        bool good = crc(size) == 0 && bytes[0] >> 5 == 0 && (get(0) & 0x7FF) == apid
            && (get(2) & 0x3FFF) == (sequence & 0x3FFF) && get(4) == Payload + 1;

        return good ? get(size - 2) : 0;
    }

private:
    uint8_t bytes[size];

    uint16_t crc(uint8_t n) const
    {
        Crc16 sum;

        for (uint8_t i = 0; i < n; i++) {
            sum.add(bytes[i]);
        }

        return sum.value();
    }

    void put(uint8_t at, uint16_t v)
    {
        bytes[at] = static_cast<uint8_t>(v >> 8);
        bytes[at + 1] = static_cast<uint8_t>(v);
    }

    uint16_t get(uint8_t at) const
    {
        return static_cast<uint16_t>(bytes[at] << 8 | bytes[at + 1]);
    }
};

static SpacePacket<48> packet;

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < 48; i++) {
            packet.payload(i) = static_cast<uint8_t>(i * 5 + sum);
        }

        packet.seal(0x123, static_cast<uint16_t>(r));
        sum = sum * 31 + packet.accept(0x123, static_cast<uint16_t>(r));
    }

    return sum;
}
