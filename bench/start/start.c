/* The start, serial port and exit that the C, C++, Rust and Ada programs share. */

#include <stddef.h>
#include <stdint.h>

#ifndef REPS
#define REPS 1
#endif

#define REGISTER(address) (*(volatile uint32_t *)(uintptr_t)(address))

uint32_t bench(uint32_t rounds);

volatile uint32_t rounds = REPS;

void *memcpy(void *target, const void *source, size_t size)
{
    uint8_t *target_byte = target;
    const uint8_t *source_byte = source;

    while (size--) {
        *target_byte++ = *source_byte++;
    }

    return target;
}

void *memmove(void *target, const void *source, size_t size)
{
    uint8_t *target_bytes = target;
    const uint8_t *source_bytes = source;

    if (target_bytes < source_bytes) {
        return memcpy(target, source, size);
    }

    while (size--) {
        target_bytes[size] = source_bytes[size];
    }

    return target;
}

void *memset(void *target, int value, size_t size)
{
    uint8_t *target_byte = target;

    while (size--) {
        *target_byte++ = (uint8_t)value;
    }

    return target;
}

#if defined(__arm__)
void __aeabi_memcpy(void *target, const void *source, size_t size)
{
    memcpy(target, source, size);
}

void __aeabi_memclr(void *target, size_t size)
{
    memset(target, 0, size);
}

void __aeabi_memcpy4(void *, const void *, size_t) __attribute__((alias("__aeabi_memcpy")));
void __aeabi_memcpy8(void *, const void *, size_t) __attribute__((alias("__aeabi_memcpy")));
void __aeabi_memclr4(void *, size_t) __attribute__((alias("__aeabi_memclr")));
void __aeabi_memclr8(void *, size_t) __attribute__((alias("__aeabi_memclr")));
#endif

#if defined(LINUX)

