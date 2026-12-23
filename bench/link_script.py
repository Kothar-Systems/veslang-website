"""Writes the scripts by which the linker lays out the programs in C, C++, Rust and Ada."""

LINUX_SCRIPT = """ENTRY(_start)
PHDRS { all PT_LOAD FILEHDR PHDRS FLAGS(7); }
SECTIONS {
    . = 0x400000 + SIZEOF_HEADERS;
    __global_pointer$ = 0x400800;
    .text : { *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) } :all
    .data : { *(.data .data.* .got .got.* .sdata .sdata.*) } :all
    .bss : { *(.bss .bss.* .sbss .sbss.* COMMON) } :all
    /DISCARD/ : { *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }
}

"""

CONSTANTS = "*(.rodata .rodata.* .srodata .srodata.*)"


def make_board_script(memory, is_avr):
    """An AVR reads constants from its data memory, so there they stand with the data."""
    code_start, data_start, stack_top = memory
    code_constants = "" if is_avr else CONSTANTS
    data_constants = CONSTANTS if is_avr else ""

    return f"""ENTRY(_start)
SECTIONS {{
    . = {code_start:#x};
    .text : {{
        KEEP(*(.start)) *(.init*) *(.text .text.* .progmem*) {code_constants}
        . = ALIGN(4);
    }}

    data_from = LOADADDR(.data);
    .data {data_start:#x} : AT(ADDR(.text) + SIZEOF(.text)) {{
        data_start = .;
        *(.data .data.* .got .got.* .sdata .sdata.*) {data_constants}
        data_end = .;
    }}

    __global_pointer$ = data_start + 0x800;
    .bss (NOLOAD) : {{
        bss_start = .;
        *(.bss .bss.* .sbss .sbss.* COMMON)
        bss_end = .;
    }}

    stack_top = {stack_top:#x};
    /DISCARD/ : {{ *(.comment .note.* .eh_frame* .ARM.* .gcc_except_table*) }}
}}

"""


def make_link_script(memory, is_avr):
    return make_board_script(memory, is_avr) if memory else LINUX_SCRIPT
