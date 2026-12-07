from machine import Pin
from time import sleep


led = Pin("LED", Pin.OUT)

while True:
    print("Hola mundo desde Raspberry Pi Pico")
    led.toggle()
    sleep(1)
