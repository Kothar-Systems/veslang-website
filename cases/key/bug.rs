fn opens_lock(guess: &str, key: &str, steps: &mut u32) -> bool {
    guess.bytes().zip(key.bytes()).all(|(tried, right)| {
        *steps += 1;

        tried == right
    })
}

fn main() {
    let key = std::env::args().nth(1).unwrap_or("tulip42".into());

    for guess in ["aaaaaaa", "taaaaaa", "tulaaaa"] {
        let mut steps = 0;

        opens_lock(guess, &key, &mut steps);
        println!("{guess} {steps} steps");
    }
}
