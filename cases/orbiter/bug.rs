use std::ops::AddAssign;

#[derive(Clone, Copy, Default)]
struct NewtonSeconds(f64);

#[derive(Clone, Copy)]
struct PoundSeconds(f64);

impl AddAssign for NewtonSeconds {
    fn add_assign(&mut self, other: Self) {
        self.0 += other.0;
    }
}

struct Firing {
    impulse: PoundSeconds,
}

fn main() {
    let firing = Firing { impulse: PoundSeconds(100.0) };
    let mut total = NewtonSeconds::default();

    total += firing.impulse;
    println!("counted {}", total.0);
}
