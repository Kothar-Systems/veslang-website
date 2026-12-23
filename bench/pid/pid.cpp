#include <stdint.h>

template <int32_t Limit>
static int32_t clamp(int32_t v)
{
    return v > Limit ? Limit : v < -Limit ? -Limit : v;
}

template <int32_t Kp, int32_t Ki, int32_t Kd>
class Pid {
public:
    int32_t drive(int32_t error)
    {
        integral = clamp<200000>(integral + error);

        int32_t out = (Kp * error + Ki * integral + Kd * (error - last)) >> 10;

        last = error;

        return clamp<4000>(out);
    }

private:
    int32_t integral = 0;
    int32_t last = 0;
};

class Motor {
public:
    int32_t position = 0;

    void run(int32_t drive)
    {
        velocity += (drive - velocity) >> 3;
        position = clamp<20000>(position + (velocity >> 4));
    }

private:
    int32_t velocity = 0;
};

extern "C" uint32_t bench(uint32_t reps)
{
    Pid<600, 10, 900> pid;
    Motor motor;
    uint32_t sum = 0;

    for (uint32_t r = 0; r < reps; r++) {
        int32_t target = r % 2 == 0 ? 8000 : -8000;

        for (uint8_t step = 0; step < 100; step++) {
            motor.run(pid.drive(target - motor.position));
            sum = sum * 31 + static_cast<uint32_t>(motor.position);
        }
    }

    return sum;
}
