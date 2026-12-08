"""Prueba futura de calculadora V3/V4/V5 en la Pico; no programa la FPGA.

Requiere main.py del cliente UART, el .sof elegido y el cableado documentado.
Detener el cliente interactivo antes de ejecutar este archivo.
"""
import main as client

CASES = [
    ("7+5", "= 12"), ("3-8", "= -5"), ("12*34", "= 408"),
    ("81/9", "= 9"), ("7/2", "= 3"),
    ("9/0", "ERR division por cero"), ("12?3", "ERR formato"),
    ("10000+1", "ERR formato"), ("9999*9999", "= 99980001"),
    ("0+0", "= 0"), (" 12 + 3 ", "= 15"), ("1+1", "= 2"),
]

def calculate_raw(expression):
    # Deliberately bypass client-side validation for the firmware error cases.
    for value in (expression + "\n").encode("ascii"):
        client.uart.write(bytes((value,)))
        echo = client.read_byte()
        if echo != value:
            raise RuntimeError("Eco incorrecto: %02X != %02X" % (echo, value))
    return client.wait_prompt(10000)[:-2].decode("ascii").strip()

def main():
    client.synchronize()
    for expression, expected in CASES:
        actual = calculate_raw(expression)
        print(expression, "->", actual)
        if actual != expected:
            raise RuntimeError("Esperado %r, obtenido %r" % (expected, actual))
    print("PASS: 12 operaciones UART, resultados y recuperacion de errores")

if __name__ == "__main__":
    main()
