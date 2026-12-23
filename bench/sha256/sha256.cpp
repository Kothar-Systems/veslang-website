#include <stdint.h>

static constexpr uint32_t k[64] = {
    0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5, 0x3956C25B, 0x59F111F1, 0x923F82A4, 0xAB1C5ED5,
    0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3, 0x72BE5D74, 0x80DEB1FE, 0x9BDC06A7, 0xC19BF174,
    0xE49B69C1, 0xEFBE4786, 0x0FC19DC6, 0x240CA1CC, 0x2DE92C6F, 0x4A7484AA, 0x5CB0A9DC, 0x76F988DA,
    0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7, 0xC6E00BF3, 0xD5A79147, 0x06CA6351, 0x14292967,
    0x27B70A85, 0x2E1B2138, 0x4D2C6DFC, 0x53380D13, 0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85,
    0xA2BFE8A1, 0xA81A664B, 0xC24B8B70, 0xC76C51A3, 0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070,
    0x19A4C116, 0x1E376C08, 0x2748774C, 0x34B0BCB5, 0x391C0CB3, 0x4ED8AA4A, 0x5B9CCA4F, 0x682E6FF3,
    0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208, 0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7, 0xC67178F2,
};

template <int N>
static constexpr uint32_t rotr(uint32_t x)
{
    return x >> N | x << (32 - N);
}

class Sha256 {
public:
    uint32_t w[64];

    const uint32_t (&digest() const)[8]
    {
        return h;
    }

    void block()
    {
        for (uint8_t i = 16; i < 64; i++) {
            w[i] = w[i - 16] + mix<7, 18, 3>(w[i - 15]) + w[i - 7] + mix<17, 19, 10>(w[i - 2]);
        }

        uint32_t v[8];

        for (uint8_t i = 0; i < 8; i++) {
            v[i] = start[i];
        }

        auto &[a, b, c, d, e, f, g, last] = v;

        for (uint8_t i = 0; i < 64; i++) {
            uint32_t choose = (e & f) ^ (~e & g);
            uint32_t t = last + turn<6, 11, 25>(e) + choose + k[i] + w[i];
            uint32_t major = (a & b) ^ (a & c) ^ (b & c);

            last = g;
            g = f;
            f = e;
            e = d + t;
            d = c;
            c = b;
            b = a;
            a = t + turn<2, 13, 22>(b) + major;
        }

        for (uint8_t i = 0; i < 8; i++) {
            h[i] = start[i] + v[i];
        }
    }

private:
    static constexpr uint32_t start[8] = {
        0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A,
        0x510E527F, 0x9B05688C, 0x1F83D9AB, 0x5BE0CD19,
    };

    uint32_t h[8];

    template <int A, int B, int C>
    static uint32_t turn(uint32_t x)
    {
        return rotr<A>(x) ^ rotr<B>(x) ^ rotr<C>(x);
    }

    template <int A, int B, int C>
    static uint32_t mix(uint32_t x)
    {
        return rotr<A>(x) ^ rotr<B>(x) ^ x >> C;
    }
};

static Sha256 sha;

extern "C" uint32_t bench(uint32_t reps)
{
    for (uint32_t r = 0; r < reps; r++) {
        for (uint8_t i = 0; i < 8; i++) {
            sha.w[i] = sha.digest()[i];
            sha.w[i + 8] = 0;
        }

        sha.w[8] = 0x80000000;
        sha.w[15] = 256;
        sha.block();
    }

    return sha.digest()[0];
}
