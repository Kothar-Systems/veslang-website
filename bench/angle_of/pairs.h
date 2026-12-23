#define FIRST_STATE 0x123456789ABCDEF1u

/* A float of either sign with a size from 2^-7 up to 2^9. */
static float make_next_number(uint64_t *state)
{
    uint32_t bits;
    float value;

    *state = *state * 6364136223846793005u + 1442695040888963407u;
    bits = 0x3C000000 + ((uint32_t)(*state >> 32) & 0x07FFFFFF);
    memcpy(&value, &bits, sizeof value);

    return *state >> 63 ? -value : value;
}
