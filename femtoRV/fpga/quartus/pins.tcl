# RZ301 V2.5: esquema y tabla Excel de la documentación de placa.
# LED1..LED4 fisicos = led_n[0..3] = pines 84,85,86,87.
# Señales activas en bajo: reset, switches, LED, segmentos y dígitos.
set_location_assignment PIN_23 -to clk_50
set_location_assignment PIN_25 -to reset_n
set_location_assignment PIN_114 -to uart_tx
set_location_assignment PIN_115 -to uart_rx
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
