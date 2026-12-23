#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "sim_avr.h"
#include "sim_elf.h"
#include "avr_uart.h"

static char text[64];
static int length;

static void keep_byte(struct avr_irq_t *line, uint32_t value, void *data)
{
    if (length < 63) {
        text[length++] = (char)value;
    }
}

static void drop_message(avr_t *chip, const int level, const char *format, va_list list)
{
}

int main(int argc, char **argv)
{
    avr_global_logger_set(drop_message);

    avr_t *chip = avr_make_mcu_by_name(argv[1]);

    avr_init(chip);
    chip->frequency = 16000000;

    FILE *file = fopen(argv[2], "rb");

    if (!file) {
        return 1;
    }

    unsigned char head[4] = { 0 };

    fread(head, 1, 4, file);

    if (!memcmp(head, "\177ELF", 4)) {
        elf_firmware_t firmware = { 0 };

        elf_read_firmware(argv[2], &firmware);
        firmware.frequency = 16000000;
        avr_load_firmware(chip, &firmware);
    } else {
        static uint8_t code[262144];

        rewind(file);

        size_t size = fread(code, 1, sizeof code, file);

        avr_loadcode(chip, code, size, 0);
        chip->codeend = chip->flashend;
    }

    uint32_t flags = 0;

    avr_ioctl(chip, AVR_IOCTL_UART_GET_FLAGS('0'), &flags);
    flags &= ~(AVR_UART_FLAG_STDIO | AVR_UART_FLAG_POLL_SLEEP);
    avr_ioctl(chip, AVR_IOCTL_UART_SET_FLAGS('0'), &flags);

    avr_irq_register_notify(
        avr_io_getirq(chip, AVR_IOCTL_UART_GETIRQ('0'), UART_IRQ_OUTPUT),
        keep_byte,
        NULL
    );

    unsigned long long most_cycles = 4000000000ull;

    while (length < 9 && chip->cycle < most_cycles) {
        int state = avr_run(chip);

        if (state == cpu_Done || state == cpu_Crashed) {
            break;
        }
    }

    printf("%.8s %llu\n", text, (unsigned long long)chip->cycle);

    return 0;
}
