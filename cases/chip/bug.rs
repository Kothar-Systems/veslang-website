type Frame = &'static mut [u8; 64];

struct Transfer {
    frame: Frame,
}

fn start_receive(frame: Frame) -> Transfer {
    Transfer { frame }
}

impl Transfer {
    fn wait(self) -> Frame {
        self.frame
    }
}

pub fn receive(frame: Frame) -> u8 {
    let transfer = start_receive(frame);
    let last = frame[63];
    transfer.wait();
    last
}

fn main() {}
