struct Light;

impl Light {
    fn switch_on() -> Self {
        println!("light on");

        Light
    }
}

impl Drop for Light {
    fn drop(&mut self) {
        println!("light off");
    }
}

fn read_pulse(sample: u8) -> u8 {
    let _light = Light::switch_on();

    if sample == 0 {
        return 0;
    }

    sample
}

fn main() {
    read_pulse(0);
}
