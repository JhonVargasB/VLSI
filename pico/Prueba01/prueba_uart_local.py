"""Prueba UART0 de la Pico sin FPGA.

ANTES de ejecutar: desconectar FPGA_TXD de GP1 y unir GP0 (pin 1) con GP1 (pin 2).
Parar primero main.py con Ctrl+C. Ejecutar este archivo desde MicroPico.
Al terminar, retirar el puente GP0-GP1 y restaurar FPGA_TXD -> GP1.
"""
from machine import Pin, UART
from time import sleep_ms, ticks_ms, ticks_diff


def main():
    uart = UART(0, baudrate=115200, bits=8, parity=None, stop=1,
                tx=Pin(0), rx=Pin(1), rxbuf=256, timeout=0)
    message = b"PRUEBA_PICO_123\r\n"
    print("Prueba local UART0: GP0/TX unido a GP1/RX, FPGA_TXD desconectado.")
    successes = 0
    try:
        for number in range(1, 4):
            while uart.any():
                uart.read()
            received = bytearray()
            uart.write(message)
            start = ticks_ms()
            while ticks_diff(ticks_ms(), start) < 1000:
                if uart.any():
                    data = uart.read()
                    if data:
                        received.extend(data)
                if len(received) >= len(message):
                    break
                sleep_ms(1)
            if bytes(received) == message:
                successes += 1
                print("Prueba %d: OK" % number)
            else:
                print("Prueba %d: FALLO; recibido:" % number, bytes(received))
            sleep_ms(100)
        print("Resultado: %d/3. El UART local funciona si aparece 3/3." % successes)
    finally:
        uart.deinit()
        print("Retira el puente GP0-GP1 antes de reconectar FPGA_TXD a GP1.")


if __name__ == "__main__":
    main()
