#include <iostream>
#include <string_view>

static constexpr std::string_view key = "tulip42";

int main()
{
    std::cout << (std::string_view{"tulaaaa"} == key ? "open" : "shut") << '\n';
}
