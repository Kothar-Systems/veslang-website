fn opens(guess: &str, key: &str, steps: &mut u32) -> bool {
    guess.bytes().zip(key.bytes()).all(|(one, two)| {
        *steps += 1;
        one == two
    })
}

fn main() {
    let key = std::env::args().nth(1).unwrap_or("tulip42".into());

    for guess in ["aaaaaaa", "taaaaaa", "tulaaaa"] {
        let mut steps = 0;
        opens(guess, &key, &mut steps);
        println!("{guess} {steps} steps");
    }
}
