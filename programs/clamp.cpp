#include <cstdint>

template <typename T>
constexpr T clamp(T value, T limit)
{
    return value > limit ? limit : value < -limit ? -limit : value;
}

template int32_t clamp(int32_t, int32_t);
