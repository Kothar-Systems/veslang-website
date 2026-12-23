ENTRY(_start)
PHDRS { all PT_LOAD FILEHDR PHDRS FLAGS(7); }
SECTIONS {
    . = 0x400000 + SIZEOF_HEADERS;
    __global_pointer$ = 0x400800;
    .text : { *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) } :all
    .data : { *(.data .data.* .got .got.* .sdata .sdata.*) } :all
    .bss : { *(.bss .bss.* .sbss .sbss.* COMMON) } :all
    /DISCARD/ : { *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }
}
