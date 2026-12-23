#![no_std]

use core::panic::PanicInfo;

const TABLE: [u32; 16] = table();

const fn table() -> [u32; 16] {
    let mut out = [0; 16];
    let mut i = 0;

    while i < 16 {
        let mut v = i as u32;
        let mut k = 0;

        while k < 4 {
            v = if v & 1 == 1 { v >> 1 ^ 0xEDB8_8320 } else { v >> 1 };
            k += 1;
        }

        out[i] = v;
        i += 1;
    }

    out
}

fn crc32(data: &[u8]) -> u32 {
    let step = |crc: u32| crc >> 4 ^ TABLE[(crc & 15) as usize];
    !data.iter().fold(!0, |crc, &byte| step(step(crc ^ u32::from(byte))))
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut data = [0u8; 256];
    let mut crc = 0;

    for (i, byte) in data.iter_mut().enumerate() {
        *byte = (i as u8).wrapping_mul(7).wrapping_add(3);
    }

    for _ in 0..reps {
        data[0] = crc as u8;
        crc = crc32(&data);
    }

    crc
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
