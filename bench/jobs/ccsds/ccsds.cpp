#include <stdint.h>

class Crc16 {
public:
    void add_byte(uint8_t byte)
    {
        crc ^= static_cast<uint16_t>(byte << 8);

        for (uint8_t bit = 0; bit < 8; bit++) {
            uint16_t shifted = static_cast<uint16_t>(crc << 1);

            crc = crc & 0x8000 ? shifted ^ 0x1021 : shifted;
        }
    }

    uint16_t get_value() const
    {
        return crc;
    }

private:
    uint16_t crc = 0xFFFF;
};

template <uint8_t PayloadSize>
class SpacePacket {
public:
    static constexpr uint8_t size = 6 + PayloadSize + 2;

    void set_payload_byte(uint8_t place, uint8_t byte)
    {
        bytes[6 + place] = byte;
    }

    void seal(uint16_t apid, uint16_t sequence)
    {
        write_word(0, 0x0800 | apid);
        write_word(2, 0xC000 | (sequence & 0x3FFF));
        write_word(4, PayloadSize + 1);
        write_word(size - 2, compute_crc(size - 2));
    }

    uint16_t accept(uint16_t apid, uint16_t sequence) const
    {
        bool is_good = compute_crc(size) == 0 && bytes[0] >> 5 == 0
            && (read_word(0) & 0x7FF) == apid
            && (read_word(2) & 0x3FFF) == (sequence & 0x3FFF)
            && read_word(4) == PayloadSize + 1;

        return is_good ? read_word(size - 2) : 0;
    }

private:
    uint8_t bytes[size];

    uint16_t compute_crc(uint8_t count) const
    {
        Crc16 crc;

        for (uint8_t i = 0; i < count; i++) {
            crc.add_byte(bytes[i]);
        }

        return crc.get_value();
    }

    void write_word(uint8_t place, uint16_t value)
    {
        bytes[place] = static_cast<uint8_t>(value >> 8);
        bytes[place + 1] = static_cast<uint8_t>(value);
    }

    uint16_t read_word(uint8_t place) const
    {
        return static_cast<uint16_t>(bytes[place] << 8 | bytes[place + 1]);
    }
};

static SpacePacket<48> packet;

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < 48; i++) {
            packet.set_payload_byte(i, static_cast<uint8_t>(i * 5 + answer));
        }

        packet.seal(0x123, static_cast<uint16_t>(round));
        answer = answer * 31 + packet.accept(0x123, static_cast<uint16_t>(round));
    }

    return answer;
}
