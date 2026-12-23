fn is_ready(flags: u8) -> bool {
    flags & 0x80 != 0
}

fn main() {
    println!("ready: {}", if is_ready(0x80) { "yes" } else { "no" });
}
