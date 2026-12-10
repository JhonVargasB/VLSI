"""MicroPython: receive UART from the standalone 23K256 FPGA test.
FPGA76/P2-10 -> Pico GP1 (physical2); common GND. Does not send commands.
"""
from machine import UART, Pin
from time import sleep_ms


def main():
    uart = UART(0, baudrate=115200, bits=8, parity=None, stop=1,
                tx=Pin(0), rx=Pin(1, Pin.IN, Pin.PULL_UP), rxbuf=2048, timeout=0)
    pending = bytearray()
    print("Monitor 23K256: esperando UART de la FPGA a 115200 8N1.")
    try:
        while True:
            if uart.any():
                for value in uart.read():
                    if value == 10:
                        try:
                            print(pending.decode("ascii"))
                        except UnicodeError:
                            print("RX bytes:", bytes(pending))
                        pending = bytearray()
                    else:
                        pending.append(value)
                        if len(pending) >= 128:
                            print("RX fragmento:", bytes(pending))
                            pending = bytearray()
            sleep_ms(1)
    except KeyboardInterrupt:
        print("Monitor detenido.")
    finally:
        uart.deinit()


if __name__ == "__main__":
    main()
