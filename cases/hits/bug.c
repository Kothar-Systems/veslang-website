#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/time.h>

static volatile uint32_t hits;
static volatile uint32_t happened;
static uint32_t counted;

void on_interrupt(int line)
{
    (void)line;
    happened++;
    hits++;
}

void every_second(void)
{
    counted += hits;
    hits = 0;
}

int main(void)
{
    struct itimerval beat = { { 0, 50 }, { 0, 50 } };

    signal(SIGALRM, on_interrupt);
    setitimer(ITIMER_REAL, &beat, NULL);

    while (happened < 20000) {
        every_second();
    }

    signal(SIGALRM, SIG_IGN);
    every_second();
    printf("happened %u\ncounted  %u\n", happened, counted);

    return 0;
}
