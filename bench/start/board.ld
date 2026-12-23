ENTRY(_start)
SECTIONS {
    . = {code_start};
    .text : {
        KEEP(*(.start)) *(.init*) *(.text .text.* .progmem*) {code_constants}
        . = ALIGN(4);
    }

    data_from = LOADADDR(.data);
    .data {data_start} : AT(ADDR(.text) + SIZEOF(.text)) {
        data_start = .;
        *(.data .data.* .got .got.* .sdata .sdata.*) {data_constants}
        data_end = .;
    }

    __global_pointer$ = data_start + 0x800;
    .bss (NOLOAD) : {
        bss_start = .;
        *(.bss .bss.* .sbss .sbss.* COMMON)
        bss_end = .;
    }

    stack_top = {stack_top};
    /DISCARD/ : { *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }
}
