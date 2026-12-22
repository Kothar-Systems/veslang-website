#include <iostream>

struct Firing {
    double impulse; // pound-force seconds
};

class Trajectory {
public:
    void add(const Firing& firing) { total_ += firing.impulse; }
    double total() const { return total_; }

private:
    double total_ = 0.0; // newton seconds
};

int main()
{
    Trajectory path;

    path.add(Firing{100.0});
    std::cout << "counted " << path.total() << '\n';
}
