#![no_std]

use core::panic::PanicInfo;

const INPUT: [u32; 16] = [
    0x61707865, 0x3320646E, 0x79622D32, 0x6B206574, 0x03020100, 0x07060504, 0x0B0A0908, 0x0F0E0D0C,
    0x13121110, 0x17161514, 0x1B1A1918, 0x1F1E1D1C, 0x00000001, 0x09000000, 0x4A000000, 0x00000000,
];

fn quarter(x: &mut [u32; 16], a: usize, b: usize, c: usize, d: usize) {
    x[a] = x[a].wrapping_add(x[b]);
    x[d] = (x[d] ^ x[a]).rotate_left(16);
    x[c] = x[c].wrapping_add(x[d]);
    x[b] = (x[b] ^ x[c]).rotate_left(12);
    x[a] = x[a].wrapping_add(x[b]);
    x[d] = (x[d] ^ x[a]).rotate_left(8);
    x[c] = x[c].wrapping_add(x[d]);
    x[b] = (x[b] ^ x[c]).rotate_left(7);
}

fn block(input: &[u32; 16]) -> [u32; 16] {
    let mut x = *input;

    for _ in 0..10 {
        quarter(&mut x, 0, 4, 8, 12);
        quarter(&mut x, 1, 5, 9, 13);
        quarter(&mut x, 2, 6, 10, 14);
        quarter(&mut x, 3, 7, 11, 15);
        quarter(&mut x, 0, 5, 10, 15);
        quarter(&mut x, 1, 6, 11, 12);
        quarter(&mut x, 2, 7, 8, 13);
        quarter(&mut x, 3, 4, 9, 14);
    }

    for (out, start) in x.iter_mut().zip(input) {
        *out = out.wrapping_add(*start);
    }

    x
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut input = INPUT;
    let mut out = [0; 16];

    for _ in 0..reps {
        out = block(&input);
        input[4..12].copy_from_slice(&out[..8]);
    }

    out[0]
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
