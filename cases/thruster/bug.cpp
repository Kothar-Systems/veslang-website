#include <atomic>
#include <cstdint>
#include <iostream>

static std::atomic<std::uint32_t> sensor{0};

int main()
{
    std::cout << "thruster on" << std::endl;

    while (!(sensor.load() & 1u)) {
    }

    std::cout << "thruster off" << std::endl;
}
