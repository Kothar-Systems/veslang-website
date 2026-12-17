#include <fcntl.h>
#include <unistd.h>

struct config {
    unsigned char bytes[16];
};

int read_config(const char *path, struct config *c)
{
    int fd = open(path, O_RDONLY);

    if (fd < 0) {
        return -1;
    }
    if (read(fd, c, sizeof *c) != sizeof *c) {
        return -1;
    }
    close(fd);
    return 0;
}
