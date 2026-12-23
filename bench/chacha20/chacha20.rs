#![no_std]

use core::panic::PanicInfo;

const INPUT: [u32; 16] = [
    0x61707865, 0x3320646E, 0x79622D32, 0x6B206574, 0x03020100, 0x07060504, 0x0B0A0908, 0x0F0E0D0C,
    0x13121110, 0x17161514, 0x1B1A1918, 0x1F1E1D1C, 0x00000001, 0x09000000, 0x4A000000, 0x00000000,
];

fn run_quarter_round(block: &mut [u32; 16], a: usize, b: usize, c: usize, d: usize) {
    block[a] = block[a].wrapping_add(block[b]);
    block[d] = (block[d] ^ block[a]).rotate_left(16);

    block[c] = block[c].wrapping_add(block[d]);
    block[b] = (block[b] ^ block[c]).rotate_left(12);

    block[a] = block[a].wrapping_add(block[b]);
    block[d] = (block[d] ^ block[a]).rotate_left(8);

    block[c] = block[c].wrapping_add(block[d]);
    block[b] = (block[b] ^ block[c]).rotate_left(7);
}

fn compute_block(input: &[u32; 16]) -> [u32; 16] {
    let mut block = *input;

    for _ in 0..10 {
        run_quarter_round(&mut block, 0, 4, 8, 12);
        run_quarter_round(&mut block, 1, 5, 9, 13);
        run_quarter_round(&mut block, 2, 6, 10, 14);
        run_quarter_round(&mut block, 3, 7, 11, 15);

        run_quarter_round(&mut block, 0, 5, 10, 15);
        run_quarter_round(&mut block, 1, 6, 11, 12);
        run_quarter_round(&mut block, 2, 7, 8, 13);
        run_quarter_round(&mut block, 3, 4, 9, 14);
    }

    for (word, input_word) in block.iter_mut().zip(input) {
        *word = word.wrapping_add(*input_word);
    }

    block
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut input = INPUT;
    let mut block = [0; 16];

    for _ in 0..rounds {
        block = compute_block(&input);
        input[4..12].copy_from_slice(&block[..8]);
    }

    block[0]
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
