#include <stdio.h>

static void switch_light(int is_on)
{
    puts(is_on ? "light on" : "light off");
}

int read_pulse(int sample)
{
    switch_light(1);

    if (sample == 0) {
        return 0;
    }

    switch_light(0);

    return sample;
}

int main(void)
{
    read_pulse(0);

    return 0;
}
