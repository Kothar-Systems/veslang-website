struct Pin {
    high: bool,
}

struct Motor {
    pin: Pin,
}

struct Lamp {
    pin: Pin,
}

struct Pins {
    pa5: Pin,
}

fn main() {
    let pins = Pins { pa5: Pin { high: false } };
    let mut motor = Motor { pin: pins.pa5 };
    let mut lamp = Lamp { pin: pins.pa5 };

    motor.pin.high = true;
    lamp.pin.high = false;
    println!("motor pin: {}", motor.pin.high);
}
