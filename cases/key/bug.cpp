#include <algorithm>
#include <iostream>
#include <string_view>

static int steps = 0;

bool opens(std::string_view guess, std::string_view key)
{
    return std::ranges::equal(guess, key, [](char one, char two) {
        ++steps;

        return one == two;
    });
}

int main(int argc, char** argv)
{
    const std::string_view key = argc > 1 ? argv[1] : "tulip42";

    for (const std::string_view guess : {"aaaaaaa", "taaaaaa", "tulaaaa"}) {
        steps = 0;
        opens(guess, key);
        std::cout << guess << ' ' << steps << " steps\n";
    }
}
