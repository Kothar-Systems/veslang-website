#![no_std]

use core::panic::PanicInfo;

struct Ipv4([u8; 20]);

impl Ipv4 {
    fn read_word_at(&self, place: usize) -> u16 {
        u16::from_be_bytes([self.0[place], self.0[place + 1]])
    }

    fn write_word_at(&mut self, place: usize, value: u16) {
        self.0[place..place + 2].copy_from_slice(&value.to_be_bytes());
    }

    fn compute_checksum(&self) -> u16 {
        let pairs = self.0.chunks_exact(2);
        let words = pairs.map(|pair| u32::from(u16::from_be_bytes([pair[0], pair[1]])));
        let mut sum_of_words: u32 = words.sum();

        sum_of_words = (sum_of_words & 0xFFFF) + (sum_of_words >> 16);
        sum_of_words = (sum_of_words & 0xFFFF) + (sum_of_words >> 16);

        !(sum_of_words as u16)
    }

    fn seal_header(&mut self) {
        self.write_word_at(10, 0);
        self.write_word_at(10, self.compute_checksum());
    }

    fn forward_packet(&mut self) -> bool {
        let time_to_live = self.0[8];

        if self.0[0] != 0x45
            || self.read_word_at(2) < 20
            || self.compute_checksum() != 0
            || time_to_live < 2
        {
            return false;
        }

        self.0[8] = time_to_live - 1;
        self.seal_header();

        true
    }
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut packets = [const { Ipv4([0; 20]) }; 8];
    let mut answer = 0u32;

    for _ in 0..rounds {
        for (number, packet) in packets.iter_mut().enumerate() {
            for (place, byte) in packet.0.iter_mut().enumerate() {
                *byte = ((place * 13 + number) as u8).wrapping_add(answer as u8);
            }

            packet.0[0] = 0x45;
            packet.write_word_at(4, answer as u16);
            packet.0[8] = if number == 5 { 1 } else { 64 };

            packet.seal_header();
        }

        for packet in &mut packets {
            answer = answer.wrapping_mul(31).wrapping_add(u32::from(packet.forward_packet()));
            answer = answer.wrapping_add(u32::from(packet.read_word_at(10)));
        }
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
