#![no_std]

use core::panic::PanicInfo;

const ROUND_CONSTANTS: [u32; 64] = [
    0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5, 0x3956C25B, 0x59F111F1, 0x923F82A4, 0xAB1C5ED5,
    0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3, 0x72BE5D74, 0x80DEB1FE, 0x9BDC06A7, 0xC19BF174,
    0xE49B69C1, 0xEFBE4786, 0x0FC19DC6, 0x240CA1CC, 0x2DE92C6F, 0x4A7484AA, 0x5CB0A9DC, 0x76F988DA,
    0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7, 0xC6E00BF3, 0xD5A79147, 0x06CA6351, 0x14292967,
    0x27B70A85, 0x2E1B2138, 0x4D2C6DFC, 0x53380D13, 0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85,
    0xA2BFE8A1, 0xA81A664B, 0xC24B8B70, 0xC76C51A3, 0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070,
    0x19A4C116, 0x1E376C08, 0x2748774C, 0x34B0BCB5, 0x391C0CB3, 0x4ED8AA4A, 0x5B9CCA4F, 0x682E6FF3,
    0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208, 0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7, 0xC67178F2,
];

const FIRST_HASH: [u32; 8] = [
    0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A, 0x510E527F, 0x9B05688C, 0x1F83D9AB, 0x5BE0CD19,
];

fn compress_block(schedule: &mut [u32; 64]) -> [u32; 8] {
    for place in 16..64 {
        let early = schedule[place - 15];
        let late = schedule[place - 2];
        let sigma0 = early.rotate_right(7) ^ early.rotate_right(18) ^ early >> 3;
        let sigma1 = late.rotate_right(17) ^ late.rotate_right(19) ^ late >> 10;

        schedule[place] = schedule[place - 16]
            .wrapping_add(sigma0)
            .wrapping_add(schedule[place - 7])
            .wrapping_add(sigma1);
    }

    let [mut a, mut b, mut c, mut d, mut e, mut f, mut g, mut h] = FIRST_HASH;

    for (&constant, &word) in ROUND_CONSTANTS.iter().zip(schedule.iter()) {
        let sigma1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25);
        let choice = e & f ^ !e & g;
        let t1 = h
            .wrapping_add(sigma1)
            .wrapping_add(choice)
            .wrapping_add(constant)
            .wrapping_add(word);

        let sigma0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22);
        let majority = a & b ^ a & c ^ b & c;

        h = g;
        g = f;
        f = e;
        e = d.wrapping_add(t1);
        d = c;
        c = b;
        b = a;
        a = t1.wrapping_add(sigma0).wrapping_add(majority);
    }

    let mut hash = [a, b, c, d, e, f, g, h];

    for (word, first_word) in hash.iter_mut().zip(FIRST_HASH) {
        *word = word.wrapping_add(first_word);
    }

    hash
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut digest = [0; 8];
    let mut schedule = [0; 64];

    for _ in 0..rounds {
        schedule[..8].copy_from_slice(&digest);
        schedule[8] = 0x8000_0000;
        schedule[9..15].fill(0);
        schedule[15] = 256;

        digest = compress_block(&mut schedule);
    }

    digest[0]
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
