#[allow(dead_code)]
enum Command {
    Stop,
    Forward,
    Brake,
}

fn power_for(command: Command) -> u8 {
    match command {
        Command::Stop => 0,
        Command::Forward => 200,
    }
}

fn main() {
    println!("power: {}", power_for(Command::Brake));
}
