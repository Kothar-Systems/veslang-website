#include <stdio.h>

static void light(int on)
{
    puts(on ? "light on" : "light off");
}

int read_pulse(int sample)
{
    light(1);

    if (sample == 0) {
        return 0;
    }

    light(0);

    return sample;
}

int main(void)
{
    read_pulse(0);

    return 0;
}
