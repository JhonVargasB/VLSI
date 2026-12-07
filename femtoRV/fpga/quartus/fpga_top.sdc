create_clock -name clk_50 -period 20.000 [get_ports clk_50]
# Cota conservadora de 25 MHz para cualquier CPU_HALF_DIV >= 1.
# El divisor físico puede ser más lento. Se analiza siempre el caso más exigente
# manteniendo la relación de flancos con clk_50. TimeQuest no admite periodos
# tan grandes como el de 10 Hz; no se deja ese dominio sin restricciones.
create_generated_clock -name cpu_clk -source [get_ports clk_50] \
    -divide_by 2 [get_registers {*divider|clk_out}]
derive_clock_uncertainty
# Entradas asíncronas, con sincronizadores en el RTL.
set_false_path -from [get_ports {reset_n switch_n[*] uart_rx}]
# Estas salidas no tienen reloj externo de captura: LED, displays y UART serie.
# Su comportamiento temporal se verifica en simulación; las rutas internas entre
# registros SÍ se analizan con clk_50 y cpu_clk, incluyendo display_sample.
set_false_path -to [get_ports {segment_n[*] digit_n[*] led_n[*] uart_tx}]
