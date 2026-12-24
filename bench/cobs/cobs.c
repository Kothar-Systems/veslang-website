#include <stddef.h>
#include <stdint.h>

#define DATA_SIZE 128

static uint8_t data[DATA_SIZE];
static uint8_t coded[DATA_SIZE + 2];
static uint8_t decoded[DATA_SIZE];

static size_t encode_data(void)
{
    size_t count_place = 0;
    size_t write_place = 1;
    uint8_t count = 1;

    for (size_t i = 0; i < DATA_SIZE; i++) {
        if (data[i] == 0) {
            coded[count_place] = count;
            count_place = write_place;
            write_place++;
            count = 1;
        } else {
            coded[write_place] = data[i];
            write_place++;
            count++;
        }
    }

    coded[count_place] = count;
    coded[write_place] = 0;

    return write_place;
}

static size_t decode_data(void)
{
    size_t read_place = 0;
    size_t write_place = 0;

    while (coded[read_place] != 0) {
        uint8_t count = coded[read_place];

        read_place++;

        for (uint8_t i = 1; i < count; i++) {
            decoded[write_place] = coded[read_place];
            write_place++;
            read_place++;
        }

        if (coded[read_place] != 0) {
            decoded[write_place] = 0;
            write_place++;
        }
    }

    return write_place;
}

uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        for (uint8_t i = 0; i < DATA_SIZE; i++) {
            data[i] = (uint8_t)((i * 37 + (answer & 0xFF)) & 0x1F);
        }

        answer = answer * 31 + (uint32_t)encode_data();
        answer = answer * 31 + (uint32_t)decode_data();

        for (uint8_t i = 0; i < DATA_SIZE; i++) {
            answer += (uint8_t)(coded[i] ^ decoded[i]);
        }
    }

    return answer;
}
