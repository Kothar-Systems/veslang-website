#include <iostream>

struct NewtonSeconds {
    double value = 0.0;

    NewtonSeconds& operator+=(NewtonSeconds other)
    {
        value += other.value;

        return *this;
    }
};

struct PoundSeconds {
    double value = 0.0;
};

struct Firing {
    PoundSeconds impulse;
};

int main()
{
    NewtonSeconds total;
    const Firing firing{{100.0}};

    total += firing.impulse;
    std::cout << "counted " << total.value << '\n';
}
