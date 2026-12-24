#include <stdint.h>

class NetworkWord {
public:
    operator uint16_t() const
    {
        return static_cast<uint16_t>(high << 8 | low);
    }

    NetworkWord &operator=(uint16_t value)
    {
        high = static_cast<uint8_t>(value >> 8);
        low = static_cast<uint8_t>(value);

        return *this;
    }

private:
    uint8_t high;
    uint8_t low;
};

struct Ipv4 {
    uint8_t version_and_length;
    uint8_t service;
    NetworkWord total_length;
    NetworkWord identification;
    NetworkWord fragment;
    uint8_t time_to_live;
    uint8_t protocol;
    NetworkWord checksum;
    NetworkWord source[2];
    NetworkWord target[2];

    uint16_t compute_checksum() const
    {
        const NetworkWord *word = reinterpret_cast<const NetworkWord *>(this);
        uint32_t sum_of_words = 0;

        for (uint8_t i = 0; i < 10; i++) {
            sum_of_words += *word++;
        }

        sum_of_words = (sum_of_words & 0xFFFF) + (sum_of_words >> 16);
        sum_of_words = (sum_of_words & 0xFFFF) + (sum_of_words >> 16);

        return static_cast<uint16_t>(~sum_of_words);
    }

    void seal_header()
    {
        checksum = 0;
        checksum = compute_checksum();
    }

    bool forward_packet()
    {
        if (version_and_length != 0x45 || total_length < 20 || compute_checksum() != 0
            || time_to_live < 2) {
            return false;
        }

        time_to_live--;
        seal_header();

        return true;
    }
};

static_assert(sizeof(Ipv4) == 20);

static Ipv4 packets[8];

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < 8; i++) {
            Ipv4 &packet = packets[i];
            uint8_t *bytes = reinterpret_cast<uint8_t *>(&packet);

            for (uint8_t j = 0; j < 20; j++) {
                bytes[j] = static_cast<uint8_t>(j * 13 + i + answer);
            }

            packet.version_and_length = 0x45;
            packet.identification = static_cast<uint16_t>(answer);
            packet.time_to_live = i == 5 ? 1 : 64;

            packet.seal_header();
        }

        for (Ipv4 &packet : packets) {
            answer = answer * 31 + packet.forward_packet();
            answer += packet.checksum;
        }
    }

    return answer;
}
