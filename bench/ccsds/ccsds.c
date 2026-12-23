#include <stdint.h>

#define PAYLOAD_SIZE 48
#define PACKET_SIZE (6 + PAYLOAD_SIZE + 2)
#define APID 0x123

static uint8_t packet[PACKET_SIZE];

static uint16_t compute_crc16(const uint8_t *bytes, uint8_t size)
{
    uint16_t crc = 0xFFFF;

    for (uint8_t i = 0; i < size; i++) {
        crc ^= (uint16_t)(bytes[i] << 8);

        for (uint8_t bit = 0; bit < 8; bit++) {
            if (crc & 0x8000) {
                crc = (uint16_t)((crc << 1) ^ 0x1021);
            } else {
                crc = (uint16_t)(crc << 1);
            }
        }
    }

    return crc;
}

static void write_word(uint8_t place, uint16_t value)
{
    packet[place] = (uint8_t)(value >> 8);
    packet[place + 1] = (uint8_t)value;
}

static uint16_t read_word(uint8_t place)
{
    return (uint16_t)((packet[place] << 8) | packet[place + 1]);
}

static void build_packet(uint16_t sequence, uint8_t seed)
{
    write_word(0, 0x0800 | APID);
    write_word(2, 0xC000 | (sequence & 0x3FFF));
    write_word(4, PAYLOAD_SIZE + 2 - 1);

    for (uint8_t i = 0; i < PAYLOAD_SIZE; i++) {
        packet[6 + i] = (uint8_t)(i * 5 + seed);
    }

    write_word(6 + PAYLOAD_SIZE, compute_crc16(packet, 6 + PAYLOAD_SIZE));
}

static uint16_t accept_packet(uint16_t sequence)
{
    if (compute_crc16(packet, PACKET_SIZE) != 0) {
        return 0;
    }

    if (packet[0] >> 5 != 0 || (read_word(0) & 0x7FF) != APID) {
        return 0;
    }

    if ((read_word(2) & 0x3FFF) != (sequence & 0x3FFF) || read_word(4) != PAYLOAD_SIZE + 1) {
        return 0;
    }

    return read_word(6 + PAYLOAD_SIZE);
}

uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        build_packet((uint16_t)round, (uint8_t)answer);
        answer = answer * 31 + accept_packet((uint16_t)round);
    }

    return answer;
}
