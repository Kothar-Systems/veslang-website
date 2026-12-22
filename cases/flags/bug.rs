fn ready(flags: u8) -> bool {
    flags & 0x80 != 0
}

fn main() {
    println!("ready: {}", if ready(0x80) { "yes" } else { "no" });
}
