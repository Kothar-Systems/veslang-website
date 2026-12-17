#include <stdio.h>

enum light { RED, AMBER, GREEN };

static enum light next(enum light l)
{
    switch (l) {
    case RED:
        return GREEN;
    case GREEN:
        return AMBER;
    }
    return RED;
}

int main(void)
{
    printf("%d\n", next(AMBER));
    return 0;
}
