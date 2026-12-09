# RZ301 V2.5: esquema y tabla Excel de la documentación de placa.
# LED1..LED4 fisicos = led_n[0..3] = pines 84,85,86,87.
# Señales activas en bajo: reset, switches, LED, segmentos y dígitos.
set_location_assignment PIN_23 -to clk_50
set_location_assignment PIN_25 -to reset_n
set_location_assignment PIN_76 -to uart_tx
set_location_assignment PIN_74 -to uart_rx
foreach port {clk_50 reset_n uart_tx uart_rx} {
    set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $port
}
set_instance_assignment -name CURRENT_STRENGTH_NEW "8MA" -to uart_tx
foreach {port pins} {
    switch_n {88 89 90 91}
    led_n {84 85 86 87}
    segment_n {128 121 125 129 132 126 124 127}
    digit_n {133 135 136 137}
} {
    set index 0
    foreach pin $pins {
        set target [format {%s[%d]} $port $index]
        set_location_assignment PIN_$pin -to $target
        set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $target
        if {$port ne "switch_n"} {
            set_instance_assignment -name CURRENT_STRENGTH_NEW "8MA" -to $target
        }
        incr index
    }
}

# RZ301 V2.5: UART TX on FPGA 76 = P2 pin 10 (SDRAM address input).
# Debug clock on FPGA 99 = P3 pin 12 (I2C_SCL). Internal RAM; no SDRAM/I2C use.
# FPGA 91 stays an input: switch_n[3] / KEY4, P3 pin 10.
set_location_assignment PIN_99 -to debug_clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to debug_clk
set_instance_assignment -name CURRENT_STRENGTH_NEW "8MA" -to debug_clk

# SPI flash external. P2 pin 7=83, 8=80, 9=77, 11=75, 12=74.
set_location_assignment PIN_83 -to spi_cs_flash_n
set_location_assignment PIN_80 -to spi_sck
set_location_assignment PIN_77 -to spi_mosi
set_location_assignment PIN_75 -to spi_miso
foreach name {spi_cs_flash_n spi_sck spi_mosi spi_miso} {
 set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $name
}
foreach name {spi_cs_flash_n spi_sck spi_mosi} {
 set_instance_assignment -name CURRENT_STRENGTH_NEW "8MA" -to $name
}
set_instance_assignment -name WEAK_PULL_UP_RESISTOR ON -to spi_miso

# UART RX: FPGA74 = P2 pin12, Pico GP0/TX. No external SPI RAM in this variant.
set_instance_assignment -name WEAK_PULL_UP_RESISTOR ON -to uart_rx

# 23K256 CS: FPGA73 / P2 pin13. UART RX stays on FPGA74/P2 pin12.
set_location_assignment PIN_73 -to spi_cs_ram_n
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to spi_cs_ram_n
set_instance_assignment -name CURRENT_STRENGTH_NEW "8MA" -to spi_cs_ram_n
