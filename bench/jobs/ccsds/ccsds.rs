#![no_std]

use core::panic::PanicInfo;

const PAYLOAD_SIZE: usize = 48;
const PACKET_SIZE: usize = 6 + PAYLOAD_SIZE + 2;
const APID: u16 = 0x123;

fn compute_crc16(bytes: &[u8]) -> u16 {
    let mut crc = 0xFFFF;

    for &byte in bytes {
        crc ^= u16::from(byte) << 8;

        for _ in 0..8 {
            crc = if crc & 0x8000 != 0 { crc << 1 ^ 0x1021 } else { crc << 1 };
        }
    }

    crc
}

struct SpacePacket([u8; PACKET_SIZE]);

impl SpacePacket {
    fn write_word(&mut self, place: usize, value: u16) {
        self.0[place..place + 2].copy_from_slice(&value.to_be_bytes());
    }

    fn read_word(&self, place: usize) -> u16 {
        u16::from_be_bytes([self.0[place], self.0[place + 1]])
    }

    fn build(&mut self, sequence: u16, seed: u8) {
        self.write_word(0, 0x0800 | APID);
        self.write_word(2, 0xC000 | sequence & 0x3FFF);
        self.write_word(4, PAYLOAD_SIZE as u16 + 1);

        for (place, byte) in self.0[6..6 + PAYLOAD_SIZE].iter_mut().enumerate() {
            *byte = (place as u8 * 5).wrapping_add(seed);
        }

        self.write_word(6 + PAYLOAD_SIZE, compute_crc16(&self.0[..6 + PAYLOAD_SIZE]));
    }

    fn accept(&self, sequence: u16) -> Option<u16> {
        let is_good = compute_crc16(&self.0) == 0
            && self.0[0] >> 5 == 0
            && self.read_word(0) & 0x7FF == APID
            && self.read_word(2) & 0x3FFF == sequence & 0x3FFF
            && self.read_word(4) == PAYLOAD_SIZE as u16 + 1;

        is_good.then(|| self.read_word(6 + PAYLOAD_SIZE))
    }
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut packet = SpacePacket([0; PACKET_SIZE]);
    let mut answer = 0u32;

    for round in 0..rounds {
        packet.build(round as u16, answer as u8);

        let crc = packet.accept(round as u16).unwrap_or(0);
        answer = answer.wrapping_mul(31).wrapping_add(u32::from(crc));
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
