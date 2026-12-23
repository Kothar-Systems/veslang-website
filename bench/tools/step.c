/* Runs a Linux program one instruction at a time and counts them. A repeated string instruction
   counts once. */

#include <stddef.h>
#include <stdio.h>
#include <sys/ptrace.h>
#include <sys/user.h>
#include <sys/wait.h>
#include <unistd.h>

int main(int argc, char **argv)
{
    unsigned long long count = 0;
    long last_address = 0;
    int status;
    pid_t child = fork();

    if (child == 0) {
        ptrace(PTRACE_TRACEME, 0, 0, 0);
        execv(argv[1], argv + 1);
        _exit(127);
    }

    waitpid(child, &status, 0);

    while (WIFSTOPPED(status)) {
        long address = ptrace(PTRACE_PEEKUSER, child, offsetof(struct user_regs_struct, rip), 0);

        count += address != last_address;
        last_address = address;

        if (ptrace(PTRACE_SINGLESTEP, child, 0, 0) < 0) {
            break;
        }

        waitpid(child, &status, 0);
    }

    fprintf(stderr, "%llu\n", count);

    return argc < 2;
}
