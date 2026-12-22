#include <atomic>
#include <cstdint>
#include <iostream>

static std::atomic<std::uint32_t> sensor{0};

int main()
{
    std::cout << "heater on" << std::endl;
    while (!(sensor.load() & 1u)) {
    }
    std::cout << "heater off" << std::endl;
}
