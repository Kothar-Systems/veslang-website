#include <stdint.h>

int32_t clamp(int32_t v, int32_t limit)
{
    if (v > limit) {
        return limit;
    }
    if (v < -limit) {
        return -limit;
    }
    return v;
}
