#![no_std]

use core::panic::PanicInfo;

const GAIN: i32 = 163008219;

const ANGLES: [i32; 24] = [
    210828714, 124459457, 65760959, 33381290, 16755422, 8385879, 4193963, 2097109,
    1048571, 524287, 262144, 131072, 65536, 32768, 16384, 8192,
    4096, 2048, 1024, 512, 256, 128, 64, 32,
];

fn sine(mut angle: i32) -> i32 {
    let (mut x, mut y) = (GAIN, 0);

    for (i, step) in ANGLES.iter().enumerate() {
        let (dx, dy) = (y >> i, x >> i);

        if angle >= 0 {
            (x, y) = (x - dx, y + dy);
            angle -= step;
        } else {
            (x, y) = (x + dx, y - dy);
            angle += step;
        }
    }

    y
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut sum = 0u32;

    for _ in 0..reps {
        let mut angle = -400_000_000 + (sum & 0xFFFF) as i32;

        for _ in 0..16 {
            sum = sum.wrapping_mul(31).wrapping_add(sine(angle) as u32);
            angle += 50_000_000;
        }
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
