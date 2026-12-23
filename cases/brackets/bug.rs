fn skip(text: &[u8], start: usize) -> usize {
    let mut at = start + 1;

    if text[start] != b'[' {
        return at;
    }

    while at < text.len() && text[at] != b']' {
        at = skip(text, at);
    }

    (at + 1).min(text.len())
}

fn main() {
    let text = vec![b'['; 10_000_000];
    println!("read {}", skip(&text, 0));
}
