#![no_std]

use core::panic::PanicInfo;

fn sift(heap: &mut [u16], mut root: usize) {
    let value = heap[root];

    loop {
        let mut child = root * 2 + 1;

        if child >= heap.len() {
            break;
        }

        if child + 1 < heap.len() && heap[child + 1] > heap[child] {
            child += 1;
        }

        if heap[child] <= value {
            break;
        }

        heap[root] = heap[child];
        root = child;
    }

    heap[root] = value;
}

fn sort(heap: &mut [u16]) {
    for i in (0..heap.len() / 2).rev() {
        sift(heap, i);
    }

    for end in (1..heap.len()).rev() {
        heap.swap(0, end);
        sift(&mut heap[..end], 0);
    }
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let mut data = [0u16; 128];
    let mut seed = 1u32;
    let mut sum = 0u32;

    for _ in 0..reps {
        for v in &mut data {
            seed = seed.wrapping_mul(1103515245).wrapping_add(12345);
            *v = (seed >> 16) as u16;
        }

        sort(&mut data);

        for &v in data.iter().step_by(16) {
            sum = sum.wrapping_mul(31).wrapping_add(u32::from(v));
        }
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
