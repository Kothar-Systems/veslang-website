type Frame = &'static mut [u8; 64];

struct Transfer {
    frame: Frame,
}

fn start_receive(frame: Frame) -> Transfer {
    Transfer { frame }
}

impl Transfer {
    fn wait_for_frame(self) -> Frame {
        self.frame
    }
}

pub fn receive_byte(frame: Frame) -> u8 {
    let transfer = start_receive(frame);
    let last_byte = frame[63];

    transfer.wait_for_frame();

    last_byte
}

fn main() {}
