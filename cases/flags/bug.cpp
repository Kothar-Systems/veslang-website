#include <cstdint>
#include <iostream>

bool ready(std::uint8_t flags)
{
    return flags & 0x80 != 0;
}

int main()
{
    std::cout << "ready: " << (ready(0x80) ? "yes" : "no") << '\n';
}
