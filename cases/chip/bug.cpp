#include <array>
#include <cstdint>

extern volatile std::uint32_t is_stream_done;
void start_receive(std::uint8_t* target, std::uint16_t count);

static std::array<std::uint8_t, 64> frame;

std::uint8_t receive_byte()
{
    start_receive(frame.data(), frame.size());
    const std::uint8_t last_byte = frame[63];

    while (!is_stream_done) {
    }

    return last_byte;
}
