#include <cstdint>
#include <iostream>

static std::int32_t ticks = 0;

void count_tick_every_10ms()
{
    ++ticks;
}

int main()
{
    constexpr std::uint32_t calls = 2147483648u;

    for (std::uint32_t call = 0; call < calls; ++call) {
        count_tick_every_10ms();
    }

    std::cout << "day " << calls / 8640000 << ": ticks is " << ticks << '\n';
}
