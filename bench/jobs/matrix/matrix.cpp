#include <stdint.h>

struct Fixed {
    int32_t raw;

    static constexpr Fixed from_whole(int32_t number)
    {
        return { number * 65536 };
    }

    Fixed operator+(Fixed other) const
    {
        return { raw + other.raw };
    }
};

template <uint8_t Side>
struct Matrix {
    Fixed cells[Side][Side];

    void set_product(const Matrix &left, const Matrix &right)
    {
        for (uint8_t i = 0; i < Side; i++) {
            for (uint8_t j = 0; j < Side; j++) {
                int64_t dot_product = 0;

                for (uint8_t k = 0; k < Side; k++) {
                    dot_product += static_cast<int64_t>(left.cells[i][k].raw)
                        * right.cells[k][j].raw;
                }

                cells[i][j] = { static_cast<int32_t>(dot_product >> 16) };
            }
        }
    }
};

static Matrix<6> left;
static Matrix<6> right;
static Matrix<6> product;

extern "C" uint32_t bench(uint32_t rounds)
{
    uint32_t answer = 0;

    for (uint8_t i = 0; i < 6; i++) {
        for (uint8_t j = 0; j < 6; j++) {
            left.cells[i][j] = { ((i * 5 + j * 3) % 11 - 5) * 1800 };
            right.cells[i][j] = Fixed::from_whole(i == j);
        }
    }

    for (uint32_t round = 0; round < rounds; round++) {
        product.set_product(left, right);

        for (uint8_t i = 0; i < 6; i++) {
            for (uint8_t j = 0; j < 6; j++) {
                right.cells[i][j] = product.cells[i][j] + Fixed::from_whole(i == j);
                answer = answer * 31 + static_cast<uint32_t>(product.cells[i][j].raw);
                left.cells[i][j] = { static_cast<int32_t>(answer & 0x3FFF) - 0x2000 };
            }
        }
    }

    return answer;
}
