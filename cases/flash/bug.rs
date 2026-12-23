const SECTOR_BYTES: u32 = 16384;
const RECORD_BYTES: u32 = 8;

#[derive(Default)]
struct Flash {
    erases: [u32; 2],
    sector: usize,
    used_bytes: u32,
}

impl Flash {
    fn save(&mut self, _value: u32) {
        if self.used_bytes + RECORD_BYTES > SECTOR_BYTES {
            self.sector ^= 1;
            self.erases[self.sector] += 1;
            self.used_bytes = 0;
        }

        self.used_bytes += RECORD_BYTES;
    }

    fn is_worn(&self) -> bool {
        self.erases[self.sector] >= 10_000
    }
}

fn main() {
    let mut flash = Flash::default();
    let mut total = 0;

    while !flash.is_worn() {
        total += 1;
        flash.save(total);
    }

    println!("day {}: the flash is worn out", total / 86_400);
}
