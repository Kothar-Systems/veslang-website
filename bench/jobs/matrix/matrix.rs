#![no_std]

use core::panic::PanicInfo;

const SIDE: usize = 6;
const ONE: i32 = 1 << 16;

type Matrix = [[i32; SIDE]; SIDE];

fn multiply_matrices(left: &Matrix, right: &Matrix) -> Matrix {
    core::array::from_fn(|row| {
        core::array::from_fn(|column| {
            let dot_product: i64 = (0..SIDE)
                .map(|index| i64::from(left[row][index]) * i64::from(right[index][column]))
                .sum();

            (dot_product >> 16) as i32
        })
    })
}

fn find_identity_cell(row: usize, column: usize) -> i32 {
    if row == column { ONE } else { 0 }
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut left: Matrix = core::array::from_fn(|row| {
        core::array::from_fn(|column| ((row * 5 + column * 3) as i32 % 11 - 5) * 1800)
    });
    let mut right: Matrix = core::array::from_fn(|row| {
        core::array::from_fn(|column| find_identity_cell(row, column))
    });
    let mut answer = 0u32;

    for _ in 0..rounds {
        let product = multiply_matrices(&left, &right);

        for i in 0..SIDE {
            for j in 0..SIDE {
                right[i][j] = product[i][j] + find_identity_cell(i, j);
                answer = answer.wrapping_mul(31).wrapping_add(product[i][j] as u32);
                left[i][j] = (answer & 0x3FFF) as i32 - 0x2000;
            }
        }
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
