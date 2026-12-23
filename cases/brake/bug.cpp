#include <iostream>

enum class Command { Stop, Forward, Brake };

int find_power(Command command, int power)
{
    switch (command) {
    case Command::Stop:
        return 0;
    case Command::Forward:
        return 200;
    }

    return power;
}

int main()
{
    std::cout << "power: " << find_power(Command::Brake, 200) << '\n';
}
