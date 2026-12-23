#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "sim_avr.h"
#include "sim_elf.h"
#include "avr_uart.h"

static char text[64];
static int length;

static void on_byte(struct avr_irq_t *irq, uint32_t value, void *data)
{
    if (length < 63)
        text[length++] = (char)value;
}
static void quiet(avr_t *avr, const int level, const char *format, va_list list) { }

int main(int argc, char **argv)
{
    avr_global_logger_set(quiet);
    avr_t *avr = avr_make_mcu_by_name(argv[1]);
    avr_init(avr);
    avr->frequency = 16000000;
    FILE *f = fopen(argv[2], "rb");

    if (!f)
        return 1;
    unsigned char head[4] = { 0 };
    fread(head, 1, 4, f);

    if (!memcmp(head, "\177ELF", 4)) {
        elf_firmware_t firmware = { 0 };
        elf_read_firmware(argv[2], &firmware);
        firmware.frequency = 16000000;
        avr_load_firmware(avr, &firmware);
    } else {
        rewind(f);
        static uint8_t code[262144];
        size_t n = fread(code, 1, sizeof code, f);
        avr_loadcode(avr, code, n, 0);
        avr->codeend = avr->flashend;
    }

    uint32_t flags = 0;
    avr_ioctl(avr, AVR_IOCTL_UART_GET_FLAGS('0'), &flags);
    flags &= ~(AVR_UART_FLAG_STDIO | AVR_UART_FLAG_POLL_SLEEP);
    avr_ioctl(avr, AVR_IOCTL_UART_SET_FLAGS('0'), &flags);
    avr_irq_register_notify(
        avr_io_getirq(avr, AVR_IOCTL_UART_GETIRQ('0'), UART_IRQ_OUTPUT), on_byte, NULL);
    unsigned long long most = 4000000000ull;

    while (length < 9 && avr->cycle < most) {
        int state = avr_run(avr);

        if (state == cpu_Done || state == cpu_Crashed)
            break;
    }

    printf("%.8s %llu\n", text, (unsigned long long)avr->cycle);

    return 0;
}
