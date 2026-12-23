/* The start, serial port and exit that the C, C++, Rust and Ada programs share. */

#include <stddef.h>
#include <stdint.h>

#ifndef REPS
#define REPS 1
#endif

#define REG(at) (*(volatile uint32_t *)(uintptr_t)(at))

uint32_t bench(uint32_t reps);

volatile uint32_t reps = REPS;

void *memcpy(void *to, const void *from, size_t n)
{
    uint8_t *t = to;
    const uint8_t *f = from;

    while (n--) {
        *t++ = *f++;
    }

    return to;
}

void *memmove(void *to, const void *from, size_t n)
{
    uint8_t *t = to;
    const uint8_t *f = from;

    if (t < f) {
        return memcpy(to, from, n);
    }

    while (n--) {
        t[n] = f[n];
    }

    return to;
}

void *memset(void *to, int v, size_t n)
{
    uint8_t *t = to;

    while (n--) {
        *t++ = (uint8_t)v;
    }

    return to;
}

#if defined(__arm__)
void __aeabi_memcpy(void *to, const void *from, size_t n)
{
    memcpy(to, from, n);
}

void __aeabi_memclr(void *to, size_t n)
{
    memset(to, 0, n);
}

void __aeabi_memcpy4(void *, const void *, size_t) __attribute__((alias("__aeabi_memcpy")));
void __aeabi_memcpy8(void *, const void *, size_t) __attribute__((alias("__aeabi_memcpy")));
void __aeabi_memclr4(void *, size_t) __attribute__((alias("__aeabi_memclr")));
void __aeabi_memclr8(void *, size_t) __attribute__((alias("__aeabi_memclr")));
#endif

#if defined(LINUX)

static long call(long n, long a, long b, long c)
{
#if defined(__x86_64__)
    __asm__ volatile("syscall" : "+a"(n) : "D"(a), "S"(b), "d"(c) : "rcx", "r11", "memory");

    return n;
#elif defined(__i386__)
    __asm__ volatile("int $0x80" : "+a"(n) : "b"(a), "c"(b), "d"(c) : "memory");

    return n;
#elif defined(__aarch64__)
    register long x8 __asm__("x8") = n;
    register long x0 __asm__("x0") = a;
    register long x1 __asm__("x1") = b;
    register long x2 __asm__("x2") = c;
    __asm__ volatile("svc 0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2) : "memory");

    return x0;
#elif defined(__arm__)
    register long r0 __asm__("r0") = a;
    register long r1 __asm__("r1") = b;
    register long r2 __asm__("r2") = c;
    __asm__ volatile(
        "push {r7}\n mov r7, %3\n svc 0\n pop {r7}" : "+r"(r0) : "r"(r1), "r"(r2), "r"(n) : "memory"
    );

    return r0;
#else
    register long a7 __asm__("a7") = n;
    register long a0 __asm__("a0") = a;
    register long a1 __asm__("a1") = b;
    register long a2 __asm__("a2") = c;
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

static void put(const char *text, uint8_t n)
{
    call(WRITE, 1, (long)text, n);
}

static void stop(void)
{
    call(EXIT, 0, 0, 0);

    for (;;) {
    }
}

#else

#if defined(__AVR__)
#define AT(a) (*(volatile uint8_t *)(a))
#define SETUP() (AT(0xC1) = 8)
#define PUT(c) do { while (!(AT(0xC0) & 32)) { } AT(0xC6) = (uint8_t)(c); } while (0)
#elif defined(NRF51)
#define SETUP() do { REG(0x40002500) = 4; REG(0x40002008) = 1; } while (0)
#define PUT(c) do { REG(0x4000211C) = 0; REG(0x4000251C) = (uint8_t)(c); \
    while (!REG(0x4000211C)) { } } while (0)
#elif defined(STM32F1)
#define SETUP() do { REG(0x40021018) |= 0x4004; \
    REG(0x40010804) = (REG(0x40010804) & 0xFFFFFF0F) | 0x90; \
    REG(0x40013808) = 69; REG(0x4001380C) = 0x2008; } while (0)
#define PUT(c) do { while (!(REG(0x40013800) & 0x80)) { } \
    REG(0x40013804) = (uint8_t)(c); } while (0)
#elif defined(STM32F4)
#define SETUP() do { REG(0x40023830) |= 1; REG(0x40023844) |= 0x10; \
    REG(0x40020000) = (REG(0x40020000) & ~0xC0000u) | 0x80000; \
    REG(0x40020024) = (REG(0x40020024) & ~0xF0u) | 0x70; \
    REG(0x40011008) = 139; REG(0x4001100C) = 0x2008; } while (0)
#define PUT(c) do { while (!(REG(0x40011000) & 0x80)) { } \
    REG(0x40011004) = (uint8_t)(c); } while (0)
