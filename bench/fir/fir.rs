#![no_std]

use core::panic::PanicInfo;

const TAPS: [i16; 16] = [
    -120, -310, -280, 410, 1890, 3950, 5870, 6970, 6970, 5870, 3950, 1890, 410, -280, -310, -120,
];

fn filter(input: &[i16; 80], output: &mut [i16; 64]) {
    for (out, samples) in output.iter_mut().zip(input.windows(TAPS.len())) {
        let sum = TAPS
            .iter()
            .zip(samples)
            .fold(1 << 14, |sum, (&tap, &sample)| sum + i32::from(tap) * i32::from(sample));
        *out = (sum >> 15).clamp(-32768, 32767) as i16;
    }
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut seed = 1u32;
    let mut sum = 0u32;
    let mut output = [0; 64];
    let mut input = [0i16; 80];

    for sample in &mut input {
        seed = seed.wrapping_mul(1103515245).wrapping_add(12345);
        *sample = ((seed >> 16 & 0x7FFF) as i32 - 16384) as i16;
    }

    for r in 0..reps {
        filter(&input, &mut output);

        for &v in &output {
            sum = sum.wrapping_mul(31).wrapping_add(u32::from(v as u16));
        }

        input[(r % 64) as usize] = output[(r.wrapping_add(7) % 64) as usize];
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
