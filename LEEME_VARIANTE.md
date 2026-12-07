# Versión principal

La calculadora UART RX/TX para FPGA RZ301 se encuentra en `femtoRV/fpga_uart_calculator/`. El cliente de la Pico está en `pico/Prueba01/`. `make sim` prueba esta variante y `make fpga` la compila para EP4CE10E22C8.

Las conexiones físicas y el estado validado se documentan en [CONEXIONES_FPGA.md](docs/CONEXIONES_FPGA.md) y [PRUEBA_FISICA_CALCULADORA.md](docs/PRUEBA_FISICA_CALCULADORA.md). La integración genérica anterior se conserva y puede comprobarse con `make test_referencia`.
