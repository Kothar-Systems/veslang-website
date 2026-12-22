fn depth(text: &[u8]) -> u32 {
    match text {
        [b'[', rest @ ..] => {
            let name = String::from_utf8_lossy(&text[..text.len().min(16)]).into_owned();
            depth(rest) + u32::from(name.starts_with('['))
        }
        _ => 0,
    }
}

fn main() {
    let text = vec![b'['; 1_000_000];
    println!("depth: {}", depth(&text));
}
