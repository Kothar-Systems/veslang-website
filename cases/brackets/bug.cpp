#include <cstddef>
#include <iostream>
#include <string>
#include <string_view>

std::size_t skip(std::string_view text, std::size_t at)
{
    if (text[at++] != '[') {
        return at;
    }

    while (at < text.size() && text[at] != ']') {
        at = skip(text, at);
    }

    return at < text.size() ? at + 1 : at;
}

int main()
{
    const std::string text(10000000, '[');

    std::cout << "read " << skip(text, 0) << '\n';
}
