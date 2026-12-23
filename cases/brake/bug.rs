#[allow(dead_code)]
enum Command {
    Stop,
    Forward,
    Brake,
}

fn find_power(command: Command) -> u8 {
    match command {
        Command::Stop => 0,
        Command::Forward => 200,
    }
}

fn main() {
    println!("power: {}", find_power(Command::Brake));
}
