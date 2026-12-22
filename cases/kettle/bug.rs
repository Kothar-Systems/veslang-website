use std::hint::spin_loop;
use std::sync::atomic::{AtomicU32, Ordering};

static SENSOR: AtomicU32 = AtomicU32::new(0);

fn main() {
    println!("heater on");
    while SENSOR.load(Ordering::Acquire) & 1 == 0 {
        spin_loop();
    }
    println!("heater off");
}
