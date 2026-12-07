create_clock -name clk_50 -period 20.000 [get_ports clk_50]
# Cota conservadora de 1000 Hz: el reloj fisico de estudio es de 8 Hz.
# TimeQuest no admite periodos de 125 ms; se verifica a una frecuencia mayor.
create_generated_clock -name cpu_clk -source [get_ports clk_50] \
    -divide_by 50000 [get_registers {*clock_divider|clk_cpu}]
derive_clock_uncertainty
set_false_path -from [get_ports {reset_n switch_n[*]}]
set_false_path -to [get_ports {segment_n[*] digit_n[*] led_n[*]}]
