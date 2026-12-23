#include <csignal>
#include <cstdint>
#include <iostream>
#include <sys/time.h>

static volatile std::uint32_t hits = 0;
static volatile std::uint32_t happened = 0;

extern "C" void handle_interrupt(int)
{
    happened = happened + 1;
    hits = hits + 1;
}

int main()
{
    std::uint32_t counted = 0;
    itimerval beat{{0, 50}, {0, 50}};

    std::signal(SIGALRM, handle_interrupt);
    setitimer(ITIMER_REAL, &beat, nullptr);

    while (happened < 20000) {
        counted += hits;
        hits = 0;
    }

    std::cout << "happened " << happened << "\ncounted  " << counted << '\n';
}
