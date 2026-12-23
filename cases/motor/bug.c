#include <stdio.h>

static int pin;

void run_motor(void)
{
    pin = 1;
}

void switch_lamp_off(void)
{
    pin = 0;
}

int main(void)
{
    run_motor();
    switch_lamp_off();
    printf("motor pin: %d\n", pin);

    return 0;
}
