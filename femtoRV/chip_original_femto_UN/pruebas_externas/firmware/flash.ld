ENTRY(_start)
MEMORY { FLASH (rx) : ORIGIN = 0, LENGTH = 4096 }
SECTIONS {
    .text : { *(.text*) *(.rodata*) } > FLASH
    /DISCARD/ : { *(.riscv.attributes) *(.comment) *(.eh_frame*) }
}
