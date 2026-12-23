#include <cstdint>

template <typename Number>
constexpr Number clamp(Number value, Number limit)
{
    return value > limit ? limit : value < -limit ? -limit : value;
}

template int32_t clamp(int32_t, int32_t);
