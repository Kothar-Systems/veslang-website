#include <cstdint>
#include <iostream>

bool is_ready(std::uint8_t flags)
{
    return flags & 0x80 != 0;
}

int main()
{
    std::cout << "ready: " << (is_ready(0x80) ? "yes" : "no") << '\n';
}
