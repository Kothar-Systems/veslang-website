#include <charconv>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <unistd.h>

#include "inputs.h"

static char text[64];

template <typename Number, typename Bits>
static void write_number(Bits bits)
{
    Number value;

    std::memcpy(&value, &bits, sizeof value);
    *std::to_chars(text, text + sizeof text, value).ptr = '\0';
}

template <typename Number>
static uint64_t read_number(const char *digits)
{
    Number value{};
    uint64_t bits = 0;

    std::from_chars(digits, digits + std::strlen(digits), value);
    std::memcpy(&bits, &value, sizeof value);

    return bits;
}

static constexpr bool is_chosen(int job)
{
    return JOB == job || JOB == 7;
}

static uint64_t run_chosen_jobs(int place)
{
    uint64_t bits = 0;

    if constexpr (is_chosen(1)) {
        write_number<float>(singles[place]);
    }

    if constexpr (is_chosen(2)) {
        write_number<double>(doubles[place]);
    }

    if constexpr (is_chosen(3)) {
        write_number<uint64_t>(wholes[place]);
    }

    if constexpr (is_chosen(4)) {
        bits += read_number<float>(single_texts[place]);
    }

    if constexpr (is_chosen(5)) {
        bits += read_number<double>(double_texts[place]);
    }

    if constexpr (is_chosen(6)) {
        bits += read_number<uint64_t>(whole_texts[place]);
    }

    return bits;
}

int main()
{
    static volatile uint64_t last_bits;

    for (int i = 0; i < COUNT; i++) {
        last_bits = run_chosen_jobs(i);
        __asm__ volatile("" : : "r"(text) : "memory");

#ifdef SHOW
        if (JOB > 3) {
            write_number<uint64_t>(uint64_t{last_bits});
        }

        std::strcat(text, "\n");
        write(1, text, std::strlen(text));
#endif
    }

    std::_Exit(0);
}
