#include <array>
#include <cstdint>
#include <iostream>
#include <span>
#include <string>

static const std::array<char, 64> memory = {"\x20" "bird\npassword: tulip42"};

std::string make_reply(std::span<const char> message, std::uint8_t claimed)
{
    const auto letters = message.first(claimed);

    return {letters.begin(), letters.end()};
}

int main()
{
    const std::span<const char> packet{memory.data() + 1, 4};

    std::cout << make_reply(packet, static_cast<std::uint8_t>(memory[0])).c_str() << '\n';
}
