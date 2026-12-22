#include <cstdint>
#include <iostream>

int main()
{
    std::uint8_t axles = 0;

    for (int i = 0; i < 256; ++i) {
        ++axles;
    }
    std::cout << "axles: " << int{axles} << '\n';
}
