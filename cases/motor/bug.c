#include <stdio.h>

static int pin;

void run_motor(void)
{
    pin = 1;
}

void lamp_off(void)
{
    pin = 0;
}

int main(void)
{
    run_motor();
    lamp_off();
    printf("motor pin: %d\n", pin);

    return 0;
}
