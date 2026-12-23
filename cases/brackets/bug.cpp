#include <cstddef>
#include <iostream>
#include <string>
#include <string_view>

std::size_t skip_pair(std::string_view text, std::size_t place)
{
    if (text[place++] != '[') {
        return place;
    }

    while (place < text.size() && text[place] != ']') {
        place = skip_pair(text, place);
    }

    return place < text.size() ? place + 1 : place;
}

int main()
{
    const std::string text(10000000, '[');

    std::cout << "read " << skip_pair(text, 0) << '\n';
}
