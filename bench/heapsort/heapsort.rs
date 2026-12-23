#![no_std]

use core::panic::PanicInfo;

fn sift_down(heap: &mut [u16], mut root: usize) {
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

fn sort_heap(heap: &mut [u16]) {
    for root in (0..heap.len() / 2).rev() {
        sift_down(heap, root);
    }

    for last in (1..heap.len()).rev() {
        heap.swap(0, last);
        sift_down(&mut heap[..last], 0);
    }
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut data = [0u16; 128];
    let mut seed = 1u32;
    let mut answer = 0u32;

    for _ in 0..rounds {
        for item in &mut data {
            seed = seed.wrapping_mul(1103515245).wrapping_add(12345);
            *item = (seed >> 16) as u16;
        }

        sort_heap(&mut data);

        for &item in data.iter().step_by(16) {
            answer = answer.wrapping_mul(31).wrapping_add(u32::from(item));
        }
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
