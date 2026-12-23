static mut HITS: u32 = 0;

extern "C" fn handle_interrupt() {
    HITS += 1;
}

fn main() {
    handle_interrupt();
    println!("counted {}", HITS);
}
