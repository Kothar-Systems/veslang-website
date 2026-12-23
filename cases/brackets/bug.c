#include <stdio.h>
#include <stdlib.h>
#include <string.h>

const char *skip_pair(const char *text)
{
    if (*text++ != '[') {
        return text;
    }

    while (*text && *text != ']') {
        text = skip_pair(text);
    }

    return *text ? text + 1 : text;
}

int main(void)
{
    char *text = calloc(10000001, 1);

    memset(text, '[', 10000000);
    printf("read %d\n", (int)(skip_pair(text) - text));
    free(text);

    return 0;
}