#elif defined(CMSDK)
#define SETUP() do { REG(CMSDK + 0x10) = 16; REG(CMSDK + 8) = 1; } while (0)
#define PUT(c) do { while (REG(CMSDK + 4) & 1) { } REG(CMSDK) = (uint8_t)(c); } while (0)
#elif defined(SIFIVE)
#define SETUP() (REG(0x10013008) = 1)
#define PUT(c) do { while (REG(0x10013000) >> 31) { } REG(0x10013000) = (uint8_t)(c); } while (0)
#elif defined(NS16550)
#define SETUP() ((void)0)
#define UART8(a) (*(volatile uint8_t *)(NS16550 + (a)))
#define PUT(c) do { while (!(UART8(5) & 32)) { } UART8(0) = (uint8_t)(c); } while (0)
#elif defined(PL011)
#define SETUP() do { REG(PL011 + 0x30) = 0; \
    REG(RASPI + 4) = (REG(RASPI + 4) & 0xFFFC0FFF) | 0x24000; REG(PL011 + 0x24) = 26; \
    REG(PL011 + 0x28) = 3; REG(PL011 + 0x2C) = 0x70; REG(PL011 + 0x30) = 0x301; } while (0)
#define PUT(c) do { while (REG(PL011 + 0x18) & 32) { } REG(PL011) = (uint8_t)(c); } while (0)
#elif defined(CADENCE)
#define SETUP() do { REG(CADENCE) = 3; REG(CADENCE + 4) = 0x20; REG(CADENCE + 0x18) = 62; \
    REG(CADENCE + 0x34) = 6; REG(CADENCE) = 0x14; } while (0)
#define PUT(c) do { while (REG(CADENCE + 0x2C) & 16) { } \
    REG(CADENCE + 0x30) = (uint8_t)(c); } while (0)
#endif

static void put(const char *text, uint8_t n)
{
    SETUP();

    for (uint8_t i = 0; i < n; i++) {
        PUT(text[i]);
    }
}

static void stop(void)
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

static void show(uint32_t v)
{
    char line[9];

    for (uint8_t i = 0; i < 8; i++) {
        uint8_t digit = (uint8_t)(v >> (28 - i * 4)) & 15;
        line[i] = (char)(digit < 10 ? digit + '0' : digit + 'A' - 10);
    }

    line[8] = '\n';
    put(line, 9);
}

void rust_eh_personality(void)
{
}

void __gnat_last_chance_handler(const char *place, int line)
{
    (void)place;
    (void)line;
    stop();
}

#if defined(LINUX)

__attribute__((used)) void run(void)
{
    show(bench(reps));
    stop();
}

#if defined(__x86_64__)
__asm__(".globl _start\n_start: call run");
#elif defined(__i386__)
__asm__(".globl _start\n_start: call run");
#elif defined(__aarch64__)
__asm__(".globl _start\n_start: bl run");
#elif defined(__arm__)
__asm__(".syntax unified\n.thumb\n.globl _start\n.thumb_func\n_start: bl run");
#else
__asm__(
    ".globl _start\n_start:\n.option push\n.option norelax\nla gp, __global_pointer$\n"
    ".option pop\ncall run"
);
#endif

#else

extern uint8_t data_start[], data_end[], data_from[], bss_start[], bss_end[], stack_top[];

__attribute__((used)) void run(void)
{
#if !defined(__AVR__)
    const uint8_t *from = data_from;

    for (uint8_t *to = data_start; to < data_end; to++) {
        *to = *from++;
    }

    for (uint8_t *to = bss_start; to < bss_end; to++) {
        *to = 0;
    }
#endif
    show(bench(reps));
    stop();
}

#if defined(__AVR__)
__asm__(
    ".section .start,\"ax\"\n.globl _start\n_start:\n"
    "clr r1\nldi r28, lo8(stack_top)\nldi r29, hi8(stack_top)\nout 0x3E, r29\nout 0x3D, r28\n"
    "ldi r26, lo8(data_start)\nldi r27, hi8(data_start)\n"
    "ldi r30, lo8(data_from)\nldi r31, hi8(data_from)\nldi r18, hi8(data_end)\n"
    "rjmp 2f\n1: lpm r0, Z+\nst X+, r0\n2: cpi r26, lo8(data_end)\ncpc r27, r18\nbrne 1b\n"
    "ldi r18, hi8(bss_end)\nrjmp 4f\n3: st X+, r1\n4: cpi r26, lo8(bss_end)\ncpc r27, r18\n"
    "brne 3b\nrjmp run\n.text\n"
);
#elif defined(__ARM_ARCH_PROFILE) && __ARM_ARCH_PROFILE == 'M'
__attribute__((section(".start"), used)) static const void *const vectors[2] = {
    stack_top, (const void *)run,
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
    "ldr sp, =stack_top\nldr r0, =run\nbx r0\n.ltorg\n.text\n"
);
#elif defined(__aarch64__)
__asm__(
    ".section .start,\"ax\"\n.globl _start\n_start:\n"
    "mrs x0, mpidr_el1\nand x0, x0, #3\n1: cbnz x0, 1b\n"
    "ldr x0, =stack_top\nmov sp, x0\nb run\n.ltorg\n.text\n"
);
#else
__asm__(
    ".section .start,\"ax\"\n.globl _start\n_start:\n"
    ".option push\n.option norelax\nla gp, __global_pointer$\n.option pop\n"
    "la sp, stack_top\nj run\n.text\n"
);
#endif

#endif
