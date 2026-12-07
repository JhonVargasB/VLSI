# RZ301: esquema y tabla de pines. Todas las salidas visuales son activas en 0.
set_location_assignment PIN_23 -to clk_50
set_location_assignment PIN_25 -to reset_n
foreach port {clk_50 reset_n} {
    set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $port
}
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
