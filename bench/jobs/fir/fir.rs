#![no_std]

use core::panic::PanicInfo;

const TAPS: [i16; 16] = [
    -120, -310, -280, 410, 1890, 3950, 5870, 6970, 6970, 5870, 3950, 1890, 410, -280, -310, -120,
];

fn filter_samples(samples: &[i16; 80], filtered: &mut [i16; 64]) {
    for (result, window) in filtered.iter_mut().zip(samples.windows(TAPS.len())) {
        let weighted_sum = TAPS
            .iter()
            .zip(window)
            .fold(1 << 14, |total, (&tap, &sample)| total + i32::from(tap) * i32::from(sample));

        *result = (weighted_sum >> 15).clamp(-32768, 32767) as i16;
    }
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut seed = 1u32;
    let mut answer = 0u32;
    let mut filtered = [0; 64];
    let mut samples = [0i16; 80];

    for sample in &mut samples {
        seed = seed.wrapping_mul(1103515245).wrapping_add(12345);
        *sample = ((seed >> 16 & 0x7FFF) as i32 - 16384) as i16;
    }

    for round in 0..rounds {
        filter_samples(&samples, &mut filtered);

        for &sample in &filtered {
            answer = answer.wrapping_mul(31).wrapping_add(u32::from(sample as u16));
        }

        samples[(round % 64) as usize] = filtered[(round.wrapping_add(7) % 64) as usize];
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
