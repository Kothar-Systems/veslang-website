#include <iostream>

class Light {
public:
    Light()
    {
        std::cout << "light on\n";
    }

    ~Light()
    {
        std::cout << "light off\n";
    }

    Light(const Light&) = delete;
    Light& operator=(const Light&) = delete;
};

int read_pulse(int sample)
{
    const Light light;

    if (sample == 0) {
        return 0;
    }

    return sample;
}

int main()
{
    read_pulse(0);
}
