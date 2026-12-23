#![no_std]

use core::panic::PanicInfo;

#[derive(Default)]
struct Pid {
    integral: i32,
    last: i32,
}

impl Pid {
    fn drive(&mut self, error: i32) -> i32 {
        self.integral = (self.integral + error).clamp(-200_000, 200_000);
        let out = 600 * error + 10 * self.integral + 900 * (error - self.last);
        self.last = error;
        (out >> 10).clamp(-4000, 4000)
    }
}

#[derive(Default)]
struct Motor {
    position: i32,
    velocity: i32,
}

impl Motor {
    fn run(&mut self, drive: i32) {
        self.velocity += (drive - self.velocity) >> 3;
        self.position = (self.position + (self.velocity >> 4)).clamp(-20_000, 20_000);
    }
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut pid = Pid::default();
    let mut motor = Motor::default();
    let mut sum = 0u32;

    for r in 0..reps {
        let target = if r % 2 == 0 { 8000 } else { -8000 };

        for _ in 0..100 {
            motor.run(pid.drive(target - motor.position));
            sum = sum.wrapping_mul(31).wrapping_add(motor.position as u32);
        }
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
