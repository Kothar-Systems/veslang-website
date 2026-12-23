#![no_std]
#![no_main]

use core::arch::asm;
use core::fmt::{self, Write};
use core::hint::black_box;

include!("inputs.rs");

struct Text {
    bytes: [u8; 64],
    used: usize,
}

impl Write for Text {
    fn write_str(&mut self, part: &str) -> fmt::Result {
        let end = self.used + part.len();
        self.bytes
            .get_mut(self.used..end)
            .ok_or(fmt::Error)?
            .copy_from_slice(part.as_bytes());
        self.used = end;
        Ok(())
    }
}

fn system(number: usize, first: usize, second: usize, third: usize) {
    unsafe {
        asm!("push {{r7}}", "mov r7, {0}", "svc 0", "pop {{r7}}", in(reg) number,
             inlateout("r0") first => _, in("r1") second, in("r2") third)
    }
}

const fn runs(job: u8) -> bool {
    JOB == job || JOB == 7
}

fn call(at: usize, text: &mut Text) -> u64 {
    let mut found = 0;

    if runs(1) {
        let _ = write!(text, "{:e}", f32::from_bits(SINGLES[at]));
    }

    if runs(2) {
        let _ = write!(text, "{:e}", f64::from_bits(DOUBLES[at]));
    }

    if runs(3) {
        let _ = write!(text, "{}", WHOLES[at]);
    }

    if runs(4) {
        found += SINGLE_TEXTS[at].parse::<f32>().map_or(0, |x| x.to_bits() as u64);
    }

    if runs(5) {
        found += DOUBLE_TEXTS[at].parse::<f64>().map_or(0, |x| x.to_bits());
    }

    if runs(6) {
        found += WHOLE_TEXTS[at].parse::<u64>().unwrap_or(0);
    }

    found
}

#[no_mangle]
pub extern "C" fn _start() -> ! {
    for at in 0..COUNT {
        let mut text = Text { bytes: [0; 64], used: 0 };
        let found = black_box(call(black_box(at), &mut text));
        black_box(&text);

        if SHOW {
            if JOB > 3 {
                let _ = write!(text, "{}", found);
            }

            let _ = text.write_str("\n");
            system(4, 1, text.bytes.as_ptr() as usize, text.used);
        }
    }

    system(1, 0, 0, 0);

    loop {}
}

#[panic_handler]
fn stop(_: &core::panic::PanicInfo) -> ! {
    system(1, 1, 0, 0);

    loop {}
}
