#include <charconv>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <unistd.h>

#include "inputs.h"

static char text[64];

template <typename Number, typename Bits>
static void write(Bits bits)
{
    Number value;
    std::memcpy(&value, &bits, sizeof value);
    *std::to_chars(text, text + sizeof text, value).ptr = '\0';
}

template <typename Number>
static uint64_t read(const char *from)
{
    Number value{};
    uint64_t found = 0;
    std::from_chars(from, from + std::strlen(from), value);
    std::memcpy(&found, &value, sizeof value);

    return found;
}

static constexpr bool runs(int job)
{
    return JOB == job || JOB == 7;
}

static uint64_t call(int i)
{
    uint64_t found = 0;

    if constexpr (runs(1))
        write<float>(singles[i]);
    if constexpr (runs(2))
        write<double>(doubles[i]);
    if constexpr (runs(3))
        write<uint64_t>(wholes[i]);
    if constexpr (runs(4))
        found += read<float>(single_texts[i]);
    if constexpr (runs(5))
        found += read<double>(double_texts[i]);
    if constexpr (runs(6))
        found += read<uint64_t>(whole_texts[i]);
    return found;
}

int main()
{
    static volatile uint64_t sink;

    for (int i = 0; i < COUNT; i++) {
        sink = call(i);
        __asm__ volatile("" : : "r"(text) : "memory");
#ifdef SHOW
        if (JOB > 3)
            write<uint64_t>(uint64_t{sink});
        std::strcat(text, "\n");
        ::write(1, text, std::strlen(text));
#endif
    }

    std::_Exit(0);
}
