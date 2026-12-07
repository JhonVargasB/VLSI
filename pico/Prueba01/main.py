"""Receptor UART de FemtoRV. Subir como /main.py a la Raspberry Pi Pico H.

FPGA UART_TXD (pin 114, ANTES del MAX3232) -> Pico GP1 (pin fisico 2).
GND FPGA -> GND Pico (por ejemplo, pin fisico 3).
GP0 queda reservado para TX, sin conectar. La consola se utiliza por USB.
"""
from machine import Pin, UART
from time import sleep_ms, ticks_ms, ticks_diff


# Son numeros GP, no numeros de posicion fisica del conector.
UART_ID = 0
TX_GP = 0
RX_GP = 1
BAUDRATE = 115200
SHOW_HEX = True
MAX_LINE_BYTES = 256
EXPECTED_LINE = b"Hello World - memoria interna"


def show_line(data, complete=True):
    """Presenta una linea; el dato sigue siendo bytes hasta este momento."""
    line = bytes(data).rstrip(b"\r")
    prefix = "RX texto:" if complete else "RX fragmento:"
    try:
        print(prefix, line.decode("utf-8"))
    except UnicodeError:
        # Un baud incorrecto o datos binarios no deben detener el receptor.
        print("RX datos:", repr(line))
    if complete and line == EXPECTED_LINE:
        print("OK: Hello World de Femto recibido completo.")


def process_chunk(pending, data):
    """Reune una linea aunque llegue repartida en varias lecturas UART."""
    if SHOW_HEX:
        print("RX HEX:", " ".join("%02X" % byte for byte in data))
    for byte in data:
        if byte == 10:  # '\n': fin de linea del firmware de Femto.
            show_line(pending)
            pending[:] = b""
        else:
            pending.append(byte)
            if len(pending) >= MAX_LINE_BYTES:
                # Limita la memoria si llegan bytes sin fin de linea.
                show_line(pending, complete=False)
                pending[:] = b""


def main():
    led = Pin("LED", Pin.OUT)
    led.value(0)
    uart = UART(
        UART_ID,
        baudrate=BAUDRATE,
        bits=8,
        parity=None,
        stop=1,
        tx=Pin(TX_GP),
        rx=Pin(RX_GP, Pin.IN, Pin.PULL_UP),
        rxbuf=2048,
        timeout=0,
    )
    pending = bytearray()
    led_started = None
    print("\nReceptor UART de Femto listo: UART%d, RX=GP%d, %d baud, 8N1."
          % (UART_ID, RX_GP, BAUDRATE))
    print("La salida se muestra por USB. GP0/TX no se conecta en esta prueba.")
    print("Ahora carga o reinicia la FPGA para que envie Hello World.")
    try:
        while True:
            available = uart.any()
            if available:
                data = uart.read(min(available, 128))
                if data:
                    led.value(1)
                    led_started = ticks_ms()
                    process_chunk(pending, data)
            if led_started is not None and ticks_diff(ticks_ms(), led_started) >= 100:
                led.value(0)
                led_started = None
            sleep_ms(1)
    except KeyboardInterrupt:
        print("\nReceptor detenido.")
    finally:
        led.value(0)
        uart.deinit()


if __name__ == "__main__":
    main()
