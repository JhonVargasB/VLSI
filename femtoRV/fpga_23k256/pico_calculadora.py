"""Pico UART client. GP0 -> FPGA74, GP1 <- FPGA76; common GND, 115200 8N1.
Strict echo plus frame checks: unexpected bytes are reported, never skipped.
"""
from machine import Pin, UART
from time import sleep_ms, ticks_ms, ticks_diff

uart = UART(0, baudrate=115200, bits=8, parity=None, stop=1,
            tx=Pin(0), rx=Pin(1, Pin.IN, Pin.PULL_UP), rxbuf=2048, timeout=0)
recent = []


def record(direction, data):
    recent.append((ticks_ms(), direction, bytes(data)))
    if len(recent) > 32:
        recent.pop(0)


def read_byte(timeout_ms=5000):
    started = ticks_ms()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        if uart.any():
            data = uart.read(1)
            if data:
                record('RX', data)
                return data[0]
        sleep_ms(1)
    raise OSError('Sin respuesta UART; revisa cableado y el firmware de Flash.')


def write_byte(value):
    if uart.write(bytes((value,))) != 1:
        raise OSError('La Pico no pudo enviar el byte UART.')
    record('TX', bytes((value,)))


def read_until_quiet(quiet_ms=5, timeout_ms=2000):
    """Collect a tail for diagnostics; the caller decides if it is acceptable."""
    started = last = ticks_ms()
    data = bytearray()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        if uart.any():
            value = read_byte(100)
            data.append(value)
            last = ticks_ms()
            if len(data) >= 512:
                raise OSError('Flujo RX inesperado de mas de 512 bytes.')
        elif ticks_diff(ticks_ms(), last) >= quiet_ms:
            return bytes(data)
        else:
            sleep_ms(1)
    raise OSError('La UART no queda en reposo.')


def wait_prompt(timeout_ms=15000):
    started = ticks_ms()
    data = bytearray()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        try:
            value = read_byte(min(100, timeout_ms))
        except OSError:
            continue
        data.append(value)
        if data[-2:] == b'> ':
            return bytes(data)
        if len(data) > 2048:
            raise OSError('Respuesta UART demasiado larga.')
    raise OSError("No llego el prompt '> '.")


def synchronize(timeout_ms=30000):
    """Finish partial input with LF; require its echo and a complete prompt."""
    started = ticks_ms()
    while ticks_diff(ticks_ms(), started) < timeout_ms:
        read_until_quiet()
        write_byte(10)
        try:
            response = wait_prompt(2000)
            tail = read_until_quiet()
            # A banner/older prompt alone does not acknowledge our LF.
            if response.startswith(b'\n') and not tail:
                return response
        except OSError:
            pass
    raise OSError('No se pudo sincronizar; reinicia FPGA y ejecuta el cliente.')


def calculate(expression):
    if not expression or len(expression) > 64:
        raise ValueError('Introduce una expresion de hasta 64 caracteres.')
    if any(c not in '0123456789+-*/ ' for c in expression):
        raise ValueError('Usa operandos 0..9999 y un operador + - * /.')
    pending = read_until_quiet()
    if pending:
        raise OSError('RX pendiente antes de enviar la operacion: %r' % pending)
    for index, value in enumerate((expression + '\n').encode('ascii')):
        write_byte(value)
        echo = read_byte()
        if echo != value:
            tail = read_until_quiet()
            raise OSError('Eco incorrecto en byte %d: TX=%02X RX=%02X; cola=%r'
                          % (index, value, echo, tail))
    response = wait_prompt(10000)
    tail = read_until_quiet()
    if tail:
        raise OSError('Datos inesperados despues del prompt: %r' % tail)
    return response[:-2].decode('ascii').strip()


def main():
    print('Calculadora Femto: GP0 TX -> FPGA74/P2-12; FPGA76/P2-10 -> GP1 RX.')
    print('Cliente con comprobacion de trama y registro TX/RX.')
    synchronize()
    print('FPGA conectada. UART RX/TX mediante interrupciones.')
    print("Escribe 12+3, 85*15 o 81/9. 'salir' termina.")
    while True:
        expression = input('Operacion: ').strip()
        if expression.lower() == 'salir':
            return
        try:
            print(calculate(expression))
        except ValueError as error:
            print(error)
        except OSError as error:
            print('ERROR UART:', error)
            print('Registro reciente (ms, direccion, bytes):')
            for item in recent:
                print(item)
            print('No se reenvia la operacion. Intentando recuperar el prompt...')
            try:
                synchronize()
                print('Prompt recuperado. Vuelve a escribir la operacion.')
            except OSError as sync_error:
                print(sync_error)
                return


if __name__ == '__main__':
    main()
