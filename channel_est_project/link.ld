OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY {
    RAM (rwx) : ORIGIN = 0x80000000, LENGTH = 0x10000000
}

SECTIONS {
    . = 0x80000000;
    .text : { *(.text*) } > RAM
    .rodata : { *(.rodata*) } > RAM
    .data : { *(.data*) } > RAM
    .bss : { *(.bss*) } > RAM
    . = ALIGN(16);
    . += 0x10000;
    _stack_top = .;
    .htif : {
        tohost = .;
        . += 8;
        fromhost = .;
        . += 8;
    } > RAM
}
