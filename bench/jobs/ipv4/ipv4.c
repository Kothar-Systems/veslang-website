#include <stdint.h>

#define PACKET_COUNT 8

static uint8_t packets[PACKET_COUNT][20];

static uint16_t compute_checksum(const uint8_t *packet)
{
    uint32_t sum_of_words = 0;

    for (uint8_t i = 0; i < 20; i += 2) {
        sum_of_words += ((uint32_t)packet[i] << 8) | packet[i + 1];
    }

    sum_of_words = (sum_of_words & 0xFFFF) + (sum_of_words >> 16);
    sum_of_words = (sum_of_words & 0xFFFF) + (sum_of_words >> 16);

    return (uint16_t)~sum_of_words;
}

static void seal_header(uint8_t *packet)
{
    uint16_t checksum;

    packet[10] = 0;
    packet[11] = 0;
    checksum = compute_checksum(packet);

    packet[10] = (uint8_t)(checksum >> 8);
    packet[11] = (uint8_t)checksum;
}

static uint8_t forward_packet(uint8_t *packet)
{
    uint16_t length = (uint16_t)((packet[2] << 8) | packet[3]);

    if (packet[0] != 0x45 || length < 20 || compute_checksum(packet) != 0 || packet[8] < 2) {
        return 0;
    }

    packet[8]--;
    seal_header(packet);

    return 1;
}

uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < PACKET_COUNT; i++) {
            uint8_t *packet = packets[i];

            for (uint8_t j = 0; j < 20; j++) {
                packet[j] = (uint8_t)(j * 13 + i + answer);
            }

            packet[0] = 0x45;
            packet[4] = (uint8_t)(answer >> 8);
            packet[5] = (uint8_t)answer;
            packet[8] = i == 5 ? 1 : 64;

            seal_header(packet);
        }

        for (uint8_t i = 0; i < PACKET_COUNT; i++) {
            uint8_t *packet = packets[i];

            answer = answer * 31 + forward_packet(packet);
            answer += ((uint32_t)packet[10] << 8) | packet[11];
        }
    }

    return answer;
}
