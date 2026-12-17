void _start(void) {
    static const char m[] = "hello\n";
    long r;
    __asm__ volatile ("syscall" : "=a"(r) : "a"(1), "D"(1), "S"(m), "d"(6)
                      : "rcx", "r11", "memory");
    __asm__ volatile ("syscall" : : "a"(60), "D"(0) : "rcx", "r11", "memory");
    __builtin_unreachable();
}
