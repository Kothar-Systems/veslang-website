fn make_reply(message: &[u8], claimed: usize) -> &[u8] {
    &message[..claimed]
}

fn main() {
    let memory = b"\x20bird\npassword: tulip42";
    let packet = &memory[1..5];
    let reply = make_reply(packet, memory[0] as usize);

    println!("{}", String::from_utf8_lossy(reply));
}