static long call_system(long number, long first, long second, long third)
{
#if defined(__x86_64__)
    __asm__ volatile(
        "syscall"
        : "+a"(number)
        : "D"(first), "S"(second), "d"(third)
        : "rcx", "r11", "memory"
    );

    return number;
#elif defined(__i386__)
    __asm__ volatile(
        "int $0x80"
        : "+a"(number)
        : "b"(first), "c"(second), "d"(third)
        : "memory"
    );

    return number;
#elif defined(__aarch64__)
    register long x8 __asm__("x8") = number;
    register long x0 __asm__("x0") = first;
    register long x1 __asm__("x1") = second;
    register long x2 __asm__("x2") = third;

    __asm__ volatile("svc 0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2) : "memory");

    return x0;
#elif defined(__arm__)
    register long r0 __asm__("r0") = first;
    register long r1 __asm__("r1") = second;
    register long r2 __asm__("r2") = third;

    __asm__ volatile(
        "push {r7}\n mov r7, %3\n svc 0\n pop {r7}"
        : "+r"(r0)
        : "r"(r1), "r"(r2), "r"(number)
        : "memory"
    );

    return r0;
#else
    register long a7 __asm__("a7") = number;
    register long a0 __asm__("a0") = first;
    register long a1 __asm__("a1") = second;
    register long a2 __asm__("a2") = third;

    __asm__ volatile("ecall" : "+r"(a0) : "r"(a7), "r"(a1), "r"(a2) : "memory");

    return a0;
#endif
}

#if defined(__x86_64__)
#define WRITE 1
#define EXIT 60
#elif defined(__i386__) || defined(__arm__)
#define WRITE 4
#define EXIT 1
#else
#define WRITE 64
#define EXIT 93
#endif

static void write_text(const char *text, uint8_t size)
{
    call_system(WRITE, 1, (long)text, size);
}

static void stop_program(void)
{
    call_system(EXIT, 0, 0, 0);

    for (;;) {
    }
}

#else

#if defined(__AVR__)
#define REGISTER_8(address) (*(volatile uint8_t *)(address))
#define SET_UP_PORT() (REGISTER_8(0xC1) = 8)
#define SEND_BYTE(byte) \
    do { \
        while (!(REGISTER_8(0xC0) & 32)) { \
        } \
\
        REGISTER_8(0xC6) = (uint8_t)(byte); \
    } while (0)
#elif defined(NRF51)
#define SET_UP_PORT() \
    do { \
        REGISTER(0x40002500) = 4; \
        REGISTER(0x40002008) = 1; \
    } while (0)
#define SEND_BYTE(byte) \
    do { \
        REGISTER(0x4000211C) = 0; \
        REGISTER(0x4000251C) = (uint8_t)(byte); \
\
        while (!REGISTER(0x4000211C)) { \
        } \
    } while (0)
#elif defined(STM32F1)
#define SET_UP_PORT() \
    do { \
        REGISTER(0x40021018) |= 0x4004; \
        REGISTER(0x40010804) = (REGISTER(0x40010804) & 0xFFFFFF0F) | 0x90; \
        REGISTER(0x40013808) = 69; \
        REGISTER(0x4001380C) = 0x2008; \
    } while (0)
#define SEND_BYTE(byte) \
    do { \
        while (!(REGISTER(0x40013800) & 0x80)) { \
        } \
\
        REGISTER(0x40013804) = (uint8_t)(byte); \
    } while (0)
#elif defined(STM32F4)
#define SET_UP_PORT() \
    do { \
        REGISTER(0x40023830) |= 1; \
        REGISTER(0x40023844) |= 0x10; \
        REGISTER(0x40020000) = (REGISTER(0x40020000) & ~0xC0000u) | 0x80000; \
        REGISTER(0x40020024) = (REGISTER(0x40020024) & ~0xF0u) | 0x70; \
        REGISTER(0x40011008) = 139; \
        REGISTER(0x4001100C) = 0x2008; \
    } while (0)
#define SEND_BYTE(byte) \
    do { \
        while (!(REGISTER(0x40011000) & 0x80)) { \
        } \
\
        REGISTER(0x40011004) = (uint8_t)(byte); \
    } while (0)
#elif defined(CMSDK)
#define SET_UP_PORT() \
    do { \
        REGISTER(CMSDK + 0x10) = 16; \
        REGISTER(CMSDK + 8) = 1; \
    } while (0)
#define SEND_BYTE(byte) \
    do { \
        while (REGISTER(CMSDK + 4) & 1) { \
        } \
\
        REGISTER(CMSDK) = (uint8_t)(byte); \
    } while (0)
#elif defined(SIFIVE)
#define SET_UP_PORT() (REGISTER(0x10013008) = 1)
#define SEND_BYTE(byte) \
    do { \
        while (REGISTER(0x10013000) >> 31) { \
        } \
\
        REGISTER(0x10013000) = (uint8_t)(byte); \
    } while (0)
#elif defined(NS16550)
#define SET_UP_PORT() ((void)0)
#define PORT_REGISTER(offset) (*(volatile uint8_t *)(NS16550 + (offset)))
#define SEND_BYTE(byte) \
    do { \
        while (!(PORT_REGISTER(5) & 32)) { \
        } \
\
        PORT_REGISTER(0) = (uint8_t)(byte); \
    } while (0)
#elif defined(PL011)
#define SET_UP_PORT() \
    do { \
        REGISTER(PL011 + 0x30) = 0; \
        REGISTER(RASPI + 4) = (REGISTER(RASPI + 4) & 0xFFFC0FFF) | 0x24000; \
        REGISTER(PL011 + 0x24) = 26; \
        REGISTER(PL011 + 0x28) = 3; \
        REGISTER(PL011 + 0x2C) = 0x70; \
        REGISTER(PL011 + 0x30) = 0x301; \
    } while (0)
#define SEND_BYTE(byte) \
    do { \
        while (REGISTER(PL011 + 0x18) & 32) { \
        } \
\
        REGISTER(PL011) = (uint8_t)(byte); \
    } while (0)
#elif defined(CADENCE)
#define SET_UP_PORT() \
    do { \
        REGISTER(CADENCE) = 3; \
        REGISTER(CADENCE + 4) = 0x20; \
        REGISTER(CADENCE + 0x18) = 62; \
        REGISTER(CADENCE + 0x34) = 6; \
        REGISTER(CADENCE) = 0x14; \
    } while (0)
#define SEND_BYTE(byte) \
    do { \
        while (REGISTER(CADENCE + 0x2C) & 16) { \
        } \
\
        REGISTER(CADENCE + 0x30) = (uint8_t)(byte); \
    } while (0)
#endif

static void write_text(const char *text, uint8_t size)
{
    SET_UP_PORT();

    for (uint8_t i = 0; i < size; i++) {
        SEND_BYTE(text[i]);
    }
}

static void stop_program(void)
{
#if defined(__ARM_ARCH_PROFILE) && __ARM_ARCH_PROFILE == 'M'
    register uint32_t r0 __asm__("r0") = 0x18;
    register uint32_t r1 __asm__("r1") = 0x20026;

    __asm__ volatile("bkpt 0xAB" : : "r"(r0), "r"(r1));
#endif

    for (;;) {
    }
}

#endif

static void show_answer(uint32_t answer)
{
    char line[9];

    for (uint8_t i = 0; i < 8; i++) {
        uint8_t digit = (uint8_t)(answer >> (28 - i * 4)) & 15;

        line[i] = (char)(digit < 10 ? digit + '0' : digit + 'A' - 10);
    }

    line[8] = '\n';
    write_text(line, 9);
}

void rust_eh_personality(void)
{
}

void __gnat_last_chance_handler(const char *place, int line)
{
    (void)place;
    (void)line;
    stop_program();
}

#if defined(LINUX)

__attribute__((used)) void run_benchmark(void)
{
    show_answer(bench(rounds));
    stop_program();
}

#if defined(__x86_64__)
__asm__(".globl _start\n_start: call run_benchmark");
#elif defined(__i386__)
__asm__(".globl _start\n_start: call run_benchmark");
#elif defined(__aarch64__)
__asm__(".globl _start\n_start: bl run_benchmark");
#elif defined(__arm__)
__asm__(".syntax unified\n.thumb\n.globl _start\n.thumb_func\n_start: bl run_benchmark");
#else
__asm__(
    ".globl _start\n_start:\n.option push\n.option norelax\nla gp, __global_pointer$\n"
    ".option pop\ncall run_benchmark"
);
#endif

#else

extern uint8_t data_start[];
extern uint8_t data_end[];
extern uint8_t data_from[];
extern uint8_t bss_start[];
extern uint8_t bss_end[];
extern uint8_t stack_top[];

__attribute__((used)) void run_benchmark(void)
{
#if !defined(__AVR__)
    const uint8_t *source = data_from;

    for (uint8_t *target = data_start; target < data_end; target++) {
        *target = *source++;
    }

    for (uint8_t *target = bss_start; target < bss_end; target++) {
        *target = 0;
    }
#endif

    show_answer(bench(rounds));
    stop_program();
}

#if defined(__AVR__)
__asm__(
    ".section .start,\"ax\"\n.globl _start\n_start:\n"
    "clr r1\nldi r28, lo8(stack_top)\nldi r29, hi8(stack_top)\nout 0x3E, r29\nout 0x3D, r28\n"
    "ldi r26, lo8(data_start)\nldi r27, hi8(data_start)\n"
    "ldi r30, lo8(data_from)\nldi r31, hi8(data_from)\nldi r18, hi8(data_end)\n"
    "rjmp 2f\n1: lpm r0, Z+\nst X+, r0\n2: cpi r26, lo8(data_end)\ncpc r27, r18\nbrne 1b\n"
    "ldi r18, hi8(bss_end)\nrjmp 4f\n3: st X+, r1\n4: cpi r26, lo8(bss_end)\ncpc r27, r18\n"
    "brne 3b\nrjmp run_benchmark\n.text\n"
);
#elif defined(__ARM_ARCH_PROFILE) && __ARM_ARCH_PROFILE == 'M'
__attribute__((section(".start"), used)) static const void *const vectors[2] = {
    stack_top, (const void *)run_benchmark,
};
#elif defined(__arm__)
__asm__(
    ".section .start,\"ax\"\n.syntax unified\n.arm\n.globl _start\n_start:\n"
#if !defined(__ARM_ARCH_8R__)
    "mrc p15, 0, r0, c0, c0, 5\nands r0, r0, #3\n1: bne 1b\n"
#endif
#if defined(FPU)
    "mrc p15, 0, r0, c1, c0, 2\norr r0, r0, #0xF00000\nmcr p15, 0, r0, c1, c0, 2\nisb\n"
    "mov r0, #0x40000000\nvmsr fpexc, r0\n"
#endif
    "ldr sp, =stack_top\nldr r0, =run_benchmark\nbx r0\n.ltorg\n.text\n"
);
#elif defined(__aarch64__)
__asm__(
    ".section .start,\"ax\"\n.globl _start\n_start:\n"
    "mrs x0, mpidr_el1\nand x0, x0, #3\n1: cbnz x0, 1b\n"
    "ldr x0, =stack_top\nmov sp, x0\nb run_benchmark\n.ltorg\n.text\n"
);
#else
__asm__(
    ".section .start,\"ax\"\n.globl _start\n_start:\n"
    ".option push\n.option norelax\nla gp, __global_pointer$\n.option pop\n"
    "la sp, stack_top\nj run_benchmark\n.text\n"
);
#endif

#endif
