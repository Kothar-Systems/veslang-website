#![no_std]

use core::panic::PanicInfo;

const N: usize = 128;

fn encode(data: &[u8; N], coded: &mut [u8; N + 2]) -> usize {
    let mut mark = 0;
    let mut to = 1;
    let mut run = 1;

    for &byte in data {
        if byte == 0 {
            coded[mark] = run;
            mark = to;
            run = 1;
        } else {
            coded[to] = byte;
            run += 1;
        }

        to += 1;
    }

    coded[mark] = run;
    coded[to] = 0;
    to
}

fn decode(coded: &[u8; N + 2], back: &mut [u8; N]) -> usize {
    let mut from = 0;
    let mut to = 0;

    while coded[from] != 0 {
        let run = usize::from(coded[from]) - 1;
        from += 1;
        back[to..to + run].copy_from_slice(&coded[from..from + run]);
        from += run;
        to += run;

        if coded[from] != 0 {
            back[to] = 0;
            to += 1;
        }
    }

    to
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut data = [0; N];
    let mut coded = [0; N + 2];
    let mut back = [0; N];
    let mut sum = 0u32;

    for _ in 0..reps {
        for (i, byte) in data.iter_mut().enumerate() {
            *byte = (i as u8).wrapping_mul(37).wrapping_add(sum as u8) & 0x1F;
        }

        sum = sum.wrapping_mul(31).wrapping_add(encode(&data, &mut coded) as u32);
        sum = sum.wrapping_mul(31).wrapping_add(decode(&coded, &mut back) as u32);

        for (a, b) in coded.iter().zip(&back) {
            sum = sum.wrapping_add(u32::from(a ^ b));
        }
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
