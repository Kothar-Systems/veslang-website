#include <stdbool.h>
#include <stdio.h>

static int steps;

bool opens_lock(const char *guess, const char *key)
{
    for (int i = 0; i < 7; i++) {
        steps++;

        if (guess[i] != key[i]) {
            return false;
        }
    }

    return true;
}

int main(int argc, char **argv)
{
    const char *key = argc > 1 ? argv[1] : "tulip42";
    const char *guesses[] = { "aaaaaaa", "taaaaaa", "tulaaaa" };

    for (int i = 0; i < 3; i++) {
        steps = 0;
        opens_lock(guesses[i], key);
        printf("%s %d steps\n", guesses[i], steps);
    }

    return 0;
}
