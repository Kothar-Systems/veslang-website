int fd = open(path, O_RDONLY);
if (fd < 0) {
    return -1;
}
if (read(fd, c, sizeof *c) != sizeof *c) {
    return -1;
}
close(fd);
return 0;
