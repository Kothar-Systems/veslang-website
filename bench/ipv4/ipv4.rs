#![no_std]

use core::panic::PanicInfo;

struct Ipv4([u8; 20]);

impl Ipv4 {
    fn get16(&self, at: usize) -> u16 {
        u16::from_be_bytes([self.0[at], self.0[at + 1]])
    }

    fn put16(&mut self, at: usize, v: u16) {
        self.0[at..at + 2].copy_from_slice(&v.to_be_bytes());
    }

    fn checksum(&self) -> u16 {
        let pairs = self.0.chunks_exact(2);
        let mut sum: u32 = pairs.map(|p| u32::from(u16::from_be_bytes([p[0], p[1]]))).sum();
        sum = (sum & 0xFFFF) + (sum >> 16);
        sum = (sum & 0xFFFF) + (sum >> 16);
        !(sum as u16)
    }

    fn seal(&mut self) {
        self.put16(10, 0);
        self.put16(10, self.checksum());
    }

    fn forward(&mut self) -> bool {
        let ttl = self.0[8];

        if self.0[0] != 0x45 || self.get16(2) < 20 || self.checksum() != 0 || ttl < 2 {
            return false;
        }

        self.0[8] = ttl - 1;
        self.seal();
        true
    }
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut packets = [const { Ipv4([0; 20]) }; 8];
    let mut sum = 0u32;

    for _ in 0..reps {
        for (i, p) in packets.iter_mut().enumerate() {
            for (j, byte) in p.0.iter_mut().enumerate() {
                *byte = (j * 13 + i) as u8;
            }

            p.0[0] = 0x45;
            p.put16(4, sum as u16);
            p.0[8] = if i == 5 { 1 } else { 64 };
            p.seal();
        }

        for p in &mut packets {
            sum = sum.wrapping_mul(31).wrapping_add(u32::from(p.forward()));
            sum = sum.wrapping_add(u32::from(p.get16(10)));
        }
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
