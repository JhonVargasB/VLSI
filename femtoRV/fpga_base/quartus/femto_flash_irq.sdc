create_clock -name clk_50 -period 20.000 [get_ports clk_50]
derive_pll_clocks
derive_clock_uncertainty
set_false_path -from [get_ports {reset_n switch_n[*] uart_rx}]
set_false_path -to [get_ports {segment_n[*] digit_n[*] led_n[*] uart_tx debug_clk spi_cs_flash_n spi_cs_ram_n spi_sck spi_mosi}]
# Bound Flash CLK-to-DO plus PCB/jumper flight time to 50 ns.
set_input_delay -clock [get_clocks {*pll1*}] -max 50.0 [get_ports spi_miso]
set_input_delay -clock [get_clocks {*pll1*}] -min 0.0 [get_ports spi_miso]
# Runtime controller at CPU/4: two cycles from launch to capture.
set_multicycle_path -setup 2 -from [get_ports spi_miso] -to [get_registers {*spi_ctrl|shift_in*}]
set_multicycle_path -hold 1 -from [get_ports spi_miso] -to [get_registers {*spi_ctrl|shift_in*}]

# 23K256 startup engine: half-period is 16 system clocks in hardware.
set_multicycle_path -setup 16 -from [get_ports spi_miso] -to [get_registers {*engine|rx_shift*}]
set_multicycle_path -hold 15 -from [get_ports spi_miso] -to [get_registers {*engine|rx_shift*}]
