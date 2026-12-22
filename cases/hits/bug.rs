static mut HITS: u32 = 0;

extern "C" fn on_interrupt() {
    HITS += 1;
}

fn main() {
    on_interrupt();
    println!("counted {}", HITS);
}
