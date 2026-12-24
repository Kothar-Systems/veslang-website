#![no_std]

use core::panic::PanicInfo;

const GAIN: i32 = 163008219;

const ANGLES: [i32; 24] = [
    210828714, 124459457, 65760959, 33381290, 16755422, 8385879, 4193963, 2097109,
    1048571, 524287, 262144, 131072, 65536, 32768, 16384, 8192,
    4096, 2048, 1024, 512, 256, 128, 64, 32,
];

fn compute_sine(mut angle: i32) -> i32 {
    let mut x = GAIN;
    let mut y = 0;

    for (shift, step) in ANGLES.iter().enumerate() {
        let x_change = y >> shift;
        let y_change = x >> shift;

        if angle >= 0 {
            x -= x_change;
            y += y_change;
            angle -= step;
        } else {
            x += x_change;
            y -= y_change;
            angle += step;
        }
    }

    y
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut answer = 0u32;

    for _ in 0..rounds {
        let mut angle = -400_000_000 + (answer & 0xFFFF) as i32;

        for _ in 0..16 {
            answer = answer.wrapping_mul(31).wrapping_add(compute_sine(angle) as u32);
            angle += 50_000_000;
        }
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
