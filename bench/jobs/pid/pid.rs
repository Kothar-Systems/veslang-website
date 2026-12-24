#![no_std]

use core::panic::PanicInfo;

#[derive(Default)]
struct Pid {
    integral: i32,
    last_error: i32,
}

impl Pid {
    fn compute_drive(&mut self, error: i32) -> i32 {
        self.integral = (self.integral + error).clamp(-200_000, 200_000);

        let drive = 600 * error + 10 * self.integral + 900 * (error - self.last_error);
        self.last_error = error;

        (drive >> 10).clamp(-4000, 4000)
    }
}

#[derive(Default)]
struct Motor {
    position: i32,
    velocity: i32,
}

impl Motor {
    fn apply_drive(&mut self, drive: i32) {
        self.velocity += (drive - self.velocity) >> 3;
        self.position = (self.position + (self.velocity >> 4)).clamp(-20_000, 20_000);
    }
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut pid = Pid::default();
    let mut motor = Motor::default();
    let mut answer = 0u32;

    for round in 0..rounds {
        let target = if round % 2 == 0 { 8000 } else { -8000 };

        for _ in 0..100 {
            motor.apply_drive(pid.compute_drive(target - motor.position));
            answer = answer.wrapping_mul(31).wrapping_add(motor.position as u32);
        }
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
