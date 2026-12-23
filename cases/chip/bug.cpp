#include <array>
#include <cstdint>

extern volatile std::uint32_t stream_done;
void start_receive(std::uint8_t* to, std::uint16_t count);

static std::array<std::uint8_t, 64> frame;

std::uint8_t receive()
{
    start_receive(frame.data(), frame.size());
    const std::uint8_t last = frame[63];

    while (!stream_done) {
    }

    return last;
}
