fn skip_pair(text: &[u8], start: usize) -> usize {
    let mut place = start + 1;

    if text[start] != b'[' {
        return place;
    }

    while place < text.len() && text[place] != b']' {
        place = skip_pair(text, place);
    }

    (place + 1).min(text.len())
}

fn main() {
    let text = vec![b'['; 10_000_000];

    println!("read {}", skip_pair(&text, 0));
}
