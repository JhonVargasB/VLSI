MEMORY {
 FLASH (rx) : ORIGIN = 0, LENGTH = 4096
 STACK (rw) : ORIGIN = 0x10000, LENGTH = 128
 VARIABLES (rw) : ORIGIN = 0x410000, LENGTH = 128
}
SECTIONS {
 everything : { . = ALIGN(4); *(.text) *(.rodata) *(.rodata.*) } > FLASH
 __stack_top = ORIGIN(STACK) + LENGTH(STACK);
 __variables_start = ORIGIN(VARIABLES);
 /DISCARD/ : { *(.riscv.attributes) *(.comment) *(.eh_frame) }
}
ASSERT(LENGTH(STACK) >= 32, "ISR plus main stack exceeds capacity")
ASSERT(LENGTH(VARIABLES) >= 64, "Mailbox plus decimal buffer exceeds capacity")
