#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void read_name(char *name, const char *text)
{
    snprintf(name, 64, "%.16s", text);
}

int depth(const char *text)
{
    char name[64];

    if (*text != '[') {
        return 0;
    }
    read_name(name, text);
    return depth(text + 1) + (name[0] == '[');
}

int main(void)
{
    char *text = calloc(1000001, 1);

    memset(text, '[', 1000000);
    printf("depth: %d\n", depth(text));
    free(text);
    return 0;
}
