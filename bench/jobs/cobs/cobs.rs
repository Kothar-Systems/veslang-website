#![no_std]

use core::panic::PanicInfo;

const DATA_SIZE: usize = 128;

fn encode_data(data: &[u8; DATA_SIZE], coded: &mut [u8; DATA_SIZE + 2]) -> usize {
    let mut count_place = 0;
    let mut count = 1;

    for (place, &byte) in data.iter().enumerate() {
        if byte == 0 {
            coded[count_place] = count;
            count_place = place + 1;
            count = 1;
        } else {
            coded[place + 1] = byte;
            count += 1;
        }
    }

    coded[count_place] = count;
    coded[DATA_SIZE + 1] = 0;

    DATA_SIZE + 1
}

fn decode_data(coded: &[u8; DATA_SIZE + 2], decoded: &mut [u8; DATA_SIZE]) -> usize {
    let mut read_place = 0;
    let mut write_place = 0;

    while coded[read_place] != 0 {
        let run = usize::from(coded[read_place]) - 1;

        read_place += 1;
        decoded[write_place..write_place + run]
            .copy_from_slice(&coded[read_place..read_place + run]);
        read_place += run;
        write_place += run;

        if coded[read_place] != 0 {
            decoded[write_place] = 0;
            write_place += 1;
        }
    }

    write_place
}

#[no_mangle]
pub extern "C" fn bench(rounds: u32) -> u32 {
    let mut data = [0; DATA_SIZE];
    let mut coded = [0; DATA_SIZE + 2];
    let mut decoded = [0; DATA_SIZE];
    let mut seed = 1u32;
    let mut answer = 0u32;

    for _ in 0..rounds {
        for byte in &mut data {
            seed = seed.wrapping_mul(1103515245).wrapping_add(12345);
            *byte = (seed >> 16 & 0x0F) as u8;
        }

        answer = answer.wrapping_mul(31).wrapping_add(encode_data(&data, &mut coded) as u32);
        answer = answer.wrapping_mul(31).wrapping_add(decode_data(&coded, &mut decoded) as u32);

        for (coded_byte, decoded_byte) in coded.iter().zip(&decoded) {
            answer = answer.wrapping_add(u32::from(coded_byte ^ decoded_byte));
        }
    }

    answer
}

#[panic_handler]
fn panic(_: &PanicInfo) -> ! {
    loop {}
}
