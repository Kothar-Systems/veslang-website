#![no_std]

use core::panic::PanicInfo;

const TABLE: [u32; 16] = make_table();

const fn make_table() -> [u32; 16] {
    let mut table = [0; 16];
    let mut place = 0;

    while place < 16 {
        let mut entry = place as u32;
        let mut bit = 0;

        while bit < 4 {
            entry = if entry & 1 == 1 { entry >> 1 ^ 0xEDB8_8320 } else { entry >> 1 };
            bit += 1;
        }

        table[place] = entry;
        place += 1;
    }

    table
}

fn compute_crc32(bytes: &[u8]) -> u32 {
    let take_half = |crc: u32| crc >> 4 ^ TABLE[(crc & 15) as usize];

    !bytes.iter().fold(!0, |crc, &byte| take_half(take_half(crc ^ u32::from(byte))))
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut data = [0u8; 256];
    let mut crc = 0;

    for (place, byte) in data.iter_mut().enumerate() {
        *byte = (place as u8).wrapping_mul(7).wrapping_add(3);
    }

    for _ in 0..rounds {
        data[0] = crc as u8;
        crc = compute_crc32(&data);
    }

    crc
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
