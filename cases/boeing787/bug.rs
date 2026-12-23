struct Generator {
    ticks: i32,
}

impl Generator {
    fn count_tick_every_10ms(&mut self) {
        self.ticks += 1;
    }
}

fn main() {
    let calls: u32 = 1 << 31;
    let mut generator = Generator { ticks: 0 };

    for _ in 0..calls {
        generator.count_tick_every_10ms();
    }

    println!("day {}: ticks is {}", calls / 8_640_000, generator.ticks);
}
