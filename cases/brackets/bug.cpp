#include <iostream>
#include <string>
#include <string_view>

int depth(std::string_view text)
{
    if (text.empty() || text.front() != '[') {
        return 0;
    }
    const std::string name{text.substr(0, 40)};
    return depth(text.substr(1)) + (name.front() == '[' ? 1 : 0);
}

int main()
{
    const std::string text(1000000, '[');

    std::cout << "depth: " << depth(text) << '\n';
}
