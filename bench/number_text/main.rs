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

fn call_system(number: usize, first: usize, second: usize, third: usize) {
    unsafe {
        asm!(
            "push {{r7}}",
            "mov r7, {0}",
            "svc 0",
            "pop {{r7}}",
            in(reg) number,
            inlateout("r0") first => _,
            in("r1") second,
            in("r2") third,
        )
    }
}

const fn is_chosen(job: u8) -> bool {
    JOB == job || JOB == 7
}

fn run_chosen_jobs(place: usize, text: &mut Text) -> u64 {
    let mut bits = 0;

    if is_chosen(1) {
        let _ = write!(text, "{:e}", f32::from_bits(SINGLES[place]));
    }

    if is_chosen(2) {
        let _ = write!(text, "{:e}", f64::from_bits(DOUBLES[place]));
    }

    if is_chosen(3) {
        let _ = write!(text, "{}", WHOLES[place]);
    }

    if is_chosen(4) {
        bits += SINGLE_TEXTS[place].parse::<f32>().map_or(0, |number| number.to_bits() as u64);
    }

    if is_chosen(5) {
        bits += DOUBLE_TEXTS[place].parse::<f64>().map_or(0, |number| number.to_bits());
    }

    if is_chosen(6) {
        bits += WHOLE_TEXTS[place].parse::<u64>().unwrap_or(0);
    }

    bits
}

#[no_mangle]
pub extern "C" fn _start() -> ! {
    for place in 0..COUNT {
        let mut text = Text { bytes: [0; 64], used: 0 };
        let bits = black_box(run_chosen_jobs(black_box(place), &mut text));

        black_box(&text);

        if SHOW {
            if JOB > 3 {
                let _ = write!(text, "{}", bits);
            }

            let _ = text.write_str("\n");
            call_system(4, 1, text.bytes.as_ptr() as usize, text.used);
        }
    }

    call_system(1, 0, 0, 0);

    loop {}
}

#[panic_handler]
fn stop_program(_: &core::panic::PanicInfo) -> ! {
    call_system(1, 1, 0, 0);

    loop {}
}
