#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* a 2 byte length, 4 letters, and what sits after them */
static const uint8_t memory[64] = "\0\x20" "bird" "\n" "password: tulip42";

void write_reply(const uint8_t *packet, uint8_t *reply)
{
    uint16_t claimed = packet[0] << 8 | packet[1];

    memcpy(reply, packet + 2, claimed);
}

int main(void)
{
    uint8_t reply[64] = { 0 };

    write_reply(memory, reply);
    puts((const char *)reply);

    return 0;
}
