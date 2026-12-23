#![no_std]

use core::panic::PanicInfo;

const N: usize = 6;
const ONE: i32 = 1 << 16;

type Matrix = [[i32; N]; N];

fn product(a: &Matrix, b: &Matrix) -> Matrix {
    core::array::from_fn(|i| {
        core::array::from_fn(|j| {
            let sum: i64 = (0..N).map(|k| i64::from(a[i][k]) * i64::from(b[k][j])).sum();
            (sum >> 16) as i32
        })
    })
}

fn identity(i: usize, j: usize) -> i32 {
    if i == j { ONE } else { 0 }
}

#[no_mangle]
pub extern "C" fn bench(reps: u32) -> u32 {
    let a: Matrix = core::array::from_fn(|i| {
        core::array::from_fn(|j| ((i * 5 + j * 3) as i32 % 11 - 5) * 1800)
    });
    let mut b: Matrix = core::array::from_fn(|i| core::array::from_fn(|j| identity(i, j)));
    let mut sum = 0u32;

    for _ in 0..reps {
        let c = product(&a, &b);

        for i in 0..N {
            for j in 0..N {
                b[i][j] = c[i][j] + identity(i, j);
                sum = sum.wrapping_mul(31).wrapping_add(c[i][j] as u32);
            }
        }
    }

    sum
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
