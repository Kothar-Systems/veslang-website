#include <stdio.h>

enum command { STOP, FORWARD, BRAKE };

static int power = 200;

void apply_command(enum command command)
{
    switch (command) {
    case STOP:
        power = 0;
        break;
    case FORWARD:
        power = 200;
        break;
    }
}

int main(void)
{
    apply_command(BRAKE);
    printf("power: %d\n", power);

    return 0;
}
