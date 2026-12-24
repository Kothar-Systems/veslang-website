#include <stdint.h>

template <int32_t Limit>
static int32_t limit_value(int32_t value)
{
    return value > Limit ? Limit : value < -Limit ? -Limit : value;
}

template <int32_t ProportionalGain, int32_t IntegralGain, int32_t DerivativeGain>
class Pid {
public:
    int32_t compute_drive(int32_t error)
    {
        integral = limit_value<200000>(integral + error);

        int32_t drive = (ProportionalGain * error + IntegralGain * integral
            + DerivativeGain * (error - last_error)) >> 10;

        last_error = error;

        return limit_value<4000>(drive);
    }

private:
    int32_t integral = 0;
    int32_t last_error = 0;
};

class Motor {
public:
    int32_t position = 0;

    void apply_drive(int32_t drive)
    {
        velocity += (drive - velocity) >> 3;
        position = limit_value<20000>(position + (velocity >> 4));
    }

private:
    int32_t velocity = 0;
};

extern "C" uint32_t bench(uint32_t rounds)
{
    Pid<600, 10, 900> pid;
    Motor motor;
    uint32_t answer = 0;

    for (uint32_t round = 0; round < rounds; round++) {
        int32_t target = round % 2 == 0 ? 8000 : -8000;

        for (uint8_t step = 0; step < 100; step++) {
            motor.apply_drive(pid.compute_drive(target - motor.position));
            answer = answer * 31 + static_cast<uint32_t>(motor.position);
        }
    }

    return answer;
}
