#include <stdint.h>

struct Fixed {
    int32_t raw;

    static constexpr Fixed whole(int32_t n)
    {
        return { n * 65536 };
    }

    Fixed operator+(Fixed other) const
    {
        return { raw + other.raw };
    }
};

template <uint8_t N>
struct Matrix {
    Fixed at[N][N];

    void product(const Matrix &a, const Matrix &b)
    {
        for (uint8_t i = 0; i < N; i++) {
            for (uint8_t j = 0; j < N; j++) {
                int64_t sum = 0;

                for (uint8_t k = 0; k < N; k++) {
                    sum += static_cast<int64_t>(a.at[i][k].raw) * b.at[k][j].raw;
                }

                at[i][j] = { static_cast<int32_t>(sum >> 16) };
            }
        }
    }
};

static Matrix<6> a;
static Matrix<6> b;
static Matrix<6> c;

extern "C" uint32_t bench(uint32_t reps)
{
    uint32_t sum = 0;

    for (uint8_t i = 0; i < 6; i++) {
        for (uint8_t j = 0; j < 6; j++) {
            a.at[i][j] = { ((i * 5 + j * 3) % 11 - 5) * 1800 };
            b.at[i][j] = Fixed::whole(i == j);
        }
    }

    for (uint32_t r = 0; r < reps; r++) {
        c.product(a, b);

        for (uint8_t i = 0; i < 6; i++) {
            for (uint8_t j = 0; j < 6; j++) {
                b.at[i][j] = c.at[i][j] + Fixed::whole(i == j);
                sum = sum * 31 + static_cast<uint32_t>(c.at[i][j].raw);
            }
        }
    }

    return sum;
}
