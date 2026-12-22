#include <stdbool.h>
#include <stdio.h>

static const char key[8] = "tulip42";
static int steps;

bool opens(const char *guess)
{
    for (int i = 0; i < 8; i++) {
        steps++;
        if (guess[i] != key[i]) {
            return false;
        }
    }
    return true;
}

int main(void)
{
    const char *guesses[] = { "aaaaaaa", "taaaaaa", "tulaaaa" };

    for (int i = 0; i < 3; i++) {
        steps = 0;
        opens(guesses[i]);
        printf("%s %d steps\n", guesses[i], steps);
    }
    return 0;
}
