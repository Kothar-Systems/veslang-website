#include <array>
#include <cstdint>
#include <iostream>

class Flash {
public:
    void save(std::uint32_t)
    {
        if (used_bytes + record_bytes > sector_bytes) {
            sector ^= 1;
            ++erases[sector];
            used_bytes = 0;
        }

        used_bytes += record_bytes;
    }

    bool is_worn() const
    {
        return erases[sector] >= 10000;
    }

private:
    static constexpr std::uint32_t sector_bytes = 16384;
    static constexpr std::uint32_t record_bytes = 8;

    std::array<std::uint32_t, 2> erases{};
    std::uint32_t sector = 0;
    std::uint32_t used_bytes = 0;
};

int main()
{
    Flash flash;
    std::uint32_t total = 0;

    while (!flash.is_worn()) {
        ++total;
        flash.save(total);
    }

    std::cout << "day " << total / 86400 << ": the flash is worn out" << std::endl;
}
