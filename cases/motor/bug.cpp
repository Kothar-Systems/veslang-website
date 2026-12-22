#include <iostream>

class Pin {
public:
    explicit Pin(int& level) : level_{level} {}
    void high() { level_ = 1; }
    void low() { level_ = 0; }

private:
    int& level_;
};

static int pa5 = 0;

int main()
{
    Pin motor{pa5};
    Pin lamp{pa5};

    motor.high();
    lamp.low();
    std::cout << "motor pin: " << pa5 << '\n';
}
