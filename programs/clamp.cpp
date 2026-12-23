#include <cstdint>

template <typename T>
constexpr T clamp(T v, T limit)
{
    return v > limit ? limit : v < -limit ? -limit : v;
}

template int32_t clamp(int32_t, int32_t);
