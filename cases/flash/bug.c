#include <stdint.h>
#include <stdio.h>

enum { SECTOR_BYTES = 16384, RECORD_BYTES = 8, ERASES_IT_LASTS = 10000 };

static uint32_t erases[2];
static uint32_t sector;
static uint32_t used_bytes;
static uint32_t seconds;

/* Two sectors of an STM32F405, which lasts 10,000 erases. */
static void save_to_flash(uint32_t value)
{
    (void)value;

    if (used_bytes + RECORD_BYTES > SECTOR_BYTES) {
        sector ^= 1;
        erases[sector]++;
        used_bytes = 0;
    }

    used_bytes += RECORD_BYTES;
}

static uint32_t total;

void save_every_second(void)
{
    total++;
    save_to_flash(total);
}

int main(void)
{
    while (erases[sector] < ERASES_IT_LASTS) {
        save_every_second();
        seconds++;
    }

    printf("day %u: the flash is worn out\n", seconds / 86400);
}
