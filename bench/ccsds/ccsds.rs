#![no_std]

use core::panic::PanicInfo;

const PAYLOAD: usize = 48;
const SIZE: usize = 6 + PAYLOAD + 2;
const APID: u16 = 0x123;

fn crc16(data: &[u8]) -> u16 {
    let mut crc = 0xFFFF;

    for &byte in data {
        crc ^= u16::from(byte) << 8;

        for _ in 0..8 {
            crc = if crc & 0x8000 != 0 { crc << 1 ^ 0x1021 } else { crc << 1 };
        }
    }

    crc
}

struct SpacePacket([u8; SIZE]);

impl SpacePacket {
    fn put(&mut self, at: usize, v: u16) {
        self.0[at..at + 2].copy_from_slice(&v.to_be_bytes());
    }

    fn get(&self, at: usize) -> u16 {
        u16::from_be_bytes([self.0[at], self.0[at + 1]])
    }

    fn build(&mut self, sequence: u16, seed: u8) {
        self.put(0, 0x0800 | APID);
        self.put(2, 0xC000 | sequence & 0x3FFF);
        self.put(4, PAYLOAD as u16 + 1);

        for (i, byte) in self.0[6..6 + PAYLOAD].iter_mut().enumerate() {
            *byte = (i as u8 * 5).wrapping_add(seed);
        }

        self.put(6 + PAYLOAD, crc16(&self.0[..6 + PAYLOAD]));
    }

    fn accept(&self, sequence: u16) -> Option<u16> {
        let good = crc16(&self.0) == 0
            && self.0[0] >> 5 == 0
            && self.get(0) & 0x7FF == APID
            && self.get(2) & 0x3FFF == sequence & 0x3FFF
            && self.get(4) == PAYLOAD as u16 + 1;
        good.then(|| self.get(6 + PAYLOAD))
    }
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut packet = SpacePacket([0; SIZE]);
    let mut sum = 0u32;

    for r in 0..reps {
        packet.build(r as u16, sum as u8);
        let crc = packet.accept(r as u16).unwrap_or(0);
        sum = sum.wrapping_mul(31).wrapping_add(u32::from(crc));
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
