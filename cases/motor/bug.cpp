#include <iostream>

class Pin {
public:
    explicit Pin(int& level) : level_{level}
    {
    }

    void set_high()
    {
        level_ = 1;
    }

    void set_low()
    {
        level_ = 0;
    }

private:
    int& level_;
};

static int pa5 = 0;

int main()
{
    Pin motor{pa5};
    Pin lamp{pa5};

    motor.set_high();
    lamp.set_low();
    std::cout << "motor pin: " << pa5 << '\n';
}
