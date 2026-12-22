struct Firing {
    /// pound-force seconds
    impulse: f64,
}

#[derive(Default)]
struct Trajectory {
    /// newton seconds
    total: f64,
}

impl Trajectory {
    fn add(&mut self, firing: &Firing) {
        self.total += firing.impulse;
    }
}

fn main() {
    let mut path = Trajectory::default();
    path.add(&Firing { impulse: 100.0 });
    println!("counted {}", path.total);
}
