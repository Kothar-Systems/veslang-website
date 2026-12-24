ENTRY(_start)
PHDRS {
    code PT_LOAD FILEHDR PHDRS FLAGS(5);
    data PT_LOAD FLAGS(6);
}
SECTIONS {
    . = 0x400000 + SIZEOF_HEADERS;
    .text : { *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) } :code
    /* A write on the page of the running code makes the processor start over. */
    . = ALIGN(0x1000) + 0x1000;
    __global_pointer$ = . + 0x800;
    .data : { *(.data .data.* .got .got.* .sdata .sdata.*) } :data
    .bss : { *(.bss .bss.* .sbss .sbss.* COMMON) } :data
    /DISCARD/ : { *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }
}
