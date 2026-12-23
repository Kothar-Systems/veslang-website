#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* a 2 byte length, 4 letters, and what sits after them */
static const uint8_t memory[64] = "\0\x20" "bird" "\n" "password: tulip42";

void reply(const uint8_t *packet, uint8_t *out)
{
    uint16_t claimed = packet[0] << 8 | packet[1];

    memcpy(out, packet + 2, claimed);
}

int main(void)
{
    uint8_t out[64] = { 0 };

    reply(memory, out);
    puts((const char *)out);

    return 0;
}
