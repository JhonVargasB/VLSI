"""MicroPython, Raspberry Pi Pico: UART calculator client.

GP0/TX (physical 1) -> FPGA74 / P2 contact12.
GP1/RX (physical 2) <- FPGA76 / P2 contact10.
Common GND. UART 3.3 V, 115200 8N1; USB is the interactive console.
Run this file instead of the previous receive-only main.py.
"""
from machine import Pin, UART
from time import sleep_ms, ticks_ms, ticks_diff

uart = UART(0, baudrate=115200, bits=8, parity=None, stop=1,
            tx=Pin(0), rx=Pin(1, Pin.IN, Pin.PULL_UP),
            rxbuf=2048, timeout=0)


def read_byte(timeout_ms=5000):
    started = ticks_ms()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        if uart.any():
            data = uart.read(1)
            if data:
                return data[0]
        sleep_ms(1)
    raise OSError("Sin respuesta UART. Revisa cableado, reinicia FPGA y espera '> '.")


def wait_prompt(timeout_ms=15000):
    started = ticks_ms()
    previous = None
    data = bytearray()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        try:
            value = read_byte(100)
        except OSError:
            continue
        data.append(value)
        if previous == 62 and value == 32:  # '> '
            return bytes(data)
        previous = value
    raise OSError("No llego el prompt. Ejecuta este archivo y luego reinicia la FPGA.")


def calculate(expression):
    # Echo is flow control: do not send another byte until Femto consumed this one.
    if not expression or len(expression) > 64:
        raise ValueError("Introduce una expresion de hasta 64 caracteres.")
    if any(c not in "0123456789+-*/ " for c in expression):
        raise ValueError("Usa operandos 0..9999 y un operador + - * /.")
    for value in (expression + "\n").encode("ascii"):
        uart.write(bytes((value,)))
        echo = read_byte()
        if echo != value:
            raise OSError("Eco incorrecto: recibido %02X, esperado %02X" % (echo, value))
    response = wait_prompt(10000)
    return response[:-2].decode("ascii").strip()


def synchronize(timeout_ms=30000):
    # Can attach after the FPGA already printed its first prompt. A blank line
    # completes any partial input and asks the calculator for another prompt.
    if uart.any():
        uart.read()
    started = ticks_ms()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        uart.write(b"\n")
        try:
            return wait_prompt(2000)
        except OSError:
            pass
    raise OSError("FPGA sin respuesta: revisa GP0->P2-12, GP1<-P2-10 y GND.")


def main():
    print("Calculadora Femto: GP0 TX -> FPGA74/P2-12; FPGA76/P2-10 -> GP1 RX.")
    print("Conectando con la calculadora de la FPGA...")
    synchronize()
    print("FPGA conectada. UART RX/TX mediante interrupciones.")
    print("Escribe 12+3, 3-8, 12*34 o 81/9. 'salir' termina.")
    while True:
        expression = input("Operacion: ").strip()
        if expression.lower() == "salir":
            return
        try:
            print(calculate(expression))
        except ValueError as error:
            print(error)


if __name__ == "__main__":
    main()
